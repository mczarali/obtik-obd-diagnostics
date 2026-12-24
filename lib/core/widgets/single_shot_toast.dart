import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// Tek menü oturumunda yalnızca bir kez gösterilen ve tam 2 saniye sonra
/// otomatik kapanan kayan uyarı bildirimi yöneticisi.
class SingleShotToastController {
  SingleShotToastController({
    this.duration = const Duration(seconds: 2),
  });

  final Duration duration;
  OverlayEntry? _activeEntry;
  Timer? _dismissTimer;
  bool _shownInCurrentSession = false;

  bool get hasShownInSession => _shownInCurrentSession;
  bool get isVisible => _activeEntry != null;

  /// Bağlantı kopma döngüsü gibi yeni pasif oturumlar için uyarı kilidini sıfırlar.
  void resetSession() {
    _shownInCurrentSession = false;
  }

  /// Menü girişi başına yalnızca 1 kez uyarıyı gösterir; 2 saniye sonra kaldırır.
  void showOncePerSession(
    BuildContext context, {
    String message = 'OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.',
  }) {
    if (_shownInCurrentSession) return;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    _shownInCurrentSession = true;

    _removeCurrent();

    _activeEntry = OverlayEntry(
      builder: (ctx) => Positioned(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(ctx).padding.bottom + 24,
        child: IgnorePointer(
          child: Material(
            color: Colors.transparent,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  key: const Key('offline_obd_toast'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: ObtikTheme.surfaceToast,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: ObtikTheme.warningAmber.withValues(alpha: 0.7),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.link_off_rounded,
                        color: ObtikTheme.warningAmber,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          message,
                          style: const TextStyle(
                            color: ObtikTheme.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(_activeEntry!);
    _dismissTimer = Timer(duration, _removeCurrent);
  }

  void _removeCurrent() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }

  void dispose() {
    _removeCurrent();
  }
}
