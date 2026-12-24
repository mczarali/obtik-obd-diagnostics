#!/usr/bin/env python3
"""
Obtik: OBD & Araç Arıza Teşhis — Marka Logosu, SVG ve Tüm Platform İkon/Splash Üreticisi.

Tasarım Konsepti:
- Koyu otomotiv kokpit zemini (#0B1218 -> #152538) + zümrüt/camgöbeği (#00E5A0 -> #00C8FF) vurgu.
- Gözlük/optik çağrışımından tamamen uzak, keskin geometrik pahlı "O" monogramı +
  OBD-II J1962 16-pin soket trapez çekirdeği + canlı teşhis nabız (pulse) çizgisi.
- 2048x2048 supersampling + LANCZOS küçültme ile 48x48 dp boyutunda dahi piksellenmeyen keskin çıktı.
- Android Adaptive Icon (güvenli %66 merkez bölgesi + koyu arka plan + Android 13+ monochrome),
  Android legacy/round mipmap (mdpi..xxxhdpi), Android 12+ splash ikonu ve
  iOS AppIcon.appiconset (alfa kanalsız düz opak RGB) + LaunchImage üretir.
"""

from __future__ import annotations

import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
BRANDING_DIR = ROOT / "assets" / "branding"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
IOS_APPICON = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
IOS_LAUNCH = ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset"

BG_DARK = (11, 18, 24)        # #0B1218
BG_INNER = (21, 39, 58)       # #15273A
EMERALD = (0, 229, 160)       # #00E5A0
TEAL = (0, 217, 198)          # #00D9C6
CYAN = (0, 200, 255)          # #00C8FF
SLATE_CORE = (12, 22, 34)     # #0C1622
PIN_TOP = (130, 245, 255)     # #82F5FF
PIN_BOT = (62, 245, 185)      # #3EF5B9


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp_rgb(c1: tuple[int, int, int], c2: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(round(lerp(c1[0], c2[0], t))),
        int(round(lerp(c1[1], c2[1], t))),
        int(round(lerp(c1[2], c2[2], t))),
    )


def make_diagonal_gradient(size: int) -> Image.Image:
    """#00E5A0 (sol-alt) -> #00D9C6 (orta) -> #00C8FF (sağ-üst) pürüzsüz diyagonal gradyan."""
    small = 256
    grad = Image.new("RGB", (small, small))
    px = grad.load()
    for y in range(small):
        for x in range(small):
            t = (x + (small - 1 - y)) / (2.0 * (small - 1))
            if t < 0.5:
                col = lerp_rgb(EMERALD, TEAL, t * 2.0)
            else:
                col = lerp_rgb(TEAL, CYAN, (t - 0.5) * 2.0)
            px[x, y] = col
    return grad.resize((size, size), Image.Resampling.BICUBIC)


def make_dark_background(size: int, include_tech_ring: bool = True) -> Image.Image:
    """Koyu otomotiv kokpit radyal gradyanlı arka plan (100% opak RGB)."""
    small = 512
    bg = Image.new("RGB", (small, small), BG_DARK)
    px = bg.load()
    cx = small * 0.5
    cy = small * 0.47
    max_r = small * 0.72
    for y in range(small):
        dy = y - cy
        for x in range(small):
            dx = x - cx
            d = math.hypot(dx, dy) / max_r
            glow = max(0.0, 1.0 - d) ** 1.85
            base = lerp_rgb(BG_DARK, BG_INNER, glow)
            # Çok hafif zümrüt üst atmosferik ışıltı
            top_d = math.hypot(dx, y - small * 0.28) / (small * 0.55)
            emerald_tint = max(0.0, 1.0 - top_d) ** 2.6 * 0.14
            px[x, y] = lerp_rgb(base, EMERALD, emerald_tint)

    out = bg.resize((size, size), Image.Resampling.BICUBIC)
    if include_tech_ring:
        overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay)
        pad = int(size * 0.085)
        d.ellipse(
            [pad, pad, size - pad, size - pad],
            outline=(0, 217, 198, 28),
            width=max(2, int(size * 0.003)),
        )
        out = Image.alpha_composite(out.convert("RGBA"), overlay).convert("RGB")
    return out


