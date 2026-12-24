import 'package:flutter/material.dart';

/// Obtik uygulama genelindeki tekil marka sabitleri (`com.zaralioglu.obtik` / `by Zaralıoğlu`).
class ObtikBrand {
  static const String shortName = 'Obtik';
  static const String fullAppName = 'Obtik: OBD & Araç Arıza Teşhis';
  static const String subtitle = 'OBD & Araç Arıza Teşhis';
  static const String signature = 'by Zaralıoğlu';
  static const Color splashBg = Color(0xFF0B1218);
  static const Color emeraldAccent = Color(0xFF00E5A0);
  static const Color cyanAccent = Color(0xFF00C8FF);
}

/// Uygulama içi tüm marka alanlarında (Splash, Ana Ekran, Ayarlar/Hakkında, Bağlantı)
/// her ekran yoğunluğunda jilet keskinliğinde çizilen vektörel Obtik logosu.
///
/// Sembol: Pahlı geometrik "O" monogramı + üst/alt ECU devre uçları +
/// OBD-II J1962 16-pin trapez soket + canlı teşhis nabız (pulse) sinyali.
class ObtikBrandLogo extends StatelessWidget {
  const ObtikBrandLogo({
    super.key,
    this.size = 96,
    this.showBackdrop = true,
    this.showGlow = true,
    this.borderRadius,
  });

  final double size;
  final bool showBackdrop;
  final bool showGlow;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(size * 0.24);
    Widget mark = CustomPaint(
      size: Size.square(size),
      painter: _ObtikLogoPainter(
        showBackdrop: showBackdrop,
        showGlow: showGlow,
      ),
    );
    if (showBackdrop) {
      mark = ClipRRect(
        borderRadius: radius,
        child: mark,
      );
    }
    return Semantics(
      label: ObtikBrand.fullAppName,
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: mark,
      ),
    );
  }
}

class _ObtikLogoPainter extends CustomPainter {
  const _ObtikLogoPainter({
    required this.showBackdrop,
    required this.showGlow,
  });

  final bool showBackdrop;
  final bool showGlow;

  Path _chamferedOctagon(Offset c, double r, double cut) {
    final f = r * (1.0 - cut);
    return Path()
      ..moveTo(c.dx - f, c.dy - r)
      ..lineTo(c.dx + f, c.dy - r)
      ..lineTo(c.dx + r, c.dy - f)
      ..lineTo(c.dx + r, c.dy + f)
      ..lineTo(c.dx + f, c.dy + r)
      ..lineTo(c.dx - f, c.dy + r)
      ..lineTo(c.dx - r, c.dy + f)
      ..lineTo(c.dx - r, c.dy - f)
      ..close();
  }

  Path _trapezoid(Offset c, double wTop, double wBot, double h) {
    final ht = wTop * 0.5;
    final hb = wBot * 0.5;
    final hh = h * 0.5;
    return Path()
      ..moveTo(c.dx - ht, c.dy - hh)
      ..lineTo(c.dx + ht, c.dy - hh)
      ..lineTo(c.dx + hb, c.dy + hh)
      ..lineTo(c.dx - hb, c.dy + hh)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(size.width * 0.5, size.height * 0.5);
    final k = s / 1024.0;
    final rect = Offset.zero & size;

    if (showBackdrop) {
      final bgPaint = Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.06),
          radius: 0.72,
          colors: [Color(0xFF15273A), Color(0xFF0B1218)],
        ).createShader(rect);
      canvas.drawRect(rect, bgPaint);

