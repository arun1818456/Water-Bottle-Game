import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Pure-Flutter animated underwater coral reef scene used behind the Ocean theme.
///
/// Static coral ledges, sea floor, and distant fish silhouettes are cached inside
/// a [RepaintBoundary] so only sun rays, swimming fish, and rising 3D bubbles
/// animate each frame.
class UnderwaterSceneBackdrop extends StatefulWidget {
  const UnderwaterSceneBackdrop({super.key});

  /// Paints a crisp static snapshot of the Coral Reef scene onto [canvas]
  /// (used to generate/render the Shop preview image).
  static void paintPreviewSnapshot(Canvas canvas, Size size) {
    const _StaticUnderwaterReefPainter().paint(canvas, size);
    final rng = Random(42);
    final bubbles = List.generate(18, (_) => _OceanBubble.random(rng));
    _AnimatedUnderwaterLifePainter(
      progress: 0.18,
      bubbles: bubbles,
    ).paint(canvas, size);
  }

  @override
  State<UnderwaterSceneBackdrop> createState() =>
      _UnderwaterSceneBackdropState();
}

class _UnderwaterSceneBackdropState extends State<UnderwaterSceneBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final List<_OceanBubble> _bubbles;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final rng = Random(42);
    _bubbles = List.generate(24, (_) => _OceanBubble.random(rng));
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 48),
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
          // 1. Static painted ocean gradient, reef shelves, corals & sandy floor
          const RepaintBoundary(
            child: CustomPaint(
              painter: _StaticUnderwaterReefPainter(),
            ),
          ),

          // 2. Animated god-rays, swimming tropical fish, and 3D glossy bubbles
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AnimatedUnderwaterLifePainter(
                    progress: _controller.value,
                    bubbles: _bubbles,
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

class _StaticUnderwaterReefPainter extends CustomPainter {
  const _StaticUnderwaterReefPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Ocean water depth gradient
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF1B86CE), // Sunlit surface cyan-blue
          Color(0xFF10609B), // Mid ocean azure
          Color(0xFF093E69), // Deeper reef blue
          Color(0xFF062948), // Seafloor shadow
        ],
        stops: [0.0, 0.34, 0.72, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // 2. Distant background reef silhouettes
    _drawDistantReefs(canvas, w, h);

    // 3. Distant silhouette school of small fish
    _drawDistantFishSchool(canvas, w, h);

    // 4. Sandy ocean floor at the bottom
    _drawSandyFloor(canvas, w, h);

    // 5. Left & right tiered coral reef ledges + corals + kelp
    _drawLeftReefCluster(canvas, w, h);
    _drawRightReefCluster(canvas, w, h);
  }

  void _drawDistantReefs(Canvas canvas, double w, double h) {
    final farPaint = Paint()..color = const Color(0xFF08395E).withAlpha(140);

    final leftFar = Path()
      ..moveTo(0, h * 0.50)
      ..quadraticBezierTo(w * 0.18, h * 0.46, w * 0.28, h * 0.60)
      ..lineTo(w * 0.36, h * 0.85)
      ..lineTo(0, h * 0.85)
      ..close();
    canvas.drawPath(leftFar, farPaint);

    final rightFar = Path()
      ..moveTo(w, h * 0.44)
      ..quadraticBezierTo(w * 0.76, h * 0.42, w * 0.68, h * 0.56)
      ..quadraticBezierTo(w * 0.60, h * 0.68, w * 0.55, h * 0.84)
      ..lineTo(w, h * 0.84)
      ..close();
    canvas.drawPath(rightFar, farPaint);
  }

  void _drawDistantFishSchool(Canvas canvas, double w, double h) {
    final fishPaint = Paint()..color = const Color(0xFF073153).withAlpha(160);
    final offsets = [
      Offset(w * 0.38, h * 0.38),
      Offset(w * 0.44, h * 0.36),
      Offset(w * 0.49, h * 0.40),
      Offset(w * 0.41, h * 0.43),
      Offset(w * 0.47, h * 0.45),
      Offset(w * 0.54, h * 0.42),
      Offset(w * 0.60, h * 0.44),
      Offset(w * 0.56, h * 0.47),
    ];

    for (var i = 0; i < offsets.length; i++) {
      final c = offsets[i];
      final s = 6.5 + (i % 3) * 1.8;
      final body = Path()
        ..moveTo(c.dx + s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy - s * 0.48, c.dx - s * 0.7, c.dy)
        ..lineTo(c.dx - s * 1.15, c.dy - s * 0.35)
        ..lineTo(c.dx - s * 1.15, c.dy + s * 0.35)
        ..lineTo(c.dx - s * 0.7, c.dy)
        ..quadraticBezierTo(c.dx, c.dy + s * 0.48, c.dx + s, c.dy)
        ..close();
      canvas.drawPath(body, fishPaint);
    }
  }

  void _drawSandyFloor(Canvas canvas, double w, double h) {
    final floorTop = h * 0.84;
    final sandPath = Path()
      ..moveTo(0, floorTop + 14)
      ..quadraticBezierTo(w * 0.25, floorTop - 4, w * 0.52, floorTop + 6)
      ..quadraticBezierTo(w * 0.78, floorTop + 16, w, floorTop)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final sandPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFC9B07F),
          Color(0xFFA78E60),
          Color(0xFF7B6540),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, floorTop - 6, w, h - floorTop + 6));
    canvas.drawPath(sandPath, sandPaint);

    // Soft sandy light ripples
    final ripplePaint = Paint()
      ..color = const Color(0xFFE7D3A3).withAlpha(70)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawArc(
      Rect.fromLTWH(w * 0.14, floorTop + 26, w * 0.32, 22),
      0.1,
      2.6,
      false,
      ripplePaint,
    );
    canvas.drawArc(
      Rect.fromLTWH(w * 0.54, floorTop + 34, w * 0.28, 18),
      0.2,
      2.4,
      false,
      ripplePaint,
    );

    // Small smooth pebbles near bottom corners
    final pebblePaint = Paint()..color = const Color(0xFF6B5D4D);
    final pebbles = [
      Rect.fromLTWH(w * 0.06, h * 0.92, 20, 11),
      Rect.fromLTWH(w * 0.12, h * 0.94, 13, 8),
      Rect.fromLTWH(w * 0.84, h * 0.93, 22, 11),
      Rect.fromLTWH(w * 0.90, h * 0.90, 14, 9),
    ];
    for (final rect in pebbles) {
      canvas.drawOval(rect, pebblePaint);
    }
  }

  void _drawLeftReefCluster(Canvas canvas, double w, double h) {
    // Upper left rocky ledge
    _drawRockShelf(
      canvas,
      Path()
        ..moveTo(0, h * 0.20)
        ..quadraticBezierTo(w * 0.22, h * 0.21, w * 0.25, h * 0.27)
        ..quadraticBezierTo(w * 0.20, h * 0.31, w * 0.13, h * 0.33)
        ..lineTo(0, h * 0.36)
        ..close(),
      const Color(0xFF155D6D),
      const Color(0xFF0A3443),
    );

    // Mid left coral branch (salmon pink)
    _drawBranchingCoral(
      canvas,
      Offset(w * 0.06, h * 0.57),
      h * 0.12,
      const Color(0xFFDA7A7E),
      const Color(0xFF9F4852),
      flipRight: true,
    );

    // Mid-left rock shelf
    _drawRockShelf(
      canvas,
      Path()
        ..moveTo(0, h * 0.53)
        ..quadraticBezierTo(w * 0.16, h * 0.54, w * 0.19, h * 0.59)
        ..quadraticBezierTo(w * 0.12, h * 0.64, 0, h * 0.66)
        ..close(),
      const Color(0xFF186575),
      const Color(0xFF093140),
    );

    // Lower-left dark sea kelp leaves
    _drawKelpCluster(canvas, Offset(w * 0.04, h * 0.83), h * 0.14);

    // Lower-left orange tube sponges
    _drawTubeSponges(
      canvas,
      Offset(w * 0.03, h * 0.85),
      const Color(0xFFD59348),
      const Color(0xFF8C5622),
    );

    // Bottom left rock boulder
    _drawRockShelf(
      canvas,
      Path()
        ..moveTo(0, h * 0.80)
        ..quadraticBezierTo(w * 0.15, h * 0.81, w * 0.18, h * 0.89)
        ..lineTo(w * 0.06, h * 0.92)
        ..lineTo(0, h * 0.92)
        ..close(),
      const Color(0xFF1A4B5C),
      const Color(0xFF0C2B3A),
    );
  }

  void _drawRightReefCluster(Canvas canvas, double w, double h) {
    // Top-right purple reef bud
    _drawTubeSponges(
      canvas,
      Offset(w * 0.88, h * 0.07),
      const Color(0xFF8378BF),
      const Color(0xFF4D4282),
      scale: 0.85,
    );

    // Upper-right rock ledge
    _drawRockShelf(
      canvas,
      Path()
        ..moveTo(w, h * 0.07)
        ..quadraticBezierTo(w * 0.74, h * 0.08, w * 0.72, h * 0.13)
        ..quadraticBezierTo(w * 0.78, h * 0.17, w, h * 0.19)
        ..close(),
      const Color(0xFF176677),
      const Color(0xFF0B3747),
    );

    // Mid-upper right blue tube sponges + pink coral
    _drawBranchingCoral(
      canvas,
      Offset(w * 0.78, h * 0.30),
      h * 0.09,
      const Color(0xFFD57B81),
      const Color(0xFF934752),
      flipRight: false,
    );
    _drawTubeSponges(
      canvas,
      Offset(w * 0.85, h * 0.29),
      const Color(0xFF5FA2CE),
      const Color(0xFF2D658F),
      scale: 0.9,
    );

    // Mid-right tiered rock ledge
    _drawRockShelf(
      canvas,
      Path()
        ..moveTo(w, h * 0.27)
        ..quadraticBezierTo(w * 0.69, h * 0.28, w * 0.67, h * 0.33)
        ..quadraticBezierTo(w * 0.74, h * 0.38, w * 0.88, h * 0.40)
        ..lineTo(w, h * 0.41)
        ..close(),
      const Color(0xFF196D7E),
      const Color(0xFF0B3A4B),
    );

    // Lower-right starfish on shelf
    _drawStarfish(canvas, Offset(w * 0.90, h * 0.44), 15.0);

    // Lower-right purple tube cluster + pink coral
    _drawBranchingCoral(
      canvas,
      Offset(w * 0.94, h * 0.66),
      h * 0.11,
      const Color(0xFFDD7A84),
      const Color(0xFF99424E),
      flipRight: false,
    );
    _drawTubeSponges(
      canvas,
      Offset(w * 0.83, h * 0.70),
      const Color(0xFF9C7EC2),
      const Color(0xFF5C4482),
      scale: 1.05,
    );

    // Bottom right orange sponges + rock
    _drawTubeSponges(
      canvas,
      Offset(w * 0.89, h * 0.86),
      const Color(0xFFD59348),
      const Color(0xFF8C5622),
      scale: 0.95,
    );
    _drawRockShelf(
      canvas,
      Path()
        ..moveTo(w, h * 0.78)
        ..quadraticBezierTo(w * 0.83, h * 0.80, w * 0.80, h * 0.88)
        ..lineTo(w * 0.94, h * 0.92)
        ..lineTo(w, h * 0.92)
        ..close(),
      const Color(0xFF184C5E),
      const Color(0xFF0A2B3A),
    );
  }

  void _drawRockShelf(
    Canvas canvas,
    Path path,
    Color topColor,
    Color bottomColor,
  ) {
    final bounds = path.getBounds();
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [topColor, bottomColor],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(bounds);
    canvas.drawPath(path, paint);

    // Subtle top sunlit edge
    final rimPaint = Paint()
      ..color = const Color(0xFF5EEAD4).withAlpha(42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawPath(path, rimPaint);
  }

  void _drawBranchingCoral(
    Canvas canvas,
    Offset base,
    double height,
    Color light,
    Color dark, {
    required bool flipRight,
  }) {
    final dir = flipRight ? 1.0 : -1.0;
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [light, dark],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromCenter(
        center: Offset(base.dx + dir * 16, base.dy - height * 0.5),
        width: 60,
        height: height,
      ))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    paint.strokeWidth = 7.5;
    final trunk = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(
        base.dx + dir * 10,
        base.dy - height * 0.45,
        base.dx + dir * 16,
        base.dy - height * 0.92,
      );
    canvas.drawPath(trunk, paint);

    paint.strokeWidth = 5.5;
    final branch1 = Path()
      ..moveTo(base.dx + dir * 8, base.dy - height * 0.35)
      ..quadraticBezierTo(
        base.dx + dir * 24,
        base.dy - height * 0.50,
        base.dx + dir * 32,
        base.dy - height * 0.72,
      );
    canvas.drawPath(branch1, paint);

    paint.strokeWidth = 4.5;
    final branch2 = Path()
      ..moveTo(base.dx + dir * 11, base.dy - height * 0.58)
      ..quadraticBezierTo(
        base.dx - dir * 4,
        base.dy - height * 0.76,
        base.dx - dir * 6,
        base.dy - height * 0.94,
      );
    canvas.drawPath(branch2, paint);
  }

  void _drawTubeSponges(
    Canvas canvas,
    Offset base,
    Color light,
    Color dark, {
    double scale = 1.0,
  }) {
    final specs = [
      (dx: 0.0, w: 13.0, h: 34.0, tilt: -0.15),
      (dx: 12.0, w: 14.0, h: 42.0, tilt: 0.04),
      (dx: 24.0, w: 12.0, h: 30.0, tilt: 0.22),
      (dx: 34.0, w: 11.0, h: 24.0, tilt: 0.30),
    ];

    for (final s in specs) {
      canvas.save();
      canvas.translate(base.dx + s.dx * scale, base.dy);
      canvas.rotate(s.tilt);
      final w = s.w * scale;
      final h = s.h * scale;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(-w / 2, -h, w, h),
        Radius.circular(w / 2),
      );
      final bodyPaint = Paint()
        ..shader = LinearGradient(
          colors: [light, dark],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).createShader(rect.outerRect);
      canvas.drawRRect(rect, bodyPaint);

      // Dark hollow opening at top of sponge tube
      final holePaint = Paint()..color = dark.withAlpha(220);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, -h + w * 0.25),
          width: w * 0.56,
          height: w * 0.32,
        ),
        holePaint,
      );
      canvas.restore();
    }
  }

  void _drawKelpCluster(Canvas canvas, Offset base, double height) {
    final kelpPaint = Paint()..color = const Color(0xFF145E52);
    for (var i = 0; i < 4; i++) {
      final path = Path();
      final bx = base.dx + i * 8.0;
      final bh = height * (0.65 + (i % 3) * 0.18);
      path.moveTo(bx, base.dy);
      path.quadraticBezierTo(bx - 10, base.dy - bh * 0.45, bx + 4, base.dy - bh);
      path.quadraticBezierTo(bx + 12, base.dy - bh * 0.45, bx + 6, base.dy);
      path.close();
      canvas.drawPath(path, kelpPaint);
    }
  }

  void _drawStarfish(Canvas canvas, Offset center, double radius) {
    final starPath = Path();
    const points = 5;
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * 0.44;
      final angle = -pi / 2 + i * pi / points;
      final pt = Offset(center.dx + cos(angle) * r, center.dy + sin(angle) * r);
      if (i == 0) {
        starPath.moveTo(pt.dx, pt.dy);
      } else {
        starPath.lineTo(pt.dx, pt.dy);
      }
    }
    starPath.close();

    final starPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFFFC168), Color(0xFFD87A35)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawPath(starPath, starPaint);
  }

  @override
  bool shouldRepaint(covariant _StaticUnderwaterReefPainter oldDelegate) =>
      false;
}