def octagon_points(cx: float, cy: float, radius: float, cut: float) -> list[tuple[float, float]]:
    """Pahlı 8-gen (chamfered square) noktaları — CNC işlenmiş otomotiv ECU/O geometrisi."""
    r = radius
    c = radius * (1.0 - cut)
    return [
        (cx - c, cy - r),
        (cx + c, cy - r),
        (cx + r, cy - c),
        (cx + r, cy + c),
        (cx + c, cy + r),
        (cx - c, cy + r),
        (cx - r, cy + c),
        (cx - r, cy - c),
    ]


def trapezoid_points(
    cx: float, cy: float, w_top: float, w_bot: float, h: float
) -> list[tuple[float, float]]:
    """OBD-II J1962 16-pin soketinin ikonik ters trapez gövdesi."""
    ht = w_top * 0.5
    hb = w_bot * 0.5
    hh = h * 0.5
    return [
        (cx - ht, cy - hh),
        (cx + ht, cy - hh),
        (cx + hb, cy + hh),
        (cx - hb, cy + hh),
    ]


def draw_rounded_polygon_mask(
    size: int,
    points: list[tuple[float, float]],
    corner_blur: float,
) -> Image.Image:
    """Keskin çokgen köşelerini yumuşakça yuvarlatan anti-aliased L-maske üretir."""
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    d.polygon(points, fill=255)
    if corner_blur > 0.5:
        blurred = m.filter(ImageFilter.GaussianBlur(radius=corner_blur))
        # Yumuşak eşikleme ile pürüzsüz yuvarlak köşe ve anti-aliasing
        m = blurred.point(lambda v: 0 if v < 110 else (255 if v > 146 else int((v - 110) * 255 / 36)))
    return m


def draw_thick_polyline(
    draw: ImageDraw.ImageDraw,
    pts: list[tuple[float, float]],
    width: float,
    color: tuple[int, int, int, int],
) -> None:
    """Yuvarlak uçlu ve birleşimli kalın vektör çizgisi çizer."""
    w = max(1, int(round(width)))
    r = width * 0.5
    for i in range(len(pts) - 1):
        draw.line([pts[i], pts[i + 1]], fill=color, width=w)
    for x, y in pts:
        draw.ellipse([x - r, y - r, x + r, y + r], fill=color)


