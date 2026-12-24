#!/usr/bin/env python3
"""
Obtik: OBD & Araç Arıza Teşhis — Otomatik İmzalı APK Derleme ve GitHub Release Yayınlama Betiği.

Tek komutla:
1. Kalıcı release keystore (secrets/obtik-release.jks + android/key.properties) varlığını ve
   Git tarafından takip edilmediğini doğrular.
2. `dart analyze`, `flutter test` ve yasaklı UDS/EEPROM güvenlik taramasını çalıştırır.
3. İstenen yeni sürüm (`--version X.Y.Z --build N`) için `pubspec.yaml` dosyasını günceller.
4. `flutter build apk --release` ile kalıcı release anahtarıyla imzalı APK derler.
5. `build/releases/obtik-v<VERSION>.apk` ve `.sha256` özet dosyasını üretir.
6. Temiz commit + `v<VERSION>` etiketi oluşturup `origin main` ve etiketi GitHub'a iter,
   `gh release create` ile yalnızca `.apk` + `.sha256` dosyalarını yayınlar.
"""

from __future__ import annotations

import argparse
import contextlib
import hashlib
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PUBSPEC = ROOT / "pubspec.yaml"
RELEASES_DIR = ROOT / "build" / "releases"
DEFAULT_REPO = "mczarali/obtik-obd-diagnostics"


