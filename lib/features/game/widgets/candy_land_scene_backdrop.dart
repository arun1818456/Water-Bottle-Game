import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Pure-Flutter animated Candy Land scene with dripping pink frosting sky,
/// cupcake castle, swirl lollipops, candy canes, pastel rolling hills, and
/// a buttercream-glazed stage table.
class CandyLandSceneBackdrop extends StatefulWidget {
  const CandyLandSceneBackdrop({super.key});

  /// Paints a crisp static snapshot of the Candy Land scene onto [canvas].
  static void paintPreviewSnapshot(Canvas canvas, Size size) {
    const _StaticCandyLandPainter().paint(canvas, size);
    final rng = Random(99);
    final sparkles = List.generate(16, (_) => _SugarSparkle.random(rng));
    _AnimatedCandyLandPainter(
      progress: 0.25,
      sparkles: sparkles,
    ).paint(canvas, size);
  }

  @override
  State<CandyLandSceneBackdrop> createState() => _CandyLandSceneBackdropState();
}

class _CandyLandSceneBackdropState extends State<CandyLandSceneBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final List<_SugarSparkle> _sparkles;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final rng = Random(99);
    _sparkles = List.generate(20, (_) => _SugarSparkle.random(rng));
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 34),
    );
    if (!Get.testMode) {
      _controller.repeat();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!Get.testMode && !_controller.isAnimating) {
        _controller.repeat();
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_controller.isAnimating) {
        _controller.stop(canceled: false);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(
            child: CustomPaint(
              painter: _StaticCandyLandPainter(),
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AnimatedCandyLandPainter(
                    progress: _controller.value,
                    sparkles: _sparkles,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StaticCandyLandPainter extends CustomPainter {
  const _StaticCandyLandPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Pastel cotton-candy sky gradient
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.85),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFFF79C6),
            Color(0xFFFFB7E4),
            Color(0xFFFFE4F4),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.85)),
    );

    // Subtle top HUD readability scrim so white top bar icons remain clear
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.22),
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF4A0E38).withAlpha(115),
            const Color(0xFF4A0E38).withAlpha(35),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.22)),
    );

    // 2. Distant lavender-pink candy hills
    final backHills = Path()
      ..moveTo(0, h * 0.56)
      ..quadraticBezierTo(w * 0.22, h * 0.44, w * 0.48, h * 0.56)
      ..quadraticBezierTo(w * 0.76, h * 0.43, w, h * 0.55)
      ..lineTo(w, h * 0.84)
      ..lineTo(0, h * 0.84)
      ..close();
    canvas.drawPath(
      backHills,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF6A5DA), Color(0xFFFED0EC)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, h * 0.43, w, h * 0.41)),
    );

    // 3. Foreground pastel hills & cream sugar path
    final leftHill = Path()
      ..moveTo(0, h * 0.54)
      ..quadraticBezierTo(w * 0.28, h * 0.52, w * 0.48, h * 0.72)
      ..lineTo(w * 0.42, h * 0.84)
      ..lineTo(0, h * 0.84)
      ..close();
    canvas.drawPath(
      leftHill,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFD873), Color(0xFFF6AD4E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, h * 0.52, w * 0.48, h * 0.32)),
    );

    final rightHill = Path()
      ..moveTo(w * 0.55, h * 0.72)
      ..quadraticBezierTo(w * 0.78, h * 0.54, w, h * 0.58)
      ..lineTo(w, h * 0.84)
      ..lineTo(w * 0.52, h * 0.84)
      ..close();
    canvas.drawPath(
      rightHill,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFA7EA63), Color(0xFF69C943)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(w * 0.52, h * 0.54, w * 0.48, h * 0.30)),
    );

    // 4. Giant frosted cupcake house on left hill
    _drawCupcakeHouse(canvas, w, h);

    // 5. Swirl lollipops & candy canes
    _drawLollipop(canvas, w * 0.28, h * 0.66, 17, 56, const Color(0xFFFF3F98));
    _drawLollipop(canvas, w * 0.05, h * 0.72, 16, 48, const Color(0xFFFF3366));
    _drawCandyCane(canvas, w * 0.82, h * 0.58, 56, true);
    _drawCandyCane(canvas, w * 0.91, h * 0.61, 44, false);

    // Colorful gumdrops along foreground
    for (final (gx, gy, r, col) in [
      (w * 0.16, h * 0.81, 10.0, const Color(0xFF39C5FF)),
      (w * 0.23, h * 0.82, 8.5, const Color(0xFFFF5277)),
      (w * 0.78, h * 0.81, 9.5, const Color(0xFF39C5FF)),
      (w * 0.87, h * 0.82, 11.0, const Color(0xFFFF6E40)),
    ]) {
      canvas.drawCircle(Offset(gx, gy), r, Paint()..color = col);
      canvas.drawCircle(
        Offset(gx - r * 0.3, gy - r * 0.3),
        r * 0.28,
        Paint()..color = Colors.white.withAlpha(180),
      );
    }

    // 6. Dripping pink frosting along top border
    _drawTopFrostingDrips(canvas, w, h);

    // 7. Buttercream-glazed strawberry stage table at bottom
    _drawCandyTable(canvas, w, h);
  }

  void _drawCupcakeHouse(Canvas canvas, double w, double h) {
    final cx = w * 0.14;
    final baseY = h * 0.58;
    final cupW = 54.0;
    final cupH = 38.0;

    // Wafer base
    final basePath = Path()
      ..moveTo(cx - cupW * 0.5, baseY - cupH)
      ..lineTo(cx + cupW * 0.5, baseY - cupH)
      ..lineTo(cx + cupW * 0.38, baseY)
      ..lineTo(cx - cupW * 0.38, baseY)
      ..close();
    canvas.drawPath(basePath, Paint()..color = const Color(0xFFD68D54));

    // Arched chocolate door
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - 8, baseY - 22, 16, 22),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF6B321A),
    );

    // Swirled cream frosting roof tiers
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, baseY - cupH - 4), width: cupW + 12, height: 24),
      Paint()..color = const Color(0xFFFFE4F0),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, baseY - cupH - 18), width: cupW * 0.78, height: 22),
      Paint()..color = const Color(0xFFFF9BD2),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, baseY - cupH - 30), width: cupW * 0.45, height: 18),
      Paint()..color = const Color(0xFFFFE4F0),
    );
    // Cherry on top
    canvas.drawCircle(
      Offset(cx, baseY - cupH - 42),
      6.5,
      Paint()..color = const Color(0xFFFF2E63),
    );
  }

  void _drawLollipop(
      Canvas canvas, double cx, double cy, double r, double stickH, Color color) {
    canvas.drawLine(
      Offset(cx, cy),
      Offset(cx, cy + stickH),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(cx, cy), r, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(cx, cy),
      r * 0.76,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      r * 0.36,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );
  }

  void _drawCandyCane(
      Canvas canvas, double cx, double baseY, double height, bool tiltRight) {
    canvas.save();
    canvas.translate(cx, baseY);
    canvas.rotate(tiltRight ? 0.14 : -0.14);
    final canePath = Path()
      ..moveTo(0, 0)
      ..lineTo(0, -height * 0.72)
      ..arcToPoint(
        Offset(18, -height * 0.72),
        radius: const Radius.circular(9),
        clockwise: true,
      );
    canvas.drawPath(
      canePath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      canePath,
      Paint()
        ..color = const Color(0xFFFF3864)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.0
        ..strokeCap = StrokeCap.round,
    );
    // White candy stripes
    for (int i = 0; i < 4; i++) {
      final y = -8.0 - i * 10.0;
      canvas.drawLine(
        Offset(-4, y),
        Offset(4, y - 3),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 3.5,
      );
    }
    canvas.restore();
  }

  void _drawTopFrostingDrips(Canvas canvas, double w, double h) {
    final dripPath = Path()..moveTo(0, 0)..lineTo(w, 0);
    const dripCount = 9;
    final step = w / dripCount;
    dripPath.lineTo(w, h * 0.045);
    for (int i = dripCount; i > 0; i--) {
      final xEnd = (i - 1) * step;
      final xMid = xEnd + step * 0.5;
      final dip = i.isEven ? h * 0.075 : h * 0.055;
      dripPath.quadraticBezierTo(xMid, dip, xEnd, h * 0.042);
    }
    dripPath.close();
    canvas.drawPath(
      dripPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFF59B0), Color(0xFFFF8CD0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.08)),
    );
  }

  void _drawCandyTable(Canvas canvas, double w, double h) {
    final tableTop = h * 0.835;
    final lipH = h * 0.045;

    // Golden-caramel table surface
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop, w, lipH),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFDC6E), Color(0xFFF6B73E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, tableTop, w, lipH)),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop, w, 2.5),
      Paint()..color = const Color(0xFFFFF4B8),
    );

    // Strawberry-pink base under table
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop + lipH, w, h - (tableTop + lipH)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFF5CA8), Color(0xFFD93182)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(
            Rect.fromLTWH(0, tableTop + lipH, w, h - (tableTop + lipH))),
    );

    // Cream frosting drips hanging over the front edge
    final drip = Path()..moveTo(0, tableTop + lipH - 2);
    const count = 8;
    final step = w / count;
    for (int i = 0; i < count; i++) {
      final xStart = i * step;
      final xMid = xStart + step * 0.5;
      final depth = i.isEven ? 18.0 : 12.0;
      drip.quadraticBezierTo(xMid, tableTop + lipH + depth, xStart + step, tableTop + lipH - 2);
    }
    drip.lineTo(w, tableTop + lipH - 4);
    drip.lineTo(0, tableTop + lipH - 4);
    drip.close();
    canvas.drawPath(drip, Paint()..color = const Color(0xFFFFE599));
  }

  @override
  bool shouldRepaint(covariant _StaticCandyLandPainter oldDelegate) => false;
}

