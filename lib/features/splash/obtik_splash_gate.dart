import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/obtik_brand_logo.dart';

/// Uygulama açılışında ~2 saniye (`2000 ms`) gösterilen, yumuşak giriş/çıkış
/// animasyonlu ve kendi kendine ana ekrana geçen Obtik tanıtım ekranı.
///
/// - Merkezde hafif parlayan aura efektli [ObtikBrandLogo],
/// - Altında dengeli satır kırılımlı `Obtik: OBD & Araç Arıza Teşhis` başlığı,
/// - Alt imza alanında zarif harf aralıklı `by Zaralıoğlu` imzası yer alır.
/// - Tüm [Timer] ve [AnimationController] kaynakları `dispose()` içinde kesinlikle temizlenir.
class ObtikSplashGate extends StatefulWidget {
  const ObtikSplashGate({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 2000),
  });

  final Widget child;
  final Duration duration;

  @override
  State<ObtikSplashGate> createState() => _ObtikSplashGateState();
}

class _ObtikSplashGateState extends State<ObtikSplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _introController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  Timer? _dismissTimer;
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _fadeAnim = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOutCubic,
    );
    _scaleAnim = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: Curves.easeOutBack,
      ),
    );
    _introController.forward();

    if (widget.duration <= Duration.zero) {
      _showSplash = false;
    } else {
      _dismissTimer = Timer(widget.duration, () {
        if (!mounted) return;
        setState(() => _showSplash = false);
      });
    }
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 360),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: child,
      ),
      child: _showSplash
          ? _ObtikSplashContent(
              key: const Key('obtik_splash_screen'),
              fadeAnim: _fadeAnim,
              scaleAnim: _scaleAnim,
            )
          : KeyedSubtree(
              key: const Key('obtik_main_content'),
              child: widget.child,
            ),
    );
  }
}

class _ObtikSplashContent extends StatelessWidget {
  const _ObtikSplashContent({
    super.key,
    required this.fadeAnim,
    required this.scaleAnim,
  });

  final Animation<double> fadeAnim;
  final Animation<double> scaleAnim;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ObtikBrand.splashBg,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.18),
            radius: 0.95,
            colors: [
              Color(0xFF132436),
              ObtikBrand.splashBg,
              Color(0xFF070C12),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 520;
              final logoSize = compact ? 92.0 : 124.0;
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 20,
                ),
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: fadeAnim,
                      child: ScaleTransition(
                        scale: scaleAnim,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: ObtikBrand.emeraldAccent
                                        .withValues(alpha: 0.22),
                                    blurRadius: 48,
                                    spreadRadius: 6,
                                  ),
                                  BoxShadow(
                                    color: ObtikBrand.cyanAccent
                                        .withValues(alpha: 0.14),
                                    blurRadius: 72,
                                    spreadRadius: 12,
                                  ),
                                ],
                              ),
                              child: ObtikBrandLogo(
                                key: const Key('obtik_splash_logo'),
                                size: logoSize,
                                showBackdrop: true,
                                showGlow: true,
                              ),
                            ),
                            SizedBox(height: compact ? 18 : 26),
                            const Text(
                              ObtikBrand.fullAppName,
                              key: Key('obtik_splash_title'),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                                height: 1.3,
                                color: ObtikTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: 56,
                              height: 3,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                gradient: const LinearGradient(
                                  colors: [
                                    ObtikBrand.emeraldAccent,
                                    ObtikBrand.cyanAccent,
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(flex: 4),
                    FadeTransition(
                      opacity: fadeAnim,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ObtikBrand.signature,
                            key: const Key('obtik_splash_signature'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 2.6,
                              color: ObtikTheme.textMuted
                                  .withValues(alpha: 0.92),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