def render_obtik_emblem(
    size: int = 2048,
    scale: float = 1.0,
    monochrome: bool = False,
) -> Image.Image:
    """
    Şeffaf zemin üzerinde keskin Obtik amblemini çizer:
    - Pahlı geometrik 'O' dış halkası + üst/alt ECU devre uçları
    - Merkezde OBD-II 16-pin trapez soket + 2x8 pin düğümleri
    - Soketi boydan boya kesen canlı teşhis nabız (pulse) çizgisi
    """
    cx = size * 0.5
    cy = size * 0.5
    k = (size / 2048.0) * scale

    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    grad = make_diagonal_gradient(size)

    # 1. Pahlı geometrik "O" halkası maskesi
    r_out = 690.0 * k
    r_in = 495.0 * k
    cut = 0.30
    outer_pts = octagon_points(cx, cy, r_out, cut)
    inner_pts = octagon_points(cx, cy, r_in, cut)

    outer_mask = draw_rounded_polygon_mask(size, outer_pts, corner_blur=24.0 * k)
    inner_mask = draw_rounded_polygon_mask(size, inner_pts, corner_blur=18.0 * k)

    # Halka = outer - inner
    ring_mask = Image.new("L", (size, size), 0)
    om = outer_mask.load()
    im = inner_mask.load()
    rm = ring_mask.load()
    for y in range(size):
        for x in range(size):
            val = om[x, y] - im[x, y]
            rm[x, y] = val if val > 0 else 0

    # 2. Üst ve alt ECU devre tırnakları (halkaya ekli mikro donanım izleri)
    pin_layer = Image.new("L", (size, size), 0)
    pd = ImageDraw.Draw(pin_layer)
    tab_w = 52.0 * k
    tab_h = 84.0 * k
    for sx in (-165.0, 0.0, 165.0):
        tx = cx + sx * k
        # Üst devre tırnakları
        pd.rounded_rectangle(
            [tx - tab_w * 0.5, cy - r_out - tab_h * 0.45, tx + tab_w * 0.5, cy - r_out + tab_h * 0.55],
            radius=18.0 * k,
            fill=255,
        )
        # Alt devre tırnakları
        pd.rounded_rectangle(
            [tx - tab_w * 0.5, cy + r_out - tab_h * 0.55, tx + tab_w * 0.5, cy + r_out + tab_h * 0.45],
            radius=18.0 * k,
            fill=255,
        )

    # Ring + ECU tırnaklarını birleştir
    pl = pin_layer.load()
    for y in range(size):
        for x in range(size):
            if pl[x, y] > rm[x, y]:
                rm[x, y] = pl[x, y]

    if not monochrome:
        # Yumuşak neon dış ışıltı (aura)
        glow_mask = ring_mask.filter(ImageFilter.GaussianBlur(radius=42.0 * k))
        glow_img = Image.new("RGBA", (size, size), (0, 229, 160, 0))
        glow_rgb = grad.copy()
        glow_alpha = glow_mask.point(lambda v: int(v * 0.36))
        glow_img.paste(glow_rgb, (0, 0))
        glow_img.putalpha(glow_alpha)
        canvas = Image.alpha_composite(canvas, glow_img)

    # Halka gövdesini boya
    ring_img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    if monochrome:
        ring_img.paste((255, 255, 255), (0, 0, size, size))
    else:
        ring_img.paste(grad, (0, 0))
    ring_img.putalpha(ring_mask)
    canvas = Image.alpha_composite(canvas, ring_img)

    # 3. Merkez OBD-II J1962 16-pin trapez soket çerçevesi (48dp'de bile net okunur dolgun oran)
    trap_cy = cy + 6.0 * k
    w_top = 708.0 * k
    w_bot = 556.0 * k
    h_trap = 414.0 * k
    stroke_t = 38.0 * k

    trap_outer_pts = trapezoid_points(cx, trap_cy, w_top, w_bot, h_trap)
    trap_inner_pts = trapezoid_points(
        cx,
        trap_cy,
        w_top - stroke_t * 2.15,
        w_bot - stroke_t * 2.15,
        h_trap - stroke_t * 2.0,
    )
    trap_outer_mask = draw_rounded_polygon_mask(size, trap_outer_pts, corner_blur=15.0 * k)
    trap_inner_mask = draw_rounded_polygon_mask(size, trap_inner_pts, corner_blur=10.0 * k)

    if not monochrome:
        # Koyu metalik soket içi dolgusu
        core_fill = Image.new("RGBA", (size, size), SLATE_CORE + (0,))
        core_fill.putalpha(trap_outer_mask.point(lambda v: int(v * 0.94)))
        canvas = Image.alpha_composite(canvas, core_fill)

    # Soket çerçeve kenarı
    trap_border_mask = Image.new("L", (size, size), 0)
    tom = trap_outer_mask.load()
    tim = trap_inner_mask.load()
    tbm = trap_border_mask.load()
    for y in range(size):
        for x in range(size):
            val = tom[x, y] - tim[x, y]
            tbm[x, y] = val if val > 0 else 0

    trap_border = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    if monochrome:
        trap_border.paste((255, 255, 255), (0, 0, size, size))
    else:
        trap_border.paste(grad, (0, 0))
    trap_border.putalpha(trap_border_mask)
    canvas = Image.alpha_composite(canvas, trap_border)

    # 4. 2x8 OBD-II 16-Pin Terminalleri (Üst sıra 8 pin, Alt sıra 8 pin)
    pins_img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    pins_draw = ImageDraw.Draw(pins_img)

    # Üst 8 pin
    top_y = trap_cy - 102.0 * k
    top_span = 472.0 * k
    pin_w = 28.0 * k
    pin_h = 54.0 * k
    for i in range(8):
        px_x = cx - top_span * 0.5 + (i / 7.0) * top_span
        col = (255, 255, 255, 255) if monochrome else (PIN_TOP + (235,))
        pins_draw.rounded_rectangle(
            [px_x - pin_w * 0.5, top_y - pin_h * 0.5, px_x + pin_w * 0.5, top_y + pin_h * 0.5],
            radius=10.0 * k,
            fill=col,
        )

    # Alt 8 pin
    bot_y = trap_cy + 104.0 * k
    bot_span = 394.0 * k
    for i in range(8):
        px_x = cx - bot_span * 0.5 + (i / 7.0) * bot_span
        col = (255, 255, 255, 255) if monochrome else (PIN_BOT + (235,))
        pins_draw.rounded_rectangle(
            [px_x - pin_w * 0.5, bot_y - pin_h * 0.5, px_x + pin_w * 0.5, bot_y + pin_h * 0.5],
            radius=10.0 * k,
            fill=col,
        )

    canvas = Image.alpha_composite(canvas, pins_img)

    # 5. Canlı Teşhis Nabız (Pulse) Çizgisi — OBD-II soketinin tam ortasından geçen yüksek kontrastlı sinyal
    pulse_pts = [
        (cx - 448.0 * k, trap_cy),
        (cx - 196.0 * k, trap_cy),
        (cx - 134.0 * k, trap_cy + 56.0 * k),
        (cx - 42.0 * k, trap_cy - 136.0 * k),
        (cx + 56.0 * k, trap_cy + 126.0 * k),
        (cx + 134.0 * k, trap_cy - 44.0 * k),
        (cx + 194.0 * k, trap_cy),
        (cx + 448.0 * k, trap_cy),
    ]

    if not monochrome:
        # Nabız arkasında koyu kesme (okunabilirliği en üst düzeye çıkarır)
        cut_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        cd = ImageDraw.Draw(cut_layer)
        draw_thick_polyline(cd, pulse_pts, width=78.0 * k, color=(11, 18, 24, 185))
        canvas = Image.alpha_composite(canvas, cut_layer)

        # Neon nabız parıltısı
        pulse_glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        pgd = ImageDraw.Draw(pulse_glow)
        draw_thick_polyline(pgd, pulse_pts, width=62.0 * k, color=(0, 229, 160, 210))
        pulse_glow = pulse_glow.filter(ImageFilter.GaussianBlur(radius=22.0 * k))
        canvas = Image.alpha_composite(canvas, pulse_glow)

        # Ana nabız çizgisi (parlak beyaz-zümrüt çekirdek)
        pulse_main = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        pmd = ImageDraw.Draw(pulse_main)
        draw_thick_polyline(pmd, pulse_pts, width=42.0 * k, color=(0, 245, 185, 255))
        draw_thick_polyline(pmd, pulse_pts, width=22.0 * k, color=(240, 255, 252, 255))
        canvas = Image.alpha_composite(canvas, pulse_main)
    else:
        pulse_mono = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        pmd = ImageDraw.Draw(pulse_mono)
        draw_thick_polyline(pmd, pulse_pts, width=42.0 * k, color=(255, 255, 255, 255))
        canvas = Image.alpha_composite(canvas, pulse_mono)

    return canvas


