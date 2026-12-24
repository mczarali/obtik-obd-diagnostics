import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../app/obtik_controller.dart';
import '../../../core/widgets/obtik_brand_logo.dart';
import '../models/app_update_models.dart';

/// Tarayıcı veya Android DownloadManager KULLANMADAN doğrudan uygulama içinde
/// APK indirip SHA-256 doğrulayan ve yerel Android paket güncelleyiciyi başlatan alt sayfa.
class AppUpdateSheet extends StatefulWidget {
  const AppUpdateSheet({
    super.key,
    required this.controller,
    this.autoStartDownload = true,
  });

  final ObtikController controller;
  final bool autoStartDownload;

  static Future<void> show(
    BuildContext context, {
    required ObtikController controller,
    bool autoStartDownload = true,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ObtikTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AppUpdateSheet(
        controller: controller,
        autoStartDownload: autoStartDownload,
      ),
    );
  }

  @override
  State<AppUpdateSheet> createState() => _AppUpdateSheetState();
}

class _AppUpdateSheetState extends State<AppUpdateSheet> {
  @override
  void initState() {
    super.initState();
    if (widget.autoStartDownload) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final st = widget.controller.updateState;
        if (st.phase == AppUpdatePhase.available ||
            st.phase == AppUpdatePhase.cancelled ||
            st.phase == AppUpdatePhase.error) {
          widget.controller.startInAppUpdateDownload();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final installed = ctrl.installedAppVersion;
        final st = ctrl.updateState;
        final release = st.release ?? ctrl.availableUpdate;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const ObtikBrandLogo(size: 38, showGlow: false),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Uygulama İçi Güncelleme',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              release != null
                                  ? '${installed.shortLabel} → ${release.displayVersion} • ${release.formattedApkSize}'
                                  : installed.displayLabel,
                              key: const Key('update_version_summary'),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: ObtikTheme.electricCyan,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('update_sheet_close_button'),
                        tooltip: 'Kapat',
                        onPressed: () {
                          if (st.phase == AppUpdatePhase.downloading) {
                            ctrl.cancelInAppUpdateDownload();
                          }
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  if (release != null && release.releaseNotes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ObtikTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ObtikTheme.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sürüm Notları',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: ObtikTheme.emeraldMint,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            release.releaseNotes,
                            key: const Key('update_release_notes_text'),
                            style: const TextStyle(
                              fontSize: 12.2,
                              height: 1.4,
                              color: ObtikTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _buildProgressSection(st),
                  const SizedBox(height: 14),
                  _buildActions(context, ctrl, st),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgressSection(AppUpdateState st) {
    final isDownloading = st.phase == AppUpdatePhase.downloading;
    final isVerifying = st.phase == AppUpdatePhase.verifyingSha256;
    final isError = st.phase == AppUpdatePhase.error;
    final needsPerm = st.phase == AppUpdatePhase.needsInstallPermission;
    final ready = st.phase == AppUpdatePhase.readyToInstall ||
        st.phase == AppUpdatePhase.installing;

    final Color accent = isError
        ? ObtikTheme.criticalText
        : (needsPerm
            ? ObtikTheme.warningAmber
            : (ready ? ObtikTheme.emeraldMint : ObtikTheme.electricCyan));

    return Container(
      key: const Key('update_progress_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDownloading || isVerifying) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    isVerifying
                        ? 'SHA-256 güvenlik özeti doğrulanıyor...'
                        : 'Doğrudan uygulama içine indiriliyor (%${st.progressPercent})',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
                if (isDownloading && st.formattedSpeed.isNotEmpty)
                  Text(
                    st.formattedSpeed,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: ObtikTheme.textMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                key: const Key('update_download_progress_bar'),
                minHeight: 8,
                value: isVerifying ? null : st.progressFraction,
                color: accent,
                backgroundColor: ObtikTheme.obsidianBg,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              st.formattedDownloaded,
              key: const Key('update_downloaded_bytes_text'),
              style: const TextStyle(
                fontSize: 11.5,
                color: ObtikTheme.textMuted,
              ),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : (needsPerm
                          ? Icons.admin_panel_settings_outlined
                          : (ready
                              ? Icons.verified_rounded
                              : Icons.system_update_rounded)),
                  color: accent,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    st.messageTurkish ??
                        'Güncelleme paketi doğrudan uygulama içine indirilecek ve doğrulanacaktır.',
                    key: const Key('update_status_message_text'),
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: isError ? accent : ObtikTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActions(
    BuildContext context,
    ObtikController ctrl,
    AppUpdateState st,
  ) {
    if (st.phase == AppUpdatePhase.downloading ||
        st.phase == AppUpdatePhase.verifyingSha256) {
      return OutlinedButton.icon(
        key: const Key('update_cancel_button'),
        onPressed: ctrl.cancelInAppUpdateDownload,
        icon: const Icon(Icons.close_rounded, size: 18),
        label: const Text('İndirmeyi İptal Et'),
      );
    }

    if (st.phase == AppUpdatePhase.needsInstallPermission) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            key: const Key('update_open_permission_button'),
            style: FilledButton.styleFrom(
              backgroundColor: ObtikTheme.warningAmber,
              foregroundColor: ObtikTheme.obsidianBg,
            ),
            onPressed: ctrl.openInstallPermissionSettings,
            icon: const Icon(Icons.settings_rounded, size: 18),
            label: const Text('Kurulum İznini Aç'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('update_install_button'),
            onPressed: ctrl.installDownloadedUpdate,
            icon: const Icon(Icons.install_mobile_rounded, size: 18),
            label: const Text('İzni Verdim, Güncellemeyi Kur'),
          ),
        ],
      );
    }

    if (st.phase == AppUpdatePhase.readyToInstall ||
        st.phase == AppUpdatePhase.installing) {
      return FilledButton.icon(
        key: const Key('update_install_button'),
        style: FilledButton.styleFrom(
          backgroundColor: ObtikTheme.emeraldMint,
          foregroundColor: ObtikTheme.obsidianBg,
        ),
        onPressed: st.phase == AppUpdatePhase.installing
            ? null
            : ctrl.installDownloadedUpdate,
        icon: const Icon(Icons.install_mobile_rounded, size: 18),
        label: Text(
          st.phase == AppUpdatePhase.installing
              ? 'Yükleyici Açılıyor...'
              : 'Güncellemeyi Kur',
        ),
      );
    }

    if (st.phase == AppUpdatePhase.error ||
        st.phase == AppUpdatePhase.cancelled) {
      return FilledButton.icon(
        key: const Key('update_retry_button'),
        onPressed: ctrl.startInAppUpdateDownload,
        icon: const Icon(Icons.refresh_rounded, size: 18),
        label: const Text('Tekrar Dene'),
      );
    }

    return FilledButton.icon(
      key: const Key('update_start_download_button'),
      onPressed: ctrl.availableUpdate == null
          ? null
          : ctrl.startInAppUpdateDownload,
      icon: const Icon(Icons.download_rounded, size: 18),
      label: const Text('İndir ve Kur'),
    );
  }
}