class _OceanBubble {
  final double x;
  final double startY;
  final double radius;
  final double speed;
  final double drift;
  final double phase;
  final double alpha;

  const _OceanBubble({
    required this.x,
    required this.startY,
    required this.radius,
    required this.speed,
    required this.drift,
    required this.phase,
    required this.alpha,
  });

  factory _OceanBubble.random(Random rng) {
    final isLarge = rng.nextDouble() < 0.25;
    return _OceanBubble(
      x: 0.08 + rng.nextDouble() * 0.84,
      startY: rng.nextDouble(),
      radius: isLarge ? (9.0 + rng.nextDouble() * 8.0) : (2.5 + rng.nextDouble() * 4.5),
      speed: isLarge ? 1.0 : (1.0 + rng.nextInt(2).toDouble()),
      drift: 0.010 + rng.nextDouble() * 0.018,
      phase: rng.nextDouble() * 2 * pi,
      alpha: isLarge ? 0.22 : (0.12 + rng.nextDouble() * 0.12),
    );
  }
}

class _AnimatedUnderwaterLifePainter extends CustomPainter {
  final double progress;
  final List<_OceanBubble> bubbles;

  _AnimatedUnderwaterLifePainter({
    required this.progress,
    required this.bubbles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final angle = progress * 2 * pi;

    // 1. Diagonal underwater sunbeams / god-rays
    _drawSunRays(canvas, w, h, angle * 2);

    // 2. Swimming striped tropical fish (upper & mid reef)
    _drawAngelfish(
      canvas,
      center: Offset(
        w * 0.14 + sin(angle * 2) * 14.0,
        h * 0.14 + cos(angle * 4) * 5.0,
      ),
      scale: 1.05,
      facingRight: true,
      tailPhase: angle * 12,
      bodyTopColor: const Color(0xFFFFB74D),
      bodyBottomColor: const Color(0xFFFFF3E0),
      stripeColor: const Color(0xFF7A4114),
    );

    _drawAngelfish(
      canvas,
      center: Offset(
        w * 0.17 + cos(angle * 2 + 0.9) * 10.0,
        h * 0.06 + sin(angle * 4 + 1.1) * 4.0,
      ),
      scale: 0.82,
      facingRight: true,
      tailPhase: angle * 14 + 1.0,
      bodyTopColor: const Color(0xFFFFCA68),
      bodyBottomColor: const Color(0xFFFFF8E1),
      stripeColor: const Color(0xFF6D3812),
    );

    _drawAngelfish(
      canvas,
      center: Offset(
        w * 0.80 + sin(angle * 2 + 2.2) * 12.0,
        h * 0.39 + sin(angle * 4 + 0.5) * 4.0,
      ),
      scale: 0.85,
      facingRight: false,
      tailPhase: angle * 13,
      bodyTopColor: const Color(0xFFFFF8E7),
      bodyBottomColor: const Color(0xFFD7E8EE),
      stripeColor: const Color(0xFF1F2D3D),
      finTint: const Color(0xFFFFD54F),
    );

    // Lower reef fish (near bottom corals & sand floor)
    _drawAngelfish(
      canvas,
      center: Offset(
        w * 0.14 + sin(angle * 2 + 1.5) * 14.0,
        h * 0.73 + cos(angle * 4 + 0.8) * 4.5,
      ),
      scale: 0.78,
      facingRight: true,
      tailPhase: angle * 12 + 0.7,
      bodyTopColor: const Color(0xFF4DD0E1),
      bodyBottomColor: const Color(0xFFE0F7FA),
      stripeColor: const Color(0xFF00695C),
      finTint: const Color(0xFFFFD54F),
    );

    _drawAngelfish(
      canvas,
      center: Offset(
        w * 0.84 + cos(angle * 2 + 2.8) * 13.0,
        h * 0.77 + sin(angle * 4 + 1.9) * 4.0,
      ),
      scale: 0.74,
      facingRight: false,
      tailPhase: angle * 13 + 2.0,
      bodyTopColor: const Color(0xFFFF7043),
      bodyBottomColor: const Color(0xFFFFE0B2),
      stripeColor: Colors.white,
      finTint: const Color(0xFFFFAB40),
    );

    // 3. Glossy 3D rising ocean bubbles (slow & subtle)
    for (final b in bubbles) {
      final yNorm = (b.startY - progress * b.speed) % 1.0;
      final wrappedY = yNorm < 0 ? yNorm + 1.0 : yNorm;
      final dx = b.x * w + sin(angle * 3 + b.phase) * (b.drift * w);
      final dy = wrappedY * h;
      _drawGlossyBubble(canvas, Offset(dx, dy), b.radius, b.alpha);
    }
  }

  void _drawSunRays(Canvas canvas, double w, double h, double angle) {
    final rays = [
      (topX: w * 0.34, topW: w * 0.10, botX: w * 0.14, botW: w * 0.24, phase: 0.0),
      (topX: w * 0.48, topW: w * 0.14, botX: w * 0.36, botW: w * 0.30, phase: 1.4),
      (topX: w * 0.62, topW: w * 0.11, botX: w * 0.62, botW: w * 0.26, phase: 2.7),
      (topX: w * 0.74, topW: w * 0.08, botX: w * 0.84, botW: w * 0.20, phase: 4.1),
    ];

    for (final r in rays) {
      final pulse = 0.75 + 0.25 * sin(angle * 2 + r.phase);
      final rayPath = Path()
        ..moveTo(r.topX - r.topW * 0.5, 0)
        ..lineTo(r.topX + r.topW * 0.5, 0)
        ..lineTo(r.botX + r.botW * 0.5, h * 0.82)
        ..lineTo(r.botX - r.botW * 0.5, h * 0.82)
        ..close();

      final rayPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF9BEFFF).withAlpha((46 * pulse).toInt()),
            const Color(0xFF64D8FF).withAlpha((18 * pulse).toInt()),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.82));
      canvas.drawPath(rayPath, rayPaint);
    }
  }

  void _drawAngelfish(
    Canvas canvas, {
    required Offset center,
    required double scale,
    required bool facingRight,
    required double tailPhase,
    required Color bodyTopColor,
    required Color bodyBottomColor,
    required Color stripeColor,
    Color? finTint,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (!facingRight) {
      canvas.scale(-scale, scale);
    } else {
      canvas.scale(scale, scale);
    }

    final tailSwing = sin(tailPhase) * 2.5;
    final finColor = finTint ?? bodyTopColor;

    // Tail fin
    final tailPath = Path()
      ..moveTo(-14, 0)
      ..lineTo(-24, -8 + tailSwing)
      ..quadraticBezierTo(-21, tailSwing * 0.5, -24, 8 + tailSwing)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = finColor.withAlpha(220));

    // Top & bottom dorsal fins
    final topFin = Path()
      ..moveTo(-6, -9)
      ..quadraticBezierTo(-13, -19, -15, -6)
      ..close();
    canvas.drawPath(topFin, Paint()..color = finColor);

    final bottomFin = Path()
      ..moveTo(-5, 9)
      ..quadraticBezierTo(-11, 18, -14, 6)
      ..close();
    canvas.drawPath(bottomFin, Paint()..color = finColor);

    // Body oval-diamond silhouette
    final bodyPath = Path()
      ..moveTo(16, 0)
      ..quadraticBezierTo(4, -14, -15, -3)
      ..lineTo(-15, 3)
      ..quadraticBezierTo(4, 14, 16, 0)
      ..close();

    canvas.save();
    canvas.clipPath(bodyPath);

    final bodyPaint = Paint()
      ..shader = LinearGradient(
        colors: [bodyTopColor, bodyBottomColor],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(const Rect.fromLTWH(-16, -14, 34, 28));
    canvas.drawPath(bodyPath, bodyPaint);

    // Stripes
    final stripePaint = Paint()
      ..color = stripeColor.withAlpha(220)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;
    canvas.drawLine(const Offset(5, -13), const Offset(3, 13), stripePaint);
    canvas.drawLine(const Offset(-4, -13), const Offset(-6, 13), stripePaint);
    canvas.restore();

    // Eye
    canvas.drawCircle(const Offset(10, -2), 2.4, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(10.6, -2), 1.3, Paint()..color = Colors.black);

    canvas.restore();
  }

  void _drawGlossyBubble(
    Canvas canvas,
    Offset center,
    double radius,
    double alpha,
  ) {
    final fillPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: alpha * 0.05),
          const Color(0xFF9CEEFF).withValues(alpha: alpha * 0.16),
          Colors.white.withValues(alpha: alpha * 0.48),
        ],
        stops: const [0.0, 0.72, 1.0],
        center: const Alignment(-0.25, -0.25),
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, fillPaint);

    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: alpha * 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius > 7 ? 1.1 : 0.75;
    canvas.drawCircle(center, radius, rimPaint);

    // Specular highlight dot
    final glintRadius = max(1.0, radius * 0.24);
    canvas.drawCircle(
      Offset(center.dx - radius * 0.34, center.dy - radius * 0.34),
      glintRadius,
      Paint()..color = Colors.white.withValues(alpha: min(1.0, alpha * 0.95)),
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedUnderwaterLifePainter oldDelegate) =>
      true;
}