      final ringPaint = Paint()
        ..color = const Color(0xFF00D9C6).withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (3.5 * k).clamp(0.8, 4.0);
      canvas.drawCircle(c, 428 * k, ringPaint);
    }

    const grad = LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [Color(0xFF00E5A0), Color(0xFF00D9C6), Color(0xFF00C8FF)],
    );
    final gradShader = grad.createShader(rect);

    // 1. Pahlı geometrik "O" halkası
    final rOut = 332 * k;
    final rIn = 238 * k;
    final ringPath = Path.combine(
      PathOperation.difference,
      _chamferedOctagon(c, rOut, 0.30),
      _chamferedOctagon(c, rIn, 0.30),
    );

    // 2. Üst ve alt ECU devre tırnakları
    final tabW = 26 * k;
    final tabH = 42 * k;
    final tabsPath = Path();
    for (final dx in const [-80.0, 0.0, 80.0]) {
      final x = c.dx + dx * k;
      tabsPath.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x - tabW * 0.5,
            c.dy - rOut - tabH * 0.44,
            tabW,
            tabH,
          ),
          Radius.circular(8 * k),
        ),
      );
      tabsPath.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x - tabW * 0.5,
            c.dy + rOut - tabH * 0.56,
            tabW,
            tabH,
          ),
          Radius.circular(8 * k),
        ),
      );
    }

    if (showGlow) {
      final auraPaint = Paint()
        ..shader = gradShader
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, (16 * k).clamp(2.0, 24.0))
        ..color = const Color(0x5500E5A0);
      canvas.drawPath(ringPath, auraPaint);
    }

    final solidGradPaint = Paint()
      ..shader = gradShader
      ..style = PaintingStyle.fill;
    canvas.drawPath(ringPath, solidGradPaint);
    canvas.drawPath(tabsPath, solidGradPaint);

    // 3. Merkez OBD-II 16-pin trapez soket
    final trapCenter = Offset(c.dx, c.dy + 3 * k);
    final trapPath = _trapezoid(trapCenter, 344 * k, 270 * k, 200 * k);

    canvas.drawPath(
      trapPath,
      Paint()
        ..color = const Color(0xEE0C1622)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      trapPath,
      Paint()
        ..shader = gradShader
        ..style = PaintingStyle.stroke
        ..strokeWidth = (18 * k).clamp(1.2, 22.0)
        ..strokeJoin = StrokeJoin.round,
    );

    // 4. 2x8 OBD-II pin noktaları
    final pinW = (13.5 * k).clamp(1.0, 16.0);
    final pinH = (26.0 * k).clamp(1.8, 30.0);
    final pinR = Radius.circular((4.5 * k).clamp(0.5, 6.0));
    final topPinPaint = Paint()..color = const Color(0xEB82F5FF);
    final botPinPaint = Paint()..color = const Color(0xEB3EF5B9);

    for (var i = 0; i < 8; i++) {
      final frac = i / 7.0;
      final tx = c.dx - 114 * k + frac * 228 * k;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(tx, trapCenter.dy - 49 * k),
            width: pinW,
            height: pinH,
          ),
          pinR,
        ),
        topPinPaint,
      );
      final bx = c.dx - 95 * k + frac * 190 * k;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(bx, trapCenter.dy + 50 * k),
            width: pinW,
            height: pinH,
          ),
          pinR,
        ),
        botPinPaint,
      );
    }

    // 5. Canlı teşhis nabız (pulse) dalgası
    final pulse = Path()
      ..moveTo(c.dx - 216 * k, trapCenter.dy)
      ..lineTo(c.dx - 95 * k, trapCenter.dy)
      ..lineTo(c.dx - 65 * k, trapCenter.dy + 27 * k)
      ..lineTo(c.dx - 20 * k, trapCenter.dy - 66 * k)
      ..lineTo(c.dx + 27 * k, trapCenter.dy + 61 * k)
      ..lineTo(c.dx + 65 * k, trapCenter.dy - 21 * k)
      ..lineTo(c.dx + 94 * k, trapCenter.dy)
      ..lineTo(c.dx + 216 * k, trapCenter.dy);

    canvas.drawPath(
      pulse,
      Paint()
        ..color = const Color(0xBF0B1218)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (36 * k).clamp(2.4, 40.0)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    if (showGlow) {
      canvas.drawPath(
        pulse,
        Paint()
          ..color = const Color(0xCC00E5A0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (26 * k).clamp(2.0, 30.0)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, (9 * k).clamp(1.2, 12.0)),
      );
    }

    canvas.drawPath(
      pulse,
      Paint()
        ..color = const Color(0xFF00F5B9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (20 * k).clamp(1.6, 24.0)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      pulse,
      Paint()
        ..color = const Color(0xFFF0FFFC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (10.5 * k).clamp(1.0, 13.0)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ObtikLogoPainter oldDelegate) =>
      oldDelegate.showBackdrop != showBackdrop ||
      oldDelegate.showGlow != showGlow;
}