def _sync_file(src: Path, dst: Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    if dst.exists():
        s_stat = src.stat()
        d_stat = dst.stat()
        if s_stat.st_size == d_stat.st_size and int(s_stat.st_mtime) == int(d_stat.st_mtime):
            return
    shutil.copy2(src, dst)


def _sync_tree(src_root: Path, dst_root: Path, *, ignore_names: set[str] | None = None) -> None:
    ignore = ignore_names or set()
    dst_root.mkdir(parents=True, exist_ok=True)
    expected_rel: set[Path] = set()

    for dirpath, dirnames, filenames in os.walk(src_root):
        dirnames[:] = [d for d in dirnames if d not in ignore]
        rel_dir = Path(dirpath).relative_to(src_root)
        target_dir = dst_root / rel_dir
        target_dir.mkdir(parents=True, exist_ok=True)
        for fname in filenames:
            if fname in ignore:
                continue
            rel_file = rel_dir / fname
            expected_rel.add(rel_file)
            _sync_file(Path(dirpath) / fname, dst_root / rel_file)

    # Kaynakta silinen eski dosyaları temizle
    for dirpath, dirnames, filenames in os.walk(dst_root, topdown=False):
        rel_dir = Path(dirpath).relative_to(dst_root)
        if any(part in ignore for part in rel_dir.parts):
            continue
        for fname in filenames:
            if fname in ignore:
                continue
            rel_file = rel_dir / fname
            if rel_file not in expected_rel:
                (dst_root / rel_file).unlink(missing_ok=True)


@contextlib.contextmanager
def ascii_build_workspace(path: Path):
    """
    Windows'ta çalışma alanı yolunda Türkçe/ASCII-dışı karakter varsa (örn. `ı`):
    - Dart AOT `gen_snapshot.exe` ANSI yol çözümlemesinde başarısız olur (NTFS junction
      bile `getCanonicalPath()` ile asıl yola geri çözüldüğü için aşamaz),
    - Farklı sürücü (`subst Z:`) ise Kotlin artımlı derleyicide `Pub/Cache (C:)` ile
      farklı kök sürücü hatasına yol açar.

    Çözüm: Aynı sürücü (`C:`) üzerinde gerçek saf-ASCII geçici derleme dizinine
    (`%TEMP%\\obtik_release_stage`) yalnızca derleme kaynaklarını senkronize eder.
    İmza dosyaları (`secrets/obtik-release.jks` ve `android/key.properties`) yalnızca
    derleme anında kopyalanır ve `finally` bloğunda geçici dizinden kesinlikle silinir.
    """
    path_str = str(path)
    if os.name != "nt" or path_str.isascii():
        yield path
        return

    temp_env = os.environ.get("TEMP") or os.environ.get("TMP")
    if temp_env and temp_env.isascii() and Path(temp_env).drive.upper() == path.drive.upper():
        stage_dir = Path(temp_env) / "obtik_release_stage"
    else:
        stage_dir = Path(path.anchor) / ".obtik_release_stage"

    stage_dir.mkdir(parents=True, exist_ok=True)

    # Temel proje dosyalarını senkronize et
    for fname in ("pubspec.yaml", "pubspec.lock", "analysis_options.yaml"):
        src_file = path / fname
        if src_file.exists():
            _sync_file(src_file, stage_dir / fname)

    _sync_tree(path / "lib", stage_dir / "lib")
    _sync_tree(path / "assets", stage_dir / "assets")
    _sync_tree(
        path / "android",
        stage_dir / "android",
        ignore_names={".gradle", "build", ".cxx", "key.properties"},
    )

    # Gizli imza dosyalarını YALNIZCA bu derleme süresince geçici olarak kopyala
    stage_secrets_dir = stage_dir / "secrets"
    stage_jks = stage_secrets_dir / "obtik-release.jks"
    stage_key_props = stage_dir / "android" / "key.properties"
    _sync_file(path / "secrets" / "obtik-release.jks", stage_jks)
    _sync_file(path / "android" / "key.properties", stage_key_props)

    try:
        yield stage_dir
    finally:
        # Gizli imza anahtarı ve şifre dosyası geçici dizinde ASLA bırakılmaz
        stage_jks.unlink(missing_ok=True)
        stage_key_props.unlink(missing_ok=True)
        if stage_secrets_dir.exists():
            shutil.rmtree(stage_secrets_dir, ignore_errors=True)


def find_gh_executable() -> str:
    found = shutil.which("gh")
    if found:
        return found
    for candidate in (
        Path(r"C:\Program Files\GitHub CLI\gh.exe"),
        Path(os.environ.get("LOCALAPPDATA", "")) / "Programs" / "GitHub CLI" / "gh.exe",
    ):
        if candidate.exists():
            return str(candidate)
    raise RuntimeError(
        "GitHub CLI (gh) bulunamadı. Kurmak için: winget install --id GitHub.cli -e"
    )


def run_step(
    cmd: list[str],
    *,
    cwd: str | Path = ROOT,
    env: dict[str, str] | None = None,
    shell: bool = False,
) -> subprocess.CompletedProcess[str]:
    print(f"\n>>> Çalıştırılıyor: {' '.join(cmd)}")
    proc = subprocess.run(
        cmd,
        cwd=str(cwd),
        env=env,
        shell=shell,
        text=True,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"Komut başarısız oldu (exit {proc.returncode}): {' '.join(cmd)}")
    return proc


def check_release_keystore_and_gitignore() -> None:
    jks = ROOT / "secrets" / "obtik-release.jks"
    props = ROOT / "android" / "key.properties"
    if not jks.exists() or not props.exists():
        raise RuntimeError(
            "Kalıcı release imza dosyaları eksik! "
            "secrets/obtik-release.jks ve android/key.properties mevcut olmalıdır."
        )
    # Asla Git'e eklenmediğini doğrula
    tracked = subprocess.run(
        ["git", "ls-files", "secrets/", "android/key.properties", ".env"],
        cwd=str(ROOT),
        capture_output=True,
        text=True,
        check=True,
    )
    if tracked.stdout.strip():
        raise RuntimeError(
            f"GÜVENLİK ENGELİ: Gizli dosya Git tarafından izleniyor:\n{tracked.stdout}"
        )


def read_current_pubspec_version() -> tuple[str, int]:
    text = PUBSPEC.read_text(encoding="utf-8")
    m = re.search(r"^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$", text, re.MULTILINE)
    if not m:
        raise RuntimeError("pubspec.yaml içinde geçerli 'version: X.Y.Z+N' satırı bulunamadı.")
    return m.group(1), int(m.group(2))


def bump_pubspec_version(version: str, build: int) -> bool:
    text = PUBSPEC.read_text(encoding="utf-8")
    new_line = f"version: {version}+{build}"
    updated, count = re.subn(
        r"^version:\s*[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+\s*$",
        new_line,
        text,
        count=1,
        flags=re.MULTILINE,
    )
    if count != 1:
        raise RuntimeError("pubspec.yaml içindeki version satırı güncellenemedi.")
    if updated == text:
        return False
    PUBSPEC.write_text(updated, encoding="utf-8")
    print(f"pubspec.yaml güncellendi -> {new_line}")
    return True


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest().lower()


def main() -> int:
    parser = argparse.ArgumentParser(
        description=(
            "Obtik için analiz/test/güvenlik kapılarını çalıştırır, kalıcı release "
            "anahtarıyla imzalı APK derler ve GitHub Release (.apk + .sha256) yayınlar."
        )
    )
    parser.add_argument(
        "--version",
        help="Yayınlanacak semantik sürüm (örn. 1.0.1). Boş bırakılırsa pubspec.yaml sürümü kullanılır.",
    )
    parser.add_argument(
        "--build",
        type=int,
        help="Android versionCode / yapı numarası (örn. 2). --version ile birlikte artırılmalıdır.",
    )
    parser.add_argument(
        "--title",
        help="GitHub Release başlığı (varsayılan: 'Obtik v<VERSION>').",
    )
    parser.add_argument(
        "--notes",
        default="Obtik: OBD & Araç Arıza Teşhis — İmzalı Android APK sürümü.",
        help="GitHub Release sürüm notları.",
    )
    parser.add_argument(
        "--repo",
        default=DEFAULT_REPO,
        help=f"GitHub depo yolu (varsayılan: {DEFAULT_REPO}).",
    )
    parser.add_argument(
        "--skip-version-bump",
        action="store_true",
        help="pubspec.yaml sürümünü değiştirmeden mevcut sürümü paketler.",
    )
    parser.add_argument(
        "--build-only",
        action="store_true",
        help="Git push ve GitHub Release oluşturmadan yalnızca doğrulama + imzalı APK + SHA-256 üretir.",
    )
    args = parser.parse_args()

    check_release_keystore_and_gitignore()

    cur_ver, cur_build = read_current_pubspec_version()
    target_ver = args.version or cur_ver
    target_build = args.build if args.build is not None else cur_build

    if not re.match(r"^\d+\.\d+\.\d+$", target_ver):
        parser.error("--version X.Y.Z biçiminde olmalıdır (örn. 1.0.1).")
    if target_build < 1:
        parser.error("--build pozitif bir tamsayı olmalıdır.")

    version_changed = False
    if not args.skip_version_bump:
        version_changed = bump_pubspec_version(target_ver, target_build)

    # 1. Statik analiz, birim/widget testleri ve yasaklı SID güvenlik taraması
    py_exe = ROOT / ".venv-diag" / "Scripts" / "python.exe"
    if not py_exe.exists():
        py_exe = Path(sys.executable)

    env = os.environ.copy()
    env["PYTHONUTF8"] = "1"

    run_step(["dart", "analyze"], cwd=ROOT, env=env, shell=(os.name == "nt"))
    run_step(["flutter", "test"], cwd=ROOT, env=env, shell=(os.name == "nt"))
    run_step([str(py_exe), "tools/hooks/scan_forbidden_sids.py"], cwd=ROOT, env=env)

    # 2. Kalıcı release imzalı APK derlemesi (Windows ASCII-dışı yollar için aynı sürücüde saf-ASCII derleme dizini)
    built_apk = ROOT / "build" / "app" / "outputs" / "flutter-apk" / "app-release.apk"
    with ascii_build_workspace(ROOT) as build_root:
        print(f"\nRelease APK derleme yolu: {build_root}")
        if build_root != ROOT:
            run_step(
                ["flutter", "pub", "get"],
                cwd=build_root,
                env=env,
                shell=(os.name == "nt"),
            )
        run_step(
            ["flutter", "build", "apk", "--release"],
            cwd=build_root,
            env=env,
            shell=(os.name == "nt"),
        )
        stage_apk = build_root / "build" / "app" / "outputs" / "flutter-apk" / "app-release.apk"
        if not stage_apk.exists():
            raise RuntimeError(f"Beklenen release APK bulunamadı: {stage_apk}")
        if stage_apk != built_apk:
            built_apk.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(stage_apk, built_apk)

    if not built_apk.exists():
        raise RuntimeError(f"Beklenen release APK bulunamadı: {built_apk}")

    RELEASES_DIR.mkdir(parents=True, exist_ok=True)
    apk_name = f"obtik-v{target_ver}.apk"
    out_apk = RELEASES_DIR / apk_name
    out_sha = RELEASES_DIR / f"{apk_name}.sha256"

    shutil.copy2(built_apk, out_apk)
    digest = sha256_file(out_apk)
    out_sha.write_text(f"{digest}  {apk_name}\n", encoding="utf-8")

    print("\n=== İMZALI RELEASE APK HAZIR ===")
    print(f"APK    : {out_apk} ({out_apk.stat().st_size:,} bayt)")
    print(f"SHA256 : {digest}")
    print(f"SHA DOS: {out_sha}")

    if args.build_only:
        print("--build-only seçili; Git push ve GitHub Release adımı atlandı.")
        return 0

    gh = find_gh_executable()
    tag = f"v{target_ver}"
    title = args.title or f"Obtik {tag}"

    # 3. Sürüm değişikliği varsa temiz commit + etiket
    if version_changed:
        run_step(["git", "add", "pubspec.yaml"], cwd=ROOT)
        run_step(
            ["git", "commit", "-m", f"chore(release): bump version to {target_ver}+{target_build}"],
            cwd=ROOT,
        )

    existing_tag = subprocess.run(
        ["git", "tag", "-l", tag],
        cwd=str(ROOT),
        capture_output=True,
        text=True,
        check=True,
    ).stdout.strip()
    if not existing_tag:
        run_step(["git", "tag", "-a", tag, "-m", title], cwd=ROOT)

    run_step(["git", "push", "origin", "main"], cwd=ROOT)
    run_step(["git", "push", "origin", tag], cwd=ROOT)

    # 4. GitHub Release oluştur (YALNIZCA .apk + .sha256 varlıkları)
    run_step(
        [
            gh,
            "release",
            "create",
            tag,
            str(out_apk),
            str(out_sha),
            "--repo",
            args.repo,
            "--title",
            title,
            "--notes",
            args.notes,
        ],
        cwd=ROOT,
    )

    print(f"\nGitHub Release başarıyla yayınlandı: https://github.com/{args.repo}/releases/tag/{tag}")
    print(f"Doğrudan APK indirme linki: https://github.com/{args.repo}/releases/latest/download/{apk_name}")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"HATA: {exc}", file=sys.stderr)
        raise SystemExit(1)