def build_svg_source() -> str:
    """Keskin ölçeklenebilir vektörel Obtik logosu (assets/branding/obtik_logo.svg)."""
    return """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>
    <radialGradient id="bgGrad" cx="50%" cy="47%" r="68%">
      <stop offset="0%" stop-color="#15273A"/>
      <stop offset="100%" stop-color="#0B1218"/>
    </radialGradient>
    <linearGradient id="obtikGrad" x1="12%" y1="88%" x2="88%" y2="12%">
      <stop offset="0%" stop-color="#00E5A0"/>
      <stop offset="50%" stop-color="#00D9C6"/>
      <stop offset="100%" stop-color="#00C8FF"/>
    </linearGradient>
    <filter id="softGlow" x="-20%" y="-20%" width="140%" height="140%">
      <feGaussianBlur stdDeviation="14" result="blur"/>
      <feMerge>
        <feMergeNode in="blur"/>
        <feMergeNode in="SourceGraphic"/>
      </feMerge>
    </filter>
  </defs>

  <!-- Koyu otomotiv kokpit zemini -->
  <rect width="1024" height="1024" rx="224" fill="url(#bgGrad)"/>
  <circle cx="512" cy="512" r="425" fill="none" stroke="#00D9C6" stroke-opacity="0.14" stroke-width="3"/>

  <!-- Üst ve alt ECU devre terminalleri -->
  <g fill="url(#obtikGrad)">
    <rect x="416" y="148" width="26" height="44" rx="9"/>
    <rect x="499" y="148" width="26" height="44" rx="9"/>
    <rect x="582" y="148" width="26" height="44" rx="9"/>
    <rect x="416" y="832" width="26" height="44" rx="9"/>
    <rect x="499" y="832" width="26" height="44" rx="9"/>
    <rect x="582" y="832" width="26" height="44" rx="9"/>
  </g>

  <!-- Pahlı geometrik 'O' monogram halkası -->
  <path filter="url(#softGlow)" fill="url(#obtikGrad)" fill-rule="evenodd" d="
    M 278 167 L 746 167 L 857 278 L 857 746 L 746 857 L 278 857 L 167 746 L 167 278 Z
    M 339 264 L 685 264 L 760 339 L 760 685 L 685 760 L 339 760 L 264 685 L 264 339 Z
  "/>

  <!-- OBD-II J1962 16-pin trapez soket gövdesi -->
  <polygon points="357,426 667,426 634,604 390,604"
           fill="#0C1622" stroke="url(#obtikGrad)" stroke-width="18" stroke-linejoin="round"/>

  <!-- Üst 8 Pin (1-8) -->
  <g fill="#82F5FF">
    <rect x="403" y="458" width="12" height="23" rx="4"/>
    <rect x="432" y="458" width="12" height="23" rx="4"/>
    <rect x="461" y="458" width="12" height="23" rx="4"/>
    <rect x="491" y="458" width="12" height="23" rx="4"/>
    <rect x="520" y="458" width="12" height="23" rx="4"/>
    <rect x="549" y="458" width="12" height="23" rx="4"/>
    <rect x="579" y="458" width="12" height="23" rx="4"/>
    <rect x="608" y="458" width="12" height="23" rx="4"/>
  </g>

  <!-- Alt 8 Pin (9-16) -->
  <g fill="#3EF5B9">
    <rect x="421" y="546" width="12" height="23" rx="4"/>
    <rect x="445" y="546" width="12" height="23" rx="4"/>
    <rect x="470" y="546" width="12" height="23" rx="4"/>
    <rect x="494" y="546" width="12" height="23" rx="4"/>
    <rect x="518" y="546" width="12" height="23" rx="4"/>
    <rect x="543" y="546" width="12" height="23" rx="4"/>
    <rect x="567" y="546" width="12" height="23" rx="4"/>
    <rect x="591" y="546" width="12" height="23" rx="4"/>
  </g>

  <!-- Canlı Teşhis Nabız (Pulse) Çizgisi -->
  <polyline points="297,515 423,515 451,543 493,448 538,577 574,493 601,515 727,515"
            fill="none" stroke="#0B1218" stroke-width="38" stroke-linecap="round" stroke-linejoin="round" stroke-opacity="0.78"/>
  <polyline filter="url(#softGlow)"
            points="297,515 423,515 451,543 493,448 538,577 574,493 601,515 727,515"
            fill="none" stroke="#00F5B9" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/>
  <polyline points="297,515 423,515 451,543 493,448 538,577 574,493 601,515 727,515"
            fill="none" stroke="#F0FFFC" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
"""


