import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Pure-Flutter animated Rose Pavilion scene with a sunset-to-twilight sky,
/// layered rose-mauve hills, a lantern-lit garden pavilion, ornamental rose
/// foliage, drifting twilight petals, and a polished stone & rosewood stage.
class CandyLandSceneBackdrop extends StatefulWidget {
  const CandyLandSceneBackdrop({super.key});

  /// Paints a crisp static snapshot of the Rose Pavilion scene onto [canvas].
  static void paintPreviewSnapshot(Canvas canvas, Size size) {
    const _StaticRosePavilionPainter().paint(canvas, size);
    final rng = Random(99);
    final petals = List.generate(16, (_) => _TwilightPetal.random(rng));
    _AnimatedRosePavilionPainter(
      progress: 0.25,
      petals: petals,
    ).paint(canvas, size);
  }

  @override
  State<CandyLandSceneBackdrop> createState() => _CandyLandSceneBackdropState();
}

class _CandyLandSceneBackdropState extends State<CandyLandSceneBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final List<_TwilightPetal> _petals;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final rng = Random(99);
    _petals = List.generate(20, (_) => _TwilightPetal.random(rng));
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
              painter: _StaticRosePavilionPainter(),
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AnimatedRosePavilionPainter(
                    progress: _controller.value,
                    petals: _petals,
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

class _StaticRosePavilionPainter extends CustomPainter {
  const _StaticRosePavilionPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Sunset-to-twilight rose sky gradient
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.85),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF28123D),
            Color(0xFF6B2457),
            Color(0xFFC85B79),
            Color(0xFFF3A78E),
          ],
          stops: [0.0, 0.34, 0.72, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.85)),
    );

    // Warm sunset sun disc low on the horizon
    final sunCenter = Offset(w * 0.68, h * 0.45);
    canvas.drawCircle(
      sunCenter,
      w * 0.36,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE0A3).withAlpha(110),
            const Color(0xFFFF9671).withAlpha(45),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: w * 0.36)),
    );
    canvas.drawCircle(
      sunCenter,
      min(w, h) * 0.08,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFF5D6), Color(0xFFFFB580)],
        ).createShader(
          Rect.fromCircle(center: sunCenter, radius: min(w, h) * 0.08),
        ),
    );

    // Top HUD readability scrim so white top bar icons remain crisp
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.24),
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF1A092B).withAlpha(140),
            const Color(0xFF1A092B).withAlpha(45),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.24)),
    );

    // 2. Distant misty mountain & rose-ridge silhouette
    final farRidge = Path()
      ..moveTo(0, h * 0.56)
      ..quadraticBezierTo(w * 0.24, h * 0.45, w * 0.50, h * 0.54)
      ..quadraticBezierTo(w * 0.78, h * 0.43, w, h * 0.53)
      ..lineTo(w, h * 0.84)
      ..lineTo(0, h * 0.84)
      ..close();
    canvas.drawPath(
      farRidge,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7B3B6B), Color(0xFF4F224F)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, h * 0.43, w, h * 0.41)),
    );

    // 3. Foreground twilight hills & garden terrace
    final leftHill = Path()
      ..moveTo(0, h * 0.55)
      ..quadraticBezierTo(w * 0.28, h * 0.51, w * 0.52, h * 0.70)
      ..lineTo(w * 0.46, h * 0.84)
      ..lineTo(0, h * 0.84)
      ..close();
    canvas.drawPath(
      leftHill,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF51244E), Color(0xFF2B1130)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, h * 0.51, w * 0.52, h * 0.33)),
    );

    final rightHill = Path()
      ..moveTo(w * 0.48, h * 0.70)
      ..quadraticBezierTo(w * 0.76, h * 0.53, w, h * 0.57)
      ..lineTo(w, h * 0.84)
      ..lineTo(w * 0.44, h * 0.84)
      ..close();
    canvas.drawPath(
      rightHill,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF461D46), Color(0xFF240D2A)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(w * 0.44, h * 0.53, w * 0.56, h * 0.31)),
    );

    // 4. Classical Sunset Garden Pavilion on the left terrace
    _drawGardenPavilion(canvas, w, h);

    // 5. Ornamental cypress silhouettes & rose bushes on right terrace
    _drawCypress(canvas, w * 0.84, h * 0.62, 54);
    _drawCypress(canvas, w * 0.92, h * 0.65, 42);
    _drawRoseBush(canvas, w * 0.76, h * 0.72, 1.0);
    _drawRoseBush(canvas, w * 0.28, h * 0.73, 0.88);

    // 6. Subtle stone balustrade / rosewood stage table at bottom
    _drawPavilionTable(canvas, w, h);
  }

  void _drawGardenPavilion(Canvas canvas, double w, double h) {
    final cx = w * 0.16;
    final baseY = h * 0.59;
    final pavW = 68.0;
    final colH = 40.0;

    // Warm golden lantern glow inside pavilion
    canvas.drawCircle(
      Offset(cx, baseY - colH * 0.58),
      28,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD57A).withAlpha(145),
            const Color(0xFFFF8E6E).withAlpha(45),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(cx, baseY - colH * 0.58), radius: 28),
        ),
    );

    // Stone plinth / steps
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - pavW * 0.56, baseY - 6, pavW * 1.12, 7),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF402544),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - pavW * 0.62, baseY, pavW * 1.24, 7),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF2D1631),
    );

    // Slender pillars
    final pillarPaint = Paint()
      ..color = const Color(0xFF7B4A73)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (final dx in [-pavW * 0.42, -pavW * 0.16, pavW * 0.16, pavW * 0.42]) {
      canvas.drawLine(
        Offset(cx + dx, baseY - 6),
        Offset(cx + dx, baseY - colH),
        pillarPaint,
      );
    }

    // Hanging amber lantern
    canvas.drawLine(
      Offset(cx, baseY - colH),
      Offset(cx, baseY - colH + 11),
      Paint()
        ..color = const Color(0xFF311433)
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      Offset(cx, baseY - colH + 14),
      3.8,
      Paint()..color = const Color(0xFFFFDF8E),
    );

    // Architrave beam
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - pavW * 0.48, baseY - colH - 4, pavW * 0.96, 5),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF3B1A3E),
    );

    // Domed pavilion roof with gilded finial
    final roof = Path()
      ..moveTo(cx - pavW * 0.56, baseY - colH - 4)
      ..quadraticBezierTo(cx - pavW * 0.30, baseY - colH - 22, cx, baseY - colH - 28)
      ..quadraticBezierTo(cx + pavW * 0.30, baseY - colH - 22, cx + pavW * 0.56, baseY - colH - 4)
      ..close();
    canvas.drawPath(
      roof,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF6B315E), Color(0xFF301334)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(
          Rect.fromLTWH(cx - pavW * 0.56, baseY - colH - 28, pavW * 1.12, 24),
        ),
    );
    canvas.drawLine(
      Offset(cx, baseY - colH - 28),
      Offset(cx, baseY - colH - 36),
      Paint()
        ..color = const Color(0xFFFFD580)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(cx, baseY - colH - 36),
      2.4,
      Paint()..color = const Color(0xFFFFE59E),
    );
  }

  void _drawCypress(Canvas canvas, double cx, double baseY, double height) {
    final treePath = Path()
      ..moveTo(cx, baseY - height)
      ..quadraticBezierTo(cx + 12, baseY - height * 0.45, cx + 9, baseY)
      ..lineTo(cx - 9, baseY)
      ..quadraticBezierTo(cx - 12, baseY - height * 0.45, cx, baseY - height)
      ..close();
    canvas.drawPath(
      treePath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF39193F), Color(0xFF1F0C24)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(cx - 12, baseY - height, 24, height)),
    );
  }

  void _drawRoseBush(Canvas canvas, double cx, double baseY, double scale) {
    final foliage = Paint()..color = const Color(0xFF2B1030);
    canvas.drawCircle(Offset(cx - 12 * scale, baseY), 13 * scale, foliage);
    canvas.drawCircle(Offset(cx + 12 * scale, baseY), 12 * scale, foliage);
    canvas.drawCircle(Offset(cx, baseY - 7 * scale), 15 * scale, foliage);

    final blossoms = [
      (Offset(cx - 9 * scale, baseY - 4 * scale), 3.4 * scale, const Color(0xFFE05283)),
      (Offset(cx + 2 * scale, baseY - 11 * scale), 3.8 * scale, const Color(0xFFFF7A9E)),
      (Offset(cx + 10 * scale, baseY - 3 * scale), 3.2 * scale, const Color(0xFFD93F73)),
    ];
    for (final (pos, r, col) in blossoms) {
      canvas.drawCircle(pos, r, Paint()..color = col);
      canvas.drawCircle(
        pos - Offset(r * 0.25, r * 0.25),
        r * 0.35,
        Paint()..color = const Color(0xFFFFCBD9).withAlpha(180),
      );
    }
  }

  void _drawPavilionTable(Canvas canvas, double w, double h) {
    final tableTop = h * 0.835;
    final lipH = h * 0.042;

    // Warm dusk-quartz tabletop
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop, w, lipH),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7B496F), Color(0xFF542D4F)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, tableTop, w, lipH)),
    );
    // Subtle warm rose-gold rim highlight
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop, w, 2.2),
      Paint()..color = const Color(0xFFF3B8A6).withAlpha(170),
    );

    // Deep plum-rosewood pedestal front
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop + lipH, w, h - (tableTop + lipH)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF3A1A3B), Color(0xFF1B0920)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(
          Rect.fromLTWH(0, tableTop + lipH, w, h - (tableTop + lipH)),
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _StaticRosePavilionPainter oldDelegate) => false;
}

