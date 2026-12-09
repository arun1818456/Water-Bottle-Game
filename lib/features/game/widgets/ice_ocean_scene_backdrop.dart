import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Pure-Flutter animated Ice Ocean crystal cavern scene (Ice Blue + White + Cyan).
///
/// Static cavern cliffs, translucent faceted ice crystals, and luminous caustic
/// ice floor are cached inside a [RepaintBoundary] while arctic god-rays,
/// rising 3D bubbles, and subtle crystal sparkles animate smoothly.
class IceOceanSceneBackdrop extends StatefulWidget {
  const IceOceanSceneBackdrop({super.key});

  /// Paints a crisp static snapshot of the Ice Ocean scene onto [canvas]
  /// (used to generate the Shop preview image).
  static void paintPreviewSnapshot(Canvas canvas, Size size) {
    const _StaticIceOceanPainter().paint(canvas, size);
    final rng = Random(77);
    final bubbles = List.generate(14, (_) => _IceBubble.random(rng));
    final sparkles = List.generate(18, (_) => _IceSparkle.random(rng));
    _AnimatedIceOceanPainter(
      progress: 0.24,
      bubbles: bubbles,
      sparkles: sparkles,
    ).paint(canvas, size);
  }

  @override
  State<IceOceanSceneBackdrop> createState() => _IceOceanSceneBackdropState();
}