def make_round_icon(square_rgb: Image.Image, target_size: int) -> Image.Image:
    """Anti-aliased dairesel ic_launcher_round.png üretir."""
    hi = target_size * 4
    resized = square_rgb.resize((hi, hi), Image.Resampling.LANCZOS).convert("RGBA")
    mask = Image.new("L", (hi, hi), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, hi - 1, hi - 1], fill=255)
    resized.putalpha(mask)
    return resized.resize((target_size, target_size), Image.Resampling.LANCZOS)


def main() -> None:
    BRANDING_DIR.mkdir(parents=True, exist_ok=True)

    print("1/5: 2048x2048 supersampled Obtik ana görselleri render ediliyor...")
    bg_2048 = make_dark_background(2048, include_tech_ring=True)
    bg_adaptive_2048 = make_dark_background(2048, include_tech_ring=False)

    # Tam ikon için amblem (scale 0.94 -> 1024px tuvalde ferah ve güçlü duruş)
    emblem_full_2048 = render_obtik_emblem(size=2048, scale=0.96, monochrome=False)
    full_icon_2048 = Image.alpha_composite(
        bg_2048.convert("RGBA"), emblem_full_2048
    ).convert("RGB")

    # Android Adaptive Icon foreground: güvenli %66 merkez bölgesine (108dp içinde ~72dp) tam oturur
    adaptive_fg_2048 = render_obtik_emblem(size=2048, scale=0.68, monochrome=False)
    adaptive_mono_2048 = render_obtik_emblem(size=2048, scale=0.66, monochrome=True)

    # Android 12+ SplashScreen API ikonu: 288dp tuvalde 160dp güvenli daire (%55) içinde
    splash_v31_2048 = render_obtik_emblem(size=2048, scale=0.56, monochrome=False)

    print("2/5: assets/branding/ master dosyaları kaydediliyor...")
    (BRANDING_DIR / "obtik_logo.svg").write_text(build_svg_source(), encoding="utf-8")

    icon_1024 = full_icon_2048.resize((1024, 1024), Image.Resampling.LANCZOS).convert("RGB")
    icon_1024.save(BRANDING_DIR / "obtik_icon_1024.png", format="PNG", optimize=True)

    adaptive_fg_1024 = adaptive_fg_2048.resize((1024, 1024), Image.Resampling.LANCZOS)
    adaptive_fg_1024.save(BRANDING_DIR / "obtik_adaptive_foreground.png", format="PNG", optimize=True)

    adaptive_bg_1024 = bg_adaptive_2048.resize((1024, 1024), Image.Resampling.LANCZOS).convert("RGB")
    adaptive_bg_1024.save(BRANDING_DIR / "obtik_adaptive_background.png", format="PNG", optimize=True)

    adaptive_mono_1024 = adaptive_mono_2048.resize((1024, 1024), Image.Resampling.LANCZOS)
    adaptive_mono_1024.save(BRANDING_DIR / "obtik_monochrome.png", format="PNG", optimize=True)

    print("3/5: Android mipmap, adaptive icon ve native splash kaynakları üretiliyor...")
    android_legacy_sizes = {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }
    android_adaptive_sizes = {
        "mdpi": 108,
        "hdpi": 162,
        "xhdpi": 216,
        "xxhdpi": 324,
        "xxxhdpi": 432,
    }
    android_splash_logo_sizes = {
        "mdpi": 144,
        "hdpi": 216,
        "xhdpi": 288,
        "xxhdpi": 432,
        "xxxhdpi": 576,
    }

    for density, px in android_legacy_sizes.items():
        mip_dir = ANDROID_RES / f"mipmap-{density}"
        mip_dir.mkdir(parents=True, exist_ok=True)
        # Kare/legacy ikon
        sq = full_icon_2048.resize((px, px), Image.Resampling.LANCZOS).convert("RGB")
        sq.save(mip_dir / "ic_launcher.png", format="PNG", optimize=True)
        # Yuvarlak ikon
        rnd = make_round_icon(full_icon_2048, px)
        rnd.save(mip_dir / "ic_launcher_round.png", format="PNG", optimize=True)

    for density, px in android_adaptive_sizes.items():
        drw_dir = ANDROID_RES / f"drawable-{density}"
        drw_dir.mkdir(parents=True, exist_ok=True)
        adaptive_fg_2048.resize((px, px), Image.Resampling.LANCZOS).save(
            drw_dir / "ic_launcher_foreground.png", format="PNG", optimize=True
        )
        bg_adaptive_2048.resize((px, px), Image.Resampling.LANCZOS).convert("RGB").save(
            drw_dir / "ic_launcher_background.png", format="PNG", optimize=True
        )
        adaptive_mono_2048.resize((px, px), Image.Resampling.LANCZOS).save(
            drw_dir / "ic_launcher_monochrome.png", format="PNG", optimize=True
        )

    for density, px in android_splash_logo_sizes.items():
        drw_dir = ANDROID_RES / f"drawable-{density}"
        drw_dir.mkdir(parents=True, exist_ok=True)
        emblem_full_2048.resize((px, px), Image.Resampling.LANCZOS).save(
            drw_dir / "launch_logo.png", format="PNG", optimize=True
        )
        # Android 12+ 288dp splash ikonu
        v31_px = android_adaptive_sizes[density]
        splash_v31_2048.resize((v31_px, v31_px), Image.Resampling.LANCZOS).save(
            drw_dir / "splash_icon_v31.png", format="PNG", optimize=True
        )

    # Adaptive icon XML (mipmap-anydpi-v26)
    anydpi_dir = ANDROID_RES / "mipmap-anydpi-v26"
    anydpi_dir.mkdir(parents=True, exist_ok=True)
    adaptive_xml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