class _SugarSparkle {
  final double x;
  final double y;
  final double size;
  final double phase;
  final Color color;

  const _SugarSparkle({
    required this.x,
    required this.y,
    required this.size,
    required this.phase,
    required this.color,
  });

  factory _SugarSparkle.random(Random rng) {
    const palette = [
      Colors.white,
      Color(0xFFFFE082),
      Color(0xFF80E5FF),
      Color(0xFFFF9BD2),
    ];
    return _SugarSparkle(
      x: rng.nextDouble(),
      y: 0.12 + rng.nextDouble() * 0.65,
      size: 2.0 + rng.nextDouble() * 2.8,
      phase: rng.nextDouble() * pi * 2,
      color: palette[rng.nextInt(palette.length)],
    );
  }
}

class _AnimatedCandyLandPainter extends CustomPainter {
  final double progress;
  final List<_SugarSparkle> sparkles;

  const _AnimatedCandyLandPainter({
    required this.progress,
    required this.sparkles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Drifting cream clouds
    _drawCloud(canvas, ((w * 0.24 + progress * w) % (w + 110)) - 55, h * 0.16, 0.95);
    _drawCloud(canvas, ((w * 0.76 + progress * w * 0.65) % (w + 110)) - 55, h * 0.22, 0.80);

    // 2. Twinkling pastel sugar crystals
    for (final s in sparkles) {
      final t = progress * pi * 2 + s.phase;
      final sx = s.x * w + sin(t) * 6;
      final sy = s.y * h + cos(t * 0.8) * 6;
      final alpha = (80 + 130 * (0.5 + 0.5 * sin(t * 2))).round().clamp(30, 220);
      canvas.drawCircle(
        Offset(sx, sy),
        s.size,
        Paint()..color = s.color.withAlpha(alpha),
      );
    }
  }

  void _drawCloud(Canvas canvas, double cx, double cy, double scale) {
    final p = Paint()..color = const Color(0xFFFFF5FA).withAlpha(235);
    canvas.drawCircle(Offset(cx - 16 * scale, cy), 14 * scale, p);
    canvas.drawCircle(Offset(cx, cy - 5 * scale), 18 * scale, p);
    canvas.drawCircle(Offset(cx + 18 * scale, cy), 13 * scale, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 26 * scale, cy - 2 * scale, 54 * scale, 16 * scale),
        Radius.circular(8 * scale),
      ),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedCandyLandPainter oldDelegate) => true;
}