class _IceOceanSceneBackdropState extends State<IceOceanSceneBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final List<_IceBubble> _bubbles;
  late final List<_IceSparkle> _sparkles;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final rng = Random(77);
    _bubbles = List.generate(16, (_) => _IceBubble.random(rng));
    _sparkles = List.generate(22, (_) => _IceSparkle.random(rng));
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
          // 1. Static painted glacial cavern, translucent crystals, & caustic ice floor
          const RepaintBoundary(
            child: CustomPaint(
              painter: _StaticIceOceanPainter(),
            ),
          ),

          // 2. Animated arctic sunbeams, slow 3D bubbles, and crisp ice sparkles
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AnimatedIceOceanPainter(
                    progress: _controller.value,
                    bubbles: _bubbles,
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

class _StaticIceOceanPainter extends CustomPainter {
  const _StaticIceOceanPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Deep glacial blue water with calm mid-tone center so bottles pop cleanly
    final waterPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF176DB5), // Calm arctic surface blue (keeps top HUD legible)
          Color(0xFF1D7EC4), // Sunlit upper cavern blue
          Color(0xFF0E4B88), // Mid glacial ocean
          Color(0xFF082B5C), // Deep abyss blue
        ],
        stops: [0.0, 0.24, 0.62, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), waterPaint);

    // Subtle soft cyan skylight glow below the top bar (not behind Undo icon)
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.14),
      w * 0.48,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF8CF5FF).withAlpha(115),
            const Color(0xFF3EC5F0).withAlpha(42),
            Colors.transparent,
          ],
          stops: const [0.0, 0.50, 1.0],
        ).createShader(
          Rect.fromCircle(center: Offset(w * 0.50, h * 0.14), radius: w * 0.48),
        ),
    );

    // 2. Soft organic distant cavern cliffs along outer background
    _drawCavernDepthCliffs(canvas, w, h);

    // 3. Luminous caustic glacial seabed
    _drawCausticIceFloor(canvas, w, h);

    // 4. Side ice shelves + translucent crystal clusters (framed in outer margins)
    _drawLeftCrystalReef(canvas, w, h);
    _drawRightCrystalReef(canvas, w, h);

    // 5. Soft organic corner rock silhouettes & subtle top HUD readability scrim
    _drawFramingCavernRocks(canvas, w, h);
  }

  void _drawCavernDepthCliffs(Canvas canvas, double w, double h) {
    // Distant left underwater ridge
    final leftCliff = Path()
      ..moveTo(0, h * 0.14)
      ..quadraticBezierTo(w * 0.24, h * 0.22, w * 0.28, h * 0.42)
      ..quadraticBezierTo(w * 0.31, h * 0.62, w * 0.36, h * 0.80)
      ..lineTo(0, h * 0.82)
      ..close();
    canvas.drawPath(
      leftCliff,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF13508E).withAlpha(120),
            const Color(0xFF092A58).withAlpha(175),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, h * 0.14, w * 0.36, h * 0.68)),
    );

    // Distant right underwater ridge
    final rightCliff = Path()
      ..moveTo(w, h * 0.12)
      ..quadraticBezierTo(w * 0.75, h * 0.20, w * 0.72, h * 0.40)
      ..quadraticBezierTo(w * 0.68, h * 0.60, w * 0.64, h * 0.80)
      ..lineTo(w, h * 0.82)
      ..close();
    canvas.drawPath(
      rightCliff,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF145494).withAlpha(120),
            const Color(0xFF082752).withAlpha(175),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ).createShader(Rect.fromLTWH(w * 0.64, h * 0.12, w * 0.36, h * 0.70)),
    );

    // Subtle vertical ice-wall shadow crevices (no horizontal lines)
    final crevicePaint = Paint()
      ..color = const Color(0xFF07234C).withAlpha(65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.18, h * 0.28)
        ..quadraticBezierTo(w * 0.23, h * 0.48, w * 0.20, h * 0.70),
      crevicePaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.82, h * 0.26)
        ..quadraticBezierTo(w * 0.77, h * 0.46, w * 0.80, h * 0.70),
      crevicePaint,
    );
  }

  void _drawCausticIceFloor(Canvas canvas, double w, double h) {
    final floorTop = h * 0.79;
    final floorPath = Path()
      ..moveTo(0, floorTop + 8)
      ..quadraticBezierTo(w * 0.25, floorTop - 10, w * 0.50, floorTop + 4)
      ..quadraticBezierTo(w * 0.76, floorTop + 16, w, floorTop - 4)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.save();
    canvas.clipPath(floorPath);

    // Smooth glacial seabed base
    canvas.drawPath(
      floorPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF2889C9),
            Color(0xFF145A98),
            Color(0xFF0B3568),
            Color(0xFF061B3B),
          ],
          stops: [0.0, 0.30, 0.72, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, floorTop - 12, w, h - floorTop + 12)),
    );

    // Center caustic light pool where bottles sit
    final floorH = h - floorTop;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, floorTop + floorH * 0.26),
        width: w * 0.74,
        height: floorH * 0.52,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF9DF6FF).withAlpha(72),
            const Color(0xFF3FC8F5).withAlpha(24),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCenter(
            center: Offset(w * 0.50, floorTop + floorH * 0.26),
            width: w * 0.74,
            height: floorH * 0.52,
          ),
        ),
    );

    // Organic shimmering underwater caustic light ribbons (no oval dots!)
    final glowStroke = Paint()
      ..color = const Color(0xFF66E6FF).withAlpha(32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;
    final crispStroke = Paint()
      ..color = const Color(0xFFD6FFFF).withAlpha(78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final causticPaths = <Path>[
      Path()
        ..moveTo(w * 0.08, floorTop + floorH * 0.28)
        ..cubicTo(
          w * 0.24,
          floorTop + floorH * 0.08,
          w * 0.38,
          floorTop + floorH * 0.42,
          w * 0.56,
          floorTop + floorH * 0.22,
        )
        ..cubicTo(
          w * 0.72,
          floorTop + floorH * 0.08,
          w * 0.84,
          floorTop + floorH * 0.36,
          w * 0.94,
          floorTop + floorH * 0.22,
        ),
      Path()
        ..moveTo(w * 0.14, floorTop + floorH * 0.54)
        ..cubicTo(
          w * 0.30,
          floorTop + floorH * 0.38,
          w * 0.48,
          floorTop + floorH * 0.66,
          w * 0.66,
          floorTop + floorH * 0.46,
        )
        ..quadraticBezierTo(
          w * 0.80,
          floorTop + floorH * 0.36,
          w * 0.90,
          floorTop + floorH * 0.55,
        ),
      // Cross-linking caustic web veins
      Path()
        ..moveTo(w * 0.28, floorTop + floorH * 0.16)
        ..quadraticBezierTo(
          w * 0.34,
          floorTop + floorH * 0.38,
          w * 0.26,
          floorTop + floorH * 0.66,
        ),
      Path()
        ..moveTo(w * 0.52, floorTop + floorH * 0.18)
        ..quadraticBezierTo(
          w * 0.47,
          floorTop + floorH * 0.42,
          w * 0.56,
          floorTop + floorH * 0.70,
        ),
      Path()
        ..moveTo(w * 0.72, floorTop + floorH * 0.16)
        ..quadraticBezierTo(
          w * 0.67,
          floorTop + floorH * 0.40,
          w * 0.76,
          floorTop + floorH * 0.68,
        ),
    ];

    for (final p in causticPaths) {
      canvas.drawPath(p, glowStroke);
      canvas.drawPath(p, crispStroke);
    }

    // Soft top rim light along the floor crest
    canvas.drawPath(
      Path()
        ..moveTo(0, floorTop + 8)
        ..quadraticBezierTo(w * 0.25, floorTop - 10, w * 0.50, floorTop + 4)
        ..quadraticBezierTo(w * 0.76, floorTop + 16, w, floorTop - 4),
      Paint()
        ..color = const Color(0xFF9BF6FF).withAlpha(75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    canvas.restore();
  }

  void _drawLeftCrystalReef(Canvas canvas, double w, double h) {
    // 1. Mid-upper left ice shelf + compact outer crystal spires (stay in x <= 0.22)
    _drawCrystalGlow(canvas, Offset(w * 0.06, h * 0.40), w * 0.20, const Color(0xFF5CE1FF));
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.01, h * 0.44),
      tip: Offset(w * 0.16, h * 0.20),
      halfWidth: w * 0.030,
      brightFace: const Color(0xFFE8FFFF),
      midFace: const Color(0xFF6DD5FA),
      darkFace: const Color(0xFF206BB8),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.05, h * 0.46),
      tip: Offset(w * 0.21, h * 0.26),
      halfWidth: w * 0.026,
      brightFace: const Color(0xFFD6FAFF),
      midFace: const Color(0xFF58C4F2),
      darkFace: const Color(0xFF1A5BA3),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * -0.01, h * 0.48),
      tip: Offset(w * 0.09, h * 0.29),
      halfWidth: w * 0.025,
      brightFace: const Color(0xFFC2F5FF),
      midFace: const Color(0xFF47B3EA),
      darkFace: const Color(0xFF164D91),
    );

    // Organic ice rock shelf supporting upper-left crystals
    _drawIceShelf(
      canvas,
      Path()
        ..moveTo(0, h * 0.40)
        ..quadraticBezierTo(w * 0.14, h * 0.42, w * 0.17, h * 0.48)
        ..quadraticBezierTo(w * 0.10, h * 0.53, 0, h * 0.55)
        ..close(),
    );

    // 2. Lower-left glowing crystal cluster on the seabed corner
    _drawCrystalGlow(canvas, Offset(w * 0.08, h * 0.80), w * 0.24, const Color(0xFF84F5FF));
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.02, h * 0.84),
      tip: Offset(w * 0.05, h * 0.56),
      halfWidth: w * 0.032,
      brightFace: const Color(0xFFFFFFFF),
      midFace: const Color(0xFF7DE8FF),
      darkFace: const Color(0xFF2377C4),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.06, h * 0.85),
      tip: Offset(w * 0.14, h * 0.62),
      halfWidth: w * 0.028,
      brightFace: const Color(0xFFE6FFFF),
      midFace: const Color(0xFF64D5FA),
      darkFace: const Color(0xFF1E65B0),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.10, h * 0.86),
      tip: Offset(w * 0.19, h * 0.70),
      halfWidth: w * 0.022,
      brightFace: const Color(0xFFF2FFFF),
      midFace: const Color(0xFF8CEEFF),
      darkFace: const Color(0xFF2882CE),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.04, h * 0.87),
      tip: Offset(w * 0.11, h * 0.75),
      halfWidth: w * 0.020,
      brightFace: const Color(0xFFFFFFFF),
      midFace: const Color(0xFFA6F7FF),
      darkFace: const Color(0xFF399BE0),
    );
  }

  void _drawRightCrystalReef(Canvas canvas, double w, double h) {
    // 1. Upper-right ice shelf + compact outer crystal spires (stay in x >= 0.78)
    _drawCrystalGlow(canvas, Offset(w * 0.94, h * 0.34), w * 0.20, const Color(0xFF5CE1FF));
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.99, h * 0.38),
      tip: Offset(w * 0.84, h * 0.17),
      halfWidth: w * 0.030,
      brightFace: const Color(0xFFE8FFFF),
      midFace: const Color(0xFF6DD5FA),
      darkFace: const Color(0xFF206BB8),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.95, h * 0.40),
      tip: Offset(w * 0.79, h * 0.24),
      halfWidth: w * 0.025,
      brightFace: const Color(0xFFD6FAFF),
      midFace: const Color(0xFF58C4F2),
      darkFace: const Color(0xFF1A5BA3),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * 1.01, h * 0.43),
      tip: Offset(w * 0.91, h * 0.27),
      halfWidth: w * 0.024,
      brightFace: const Color(0xFFC2F5FF),
      midFace: const Color(0xFF47B3EA),
      darkFace: const Color(0xFF164D91),
    );

    _drawIceShelf(
      canvas,
      Path()
        ..moveTo(w, h * 0.34)
        ..quadraticBezierTo(w * 0.86, h * 0.36, w * 0.83, h * 0.42)
        ..quadraticBezierTo(w * 0.90, h * 0.47, w, h * 0.49)
        ..close(),
    );

    // 2. Lower-right glowing crystal cluster on the seabed corner
    _drawCrystalGlow(canvas, Offset(w * 0.92, h * 0.80), w * 0.24, const Color(0xFF84F5FF));
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.98, h * 0.84),
      tip: Offset(w * 0.95, h * 0.56),
      halfWidth: w * 0.032,
      brightFace: const Color(0xFFFFFFFF),
      midFace: const Color(0xFF7DE8FF),
      darkFace: const Color(0xFF2377C4),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.94, h * 0.85),
      tip: Offset(w * 0.86, h * 0.63),
      halfWidth: w * 0.028,
      brightFace: const Color(0xFFE6FFFF),
      midFace: const Color(0xFF64D5FA),
      darkFace: const Color(0xFF1E65B0),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.90, h * 0.86),
      tip: Offset(w * 0.81, h * 0.70),
      halfWidth: w * 0.022,
      brightFace: const Color(0xFFF2FFFF),
      midFace: const Color(0xFF8CEEFF),
      darkFace: const Color(0xFF2882CE),
    );
    _drawCrystalShard(
      canvas,
      base: Offset(w * 0.96, h * 0.87),
      tip: Offset(w * 0.89, h * 0.75),
      halfWidth: w * 0.020,
      brightFace: const Color(0xFFFFFFFF),
      midFace: const Color(0xFFA6F7FF),
      darkFace: const Color(0xFF399BE0),
    );
  }

  void _drawIceShelf(Canvas canvas, Path path) {
    final bounds = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF175E8F), Color(0xFF0A2E57)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(bounds),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF82F2FF).withAlpha(55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  /// Draws a translucent 3D glacial crystal prism with internal refraction shimmer.
  void _drawCrystalShard(
    Canvas canvas, {
    required Offset base,
    required Offset tip,
    required double halfWidth,
    required Color brightFace,
    required Color midFace,
    required Color darkFace,
  }) {
    final vec = tip - base;
    final len = vec.distance;
    if (len < 1) return;
    final dir = vec / len;
    final perp = Offset(-dir.dy, dir.dx);

    final shoulderBase = base + dir * (len * 0.80);
    final leftBase = base - perp * halfWidth;
    final rightBase = base + perp * halfWidth;
    final leftShoulder = shoulderBase - perp * (halfWidth * 0.84);
    final rightShoulder = shoulderBase + perp * (halfWidth * 0.84);
    final midBase = base + perp * (halfWidth * 0.08);
    final centerRidge = base + dir * (len * 0.86) + perp * (halfWidth * 0.08);

    final outerCrystal = Path()
      ..moveTo(leftBase.dx, leftBase.dy)
      ..lineTo(leftShoulder.dx, leftShoulder.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(rightShoulder.dx, rightShoulder.dy)
      ..lineTo(rightBase.dx, rightBase.dy)
      ..close();

    // Soft translucent glacial sheen
    canvas.save();
    canvas.clipPath(outerCrystal);

    // Left sunlit facet (translucent ice-white -> cyan)
    final leftFacet = Path()
      ..moveTo(leftBase.dx, leftBase.dy)
      ..lineTo(leftShoulder.dx, leftShoulder.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(centerRidge.dx, centerRidge.dy)
      ..lineTo(midBase.dx, midBase.dy)
      ..close();
    canvas.drawPath(
      leftFacet,
      Paint()
        ..shader = LinearGradient(
          colors: [brightFace.withAlpha(235), midFace.withAlpha(195)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromPoints(tip, leftBase)),
    );

    // Right deeper sapphire-ice facet
    final rightFacet = Path()
      ..moveTo(midBase.dx, midBase.dy)
      ..lineTo(centerRidge.dx, centerRidge.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(rightShoulder.dx, rightShoulder.dy)
      ..lineTo(rightBase.dx, rightBase.dy)
      ..close();
    canvas.drawPath(
      rightFacet,
      Paint()
        ..shader = LinearGradient(
          colors: [midFace.withAlpha(220), darkFace.withAlpha(205)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromPoints(tip, rightBase)),
    );

    // Internal diagonal crystalline light refraction band
    final bandStart = base + dir * (len * 0.34) - perp * halfWidth * 1.1;
    final bandEnd = base + dir * (len * 0.56) + perp * halfWidth * 1.1;
    canvas.drawLine(
      bandStart,
      bandEnd,
      Paint()
        ..color = Colors.white.withAlpha(42)
        ..strokeWidth = len * 0.10,
    );

    // Subtle inner facet ridge line (clipped inside crystal so tip stays clean)
    canvas.drawLine(
      midBase,
      centerRidge,
      Paint()
        ..color = Colors.white.withAlpha(110)
        ..strokeWidth = 1.0,
    );
    canvas.drawLine(
      centerRidge,
      tip,
      Paint()
        ..color = Colors.white.withAlpha(155)
        ..strokeWidth = 1.1,
    );

    canvas.restore();

    // Soft icy rim around the crystal silhouette
    canvas.drawPath(
      outerCrystal,
      Paint()
        ..color = Colors.white.withAlpha(135)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawCrystalGlow(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
  ) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withAlpha(88),
            color.withAlpha(24),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  void _drawFramingCavernRocks(Canvas canvas, double w, double h) {
    // Subtle dark gradient at the top edge so HUD icons & Undo stay crisp
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.16),
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF041226).withAlpha(115),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.16)),
    );

    final rockPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF071D3E), Color(0xFF041024)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    // Smooth curved bottom-left & bottom-right foreground rock ledges
    final botLeft = Path()
      ..moveTo(0, h * 0.83)
      ..quadraticBezierTo(w * 0.12, h * 0.85, w * 0.18, h * 0.92)
      ..quadraticBezierTo(w * 0.24, h * 0.97, w * 0.34, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(botLeft, rockPaint);

    final botRight = Path()
      ..moveTo(w, h * 0.82)
      ..quadraticBezierTo(w * 0.88, h * 0.84, w * 0.82, h * 0.91)
      ..quadraticBezierTo(w * 0.76, h * 0.97, w * 0.66, h)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(botRight, rockPaint);
  }

  @override
  bool shouldRepaint(covariant _StaticIceOceanPainter oldDelegate) => false;
}

class _IceBubble {
  final double x;
  final double startY;
  final double radius;
  final double speed;
  final double drift;
  final double phase;
  final double alpha;

  const _IceBubble({
    required this.x,
    required this.startY,
    required this.radius,
    required this.speed,
    required this.drift,
    required this.phase,
    required this.alpha,
  });

  factory _IceBubble.random(Random rng) {
    final isLarge = rng.nextDouble() < 0.22;
    return _IceBubble(
      x: 0.16 + rng.nextDouble() * 0.68,
      startY: rng.nextDouble(),
      radius: isLarge ? (7.0 + rng.nextDouble() * 4.5) : (2.2 + rng.nextDouble() * 3.5),
      speed: isLarge ? 1.0 : (1.0 + rng.nextInt(2).toDouble()),
      drift: 0.008 + rng.nextDouble() * 0.014,
      phase: rng.nextDouble() * 2 * pi,
      alpha: isLarge ? 0.18 : (0.10 + rng.nextDouble() * 0.10),
    );
  }
}

class _IceSparkle {
  final double x;
  final double y;
  final double size;
  final double phase;

  const _IceSparkle({
    required this.x,
    required this.y,
    required this.size,
    required this.phase,
  });

  factory _IceSparkle.random(Random rng) {
    final leftSide = rng.nextBool();
    return _IceSparkle(
      x: leftSide
          ? (0.03 + rng.nextDouble() * 0.18)
          : (0.79 + rng.nextDouble() * 0.18),
      y: 0.24 + rng.nextDouble() * 0.64,
      size: 2.0 + rng.nextDouble() * 2.4,
      phase: rng.nextDouble() * 2 * pi,
    );
  }
}

class _AnimatedIceOceanPainter extends CustomPainter {
  final double progress;
  final List<_IceBubble> bubbles;
  final List<_IceSparkle> sparkles;

  _AnimatedIceOceanPainter({
    required this.progress,
    required this.bubbles,
    required this.sparkles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final angle = progress * 2 * pi;

    // 1. Soft diagonal arctic sunbeams fanning from upper cavern opening
    _drawArcticSunRays(canvas, w, h, angle * 2);

    // 2. Crisp 4-point ice crystal sparkles near the outer crystal clusters
    for (final s in sparkles) {
      final twinkle = 0.25 + 0.75 * (0.5 + 0.5 * sin(angle * 4 + s.phase));
      final c = Offset(s.x * w, s.y * h);
      final r = s.size * (0.8 + 0.3 * twinkle);

      // Soft cyan micro-glow
      canvas.drawCircle(
        c,
        r * 1.4,
        Paint()..color = const Color(0xFF7CF4FF).withValues(alpha: 0.22 * twinkle),
      );
      // 4-point star glint
      final star = Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r * 0.26, c.dy - r * 0.26)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx + r * 0.26, c.dy + r * 0.26)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r * 0.26, c.dy + r * 0.26)
        ..lineTo(c.dx - r, c.dy)
        ..lineTo(c.dx - r * 0.26, c.dy - r * 0.26)
        ..close();
      canvas.drawPath(
        star,
        Paint()..color = Colors.white.withValues(alpha: 0.78 * twinkle),
      );
    }

    // 3. Slow glossy rising bubbles
    for (final b in bubbles) {
      final yNorm = (b.startY - progress * b.speed) % 1.0;
      final wrappedY = yNorm < 0 ? yNorm + 1.0 : yNorm;
      final dx = b.x * w + sin(angle * 3 + b.phase) * (b.drift * w);
      final dy = wrappedY * h;
      _drawGlossyBubble(canvas, Offset(dx, dy), b.radius, b.alpha);
    }
  }

  void _drawArcticSunRays(Canvas canvas, double w, double h, double angle) {
    final rays = [
      (topX: w * 0.38, topW: w * 0.09, botX: w * 0.16, botW: w * 0.20, phase: 0.0),
      (topX: w * 0.48, topW: w * 0.12, botX: w * 0.36, botW: w * 0.26, phase: 1.3),
      (topX: w * 0.56, topW: w * 0.11, botX: w * 0.62, botW: w * 0.24, phase: 2.6),
      (topX: w * 0.64, topW: w * 0.08, botX: w * 0.84, botW: w * 0.18, phase: 3.9),
    ];

    for (final r in rays) {
      final pulse = 0.75 + 0.25 * sin(angle * 2 + r.phase);
      final rayPath = Path()
        ..moveTo(r.topX - r.topW * 0.5, 0)
        ..lineTo(r.topX + r.topW * 0.5, 0)
        ..lineTo(r.botX + r.botW * 0.5, h * 0.84)
        ..lineTo(r.botX - r.botW * 0.5, h * 0.84)
        ..close();

      final rayPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF9DF6FF).withAlpha((34 * pulse).toInt()),
            const Color(0xFF5AD8FF).withAlpha((18 * pulse).toInt()),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.84));
      canvas.drawPath(rayPath, rayPaint);
    }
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
          const Color(0xFF9CEEFF).withValues(alpha: alpha * 0.18),
          Colors.white.withValues(alpha: alpha * 0.45),
        ],
        stops: const [0.0, 0.72, 1.0],
        center: const Alignment(-0.25, -0.25),
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, fillPaint);

    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: alpha * 0.50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius > 7 ? 1.0 : 0.7;
    canvas.drawCircle(center, radius, rimPaint);

    final glintRadius = max(1.0, radius * 0.24);
    canvas.drawCircle(
      Offset(center.dx - radius * 0.34, center.dy - radius * 0.34),
      glintRadius,
      Paint()..color = Colors.white.withValues(alpha: min(1.0, alpha * 0.9)),
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedIceOceanPainter oldDelegate) => true;
}