class _TwilightPetal {
  final double x;
  final double y;
  final double size;
  final double phase;
  final Color color;

  const _TwilightPetal({
    required this.x,
    required this.y,
    required this.size,
    required this.phase,
    required this.color,
  });

  factory _TwilightPetal.random(Random rng) {
    const palette = [
      Color(0xFFFFD6A5),
      Color(0xFFFF9EBB),
      Color(0xFFF7B2BD),
      Color(0xFFFFE5CC),
    ];
    return _TwilightPetal(
      x: rng.nextDouble(),
      y: 0.12 + rng.nextDouble() * 0.65,
      size: 1.8 + rng.nextDouble() * 2.4,
      phase: rng.nextDouble() * pi * 2,
      color: palette[rng.nextInt(palette.length)],
    );
  }
}

class _AnimatedRosePavilionPainter extends CustomPainter {
  final double progress;
  final List<_TwilightPetal> petals;

  const _AnimatedRosePavilionPainter({
    required this.progress,
    required this.petals,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Drifting sunset twilight clouds
    _drawCloud(canvas, ((w * 0.24 + progress * w) % (w + 130)) - 65, h * 0.17, 0.95);
    _drawCloud(canvas, ((w * 0.76 + progress * w * 0.65) % (w + 130)) - 65, h * 0.24, 0.78);

    // 2. Softly drifting twilight petals & warm motes
    for (final p in petals) {
      final t = progress * pi * 2 + p.phase;
      final px = p.x * w + sin(t) * 10;
      final py = ((p.y + progress * 0.35) % 0.72) * h + h * 0.08;
      final alpha = (75 + 125 * (0.5 + 0.5 * sin(t * 2))).round().clamp(30, 210);
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(sin(t) * 0.7);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: p.size * 2.1, height: p.size * 1.25),
        Paint()..color = p.color.withAlpha(alpha),
      );
      canvas.restore();
    }
  }

  void _drawCloud(Canvas canvas, double cx, double cy, double scale) {
    final p = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFFFD5C2).withAlpha(110),
          const Color(0xFFA64B7A).withAlpha(70),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(cx - 32 * scale, cy - 22 * scale, 64 * scale, 38 * scale));
    canvas.drawCircle(Offset(cx - 16 * scale, cy), 13 * scale, p);
    canvas.drawCircle(Offset(cx, cy - 5 * scale), 17 * scale, p);
    canvas.drawCircle(Offset(cx + 18 * scale, cy), 12 * scale, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 26 * scale, cy - 2 * scale, 54 * scale, 15 * scale),
        Radius.circular(8 * scale),
      ),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedRosePavilionPainter oldDelegate) => true;
}