"""
    (anydpi_dir / "ic_launcher.xml").write_text(adaptive_xml, encoding="utf-8")
    (anydpi_dir / "ic_launcher_round.xml").write_text(adaptive_xml, encoding="utf-8")

    print("4/5: iOS AppIcon.appiconset (alfa kanalsız düz opak RGB) ve LaunchImage üretiliyor...")
    contents_path = IOS_APPICON / "Contents.json"
    contents = json.loads(contents_path.read_text(encoding="utf-8"))
    generated_ios: dict[str, int] = {}
    for entry in contents["images"]:
        filename = entry["filename"]
        base_str = entry["size"].split("x")[0]
        scale_val = int(entry["scale"].replace("x", ""))
        px = int(round(float(base_str) * scale_val))
        if filename not in generated_ios:
            ios_img = full_icon_2048.resize((px, px), Image.Resampling.LANCZOS).convert("RGB")
            assert ios_img.mode == "RGB", f"iOS ikonu opak RGB olmalı: {filename}"
            ios_img.save(IOS_APPICON / filename, format="PNG", optimize=True)
            generated_ios[filename] = px

    # iOS LaunchImage (koyu #0B1218 arka plan üzerinde ortalanmış keskin Obtik amblemi)
    IOS_LAUNCH.mkdir(parents=True, exist_ok=True)
    ios_launch_sizes = {
        "LaunchImage.png": 144,
        "LaunchImage@2x.png": 288,
        "LaunchImage@3x.png": 432,
    }
    for fname, px in ios_launch_sizes.items():
        emblem_full_2048.resize((px, px), Image.Resampling.LANCZOS).save(
            IOS_LAUNCH / fname, format="PNG", optimize=True
        )

    print("5/5: Tamamlandı!")
    print(f"  - Master SVG + 4 PNG -> {BRANDING_DIR}")
    print(f"  - Android mipmap (5 yoğunluk x 2) + Adaptive/Monochrome/Splash (5 yoğunluk) -> {ANDROID_RES}")
    print(f"  - iOS AppIcon ({len(generated_ios)} opak RGB dosya) + LaunchImage (3 dosya) -> {IOS_APPICON}")


if __name__ == "__main__":
    main()
