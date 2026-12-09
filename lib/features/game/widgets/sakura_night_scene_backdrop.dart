import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Pure-Flutter animated Sakura Pagoda Night scene featuring a starry indigo
/// sky, glowing full moon, cherry blossom branches, warm paper lanterns,
/// glowing pagoda temple, calm lake reflections, bridge railings, and oak table.
class SakuraNightSceneBackdrop extends StatefulWidget {
  const SakuraNightSceneBackdrop({super.key});

  /// Paints a crisp static snapshot of the Sakura Night scene onto [canvas].
  static void paintPreviewSnapshot(Canvas canvas, Size size) {
    const _StaticSakuraNightPainter().paint(canvas, size);
    final rng = Random(77);
    final petals = List.generate(16, (_) => _SakuraPetal.random(rng));
    _AnimatedSakuraNightPainter(
      progress: 0.22,
      petals: petals,
    ).paint(canvas, size);
  }

  @override
  State<SakuraNightSceneBackdrop> createState() =>
      _SakuraNightSceneBackdropState();
}

class _SakuraNightSceneBackdropState extends State<SakuraNightSceneBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final List<_SakuraPetal> _petals;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final rng = Random(77);
    _petals = List.generate(22, (_) => _SakuraPetal.random(rng));
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 38),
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
              painter: _StaticSakuraNightPainter(),
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AnimatedSakuraNightPainter(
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

class _StaticSakuraNightPainter extends CustomPainter {
  const _StaticSakuraNightPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Deep starry night indigo sky
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.85),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF0A1042),
            Color(0xFF1A246E),
            Color(0xFF2D3388),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.85)),
    );

    // 2. Full moon & soft halo in upper-left sky
    final moonCenter = Offset(w * 0.30, h * 0.19);
    canvas.drawCircle(
      moonCenter,
      w * 0.17,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF4C7).withAlpha(110),
            const Color(0xFFFFE59E).withAlpha(30),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: moonCenter, radius: w * 0.17)),
    );
    canvas.drawCircle(
      moonCenter,
      w * 0.085,
      Paint()..color = const Color(0xFFFFF6D6),
    );

    // 3. Misty indigo-violet mountain silhouettes
    final backMtns = Path()
      ..moveTo(0, h * 0.56)
      ..lineTo(w * 0.18, h * 0.39)
      ..lineTo(w * 0.36, h * 0.49)
      ..lineTo(w * 0.56, h * 0.37)
      ..lineTo(w * 0.78, h * 0.48)
      ..lineTo(w, h * 0.41)
      ..lineTo(w, h * 0.70)
      ..lineTo(0, h * 0.70)
      ..close();
    canvas.drawPath(
      backMtns,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF393E96), Color(0xFF242B6E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, h * 0.37, w, h * 0.33)),
    );

    // Mid-ground treeline & hill on right supporting pagoda
    final pagodaHill = Path()
      ..moveTo(0, h * 0.64)
      ..quadraticBezierTo(w * 0.25, h * 0.58, w * 0.50, h * 0.66)
      ..quadraticBezierTo(w * 0.72, h * 0.52, w, h * 0.55)
      ..lineTo(w, h * 0.72)
      ..lineTo(0, h * 0.72)
      ..close();
    canvas.drawPath(pagodaHill, Paint()..color = const Color(0xFF171E59));

    // 4. Glowing Pagoda temple on right hill
    _drawPagoda(canvas, w * 0.77, h * 0.57);

    // 5. Calm midnight lake reflecting moonlight & pagoda
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.69, w, h * 0.16),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF24347A), Color(0xFF1A255E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, h * 0.69, w, h * 0.16)),
    );

    // 6. Left & right wooden bridge railings
    _drawBridgeRailings(canvas, w, h);

    // 7. Top cherry blossom (sakura) branches & hanging glowing lanterns
    _drawSakuraCornersAndLanterns(canvas, w, h);

    // 8. Foreground warm lantern-lit oak table
    _drawWoodenTable(canvas, w, h);
  }

  void _drawPagoda(Canvas canvas, double cx, double baseY) {
    // Stone base
    canvas.drawRect(
      Rect.fromLTWH(cx - 28, baseY - 8, 56, 10),
      Paint()..color = const Color(0xFF2B357A),
    );

    // Two pagoda tiers
    for (int tier = 0; tier < 2; tier++) {
      final tierW = tier == 0 ? 44.0 : 32.0;
      final tierH = tier == 0 ? 22.0 : 18.0;
      final ty = baseY - 8 - tier * 28.0;

      // Glowing amber interior
      canvas.drawRect(
        Rect.fromLTWH(cx - tierW * 0.5, ty - tierH, tierW, tierH),
        Paint()..color = const Color(0xFFFFB74D),
      );
      // Dark roof eaves with upturned tips
      final roof = Path()
        ..moveTo(cx - tierW * 0.76, ty - tierH + 2)
        ..quadraticBezierTo(cx, ty - tierH - 12, cx + tierW * 0.76, ty - tierH + 2)
        ..lineTo(cx + tierW * 0.62, ty - tierH + 6)
        ..lineTo(cx - tierW * 0.62, ty - tierH + 6)
        ..close();
      canvas.drawPath(roof, Paint()..color = const Color(0xFF141847));
    }

    // Top spire
    canvas.drawLine(
      Offset(cx, baseY - 58),
      Offset(cx, baseY - 72),
      Paint()
        ..color = const Color(0xFF141847)
        ..strokeWidth = 2.6,
    );
  }

  void _drawBridgeRailings(Canvas canvas, double w, double h) {
    final railColor = const Color(0xFF8B3B2B);
    final capColor = const Color(0xFFB5513A);
    final baseY = h * 0.84;

    for (final isLeft in [true, false]) {
      final startX = isLeft ? 0.0 : w * 0.78;
      final endX = isLeft ? w * 0.22 : w;
      // Horizontal rails
      canvas.drawRect(
        Rect.fromLTWH(startX, baseY - 46, endX - startX, 5),
        Paint()..color = railColor,
      );
      canvas.drawRect(
        Rect.fromLTWH(startX, baseY - 26, endX - startX, 4),
        Paint()..color = railColor,
      );
      // Posts
      for (final px in [startX + 12, (startX + endX) * 0.5, endX - 10]) {
        canvas.drawRect(
          Rect.fromLTWH(px - 4, baseY - 56, 8, 56),
          Paint()..color = railColor,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(px - 6, baseY - 60, 12, 6),
            const Radius.circular(2),
          ),
          Paint()..color = capColor,
        );
      }
    }
  }

  void _drawSakuraCornersAndLanterns(Canvas canvas, double w, double h) {
    final branchPaint = Paint()
      ..color = const Color(0xFF3E1C3D)
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;

    // Left branch
    canvas.drawLine(Offset(0, h * 0.08), Offset(w * 0.22, h * 0.14), branchPaint);
    // Right branch
    canvas.drawLine(Offset(w, h * 0.07), Offset(w * 0.76, h * 0.13), branchPaint);

    // Cherry blossom puffs
    final sakuraLight = Paint()..color = const Color(0xFFFF9BD6);
    final sakuraDeep = Paint()..color = const Color(0xFFFF69B8);
    for (final (x, y, r, deep) in [
      (w * 0.05, h * 0.06, 22.0, true),
      (w * 0.13, h * 0.09, 20.0, false),
      (w * 0.21, h * 0.12, 16.0, true),
      (w * 0.95, h * 0.05, 24.0, true),
      (w * 0.85, h * 0.09, 20.0, false),
      (w * 0.77, h * 0.12, 16.0, true),
    ]) {
      canvas.drawCircle(Offset(x, y), r, deep ? sakuraDeep : sakuraLight);
    }

    // Hanging glowing paper lanterns
    for (final (lx, ly) in [
      (w * 0.11, h * 0.22),
      (w * 0.88, h * 0.21),
    ]) {
      canvas.drawLine(
        Offset(lx, h * 0.10),
        Offset(lx, ly - 14),
        Paint()
          ..color = const Color(0xFF4A2040)
          ..strokeWidth = 2.0,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(lx, ly), width: 20, height: 28),
          const Radius.circular(8),
        ),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFFEA78), Color(0xFFFF8F00)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Rect.fromCenter(center: Offset(lx, ly), width: 20, height: 28)),
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset(lx, ly - 15), width: 12, height: 4),
        Paint()..color = const Color(0xFF2B122C),
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset(lx, ly + 15), width: 12, height: 4),
        Paint()..color = const Color(0xFF2B122C),
      );
    }
  }

  void _drawWoodenTable(Canvas canvas, double w, double h) {
    final tableTop = h * 0.835;
    final lipH = h * 0.045;

    canvas.drawRect(
      Rect.fromLTWH(0, tableTop, w, lipH),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF6B458), Color(0xFFE39436)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, tableTop, w, lipH)),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop, w, 2.5),
      Paint()..color = const Color(0xFFFFD88A),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop + lipH, w, h - (tableTop + lipH)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFC87424), Color(0xFF9F5212)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(
            Rect.fromLTWH(0, tableTop + lipH, w, h - (tableTop + lipH))),
    );
  }

  @override
  bool shouldRepaint(covariant _StaticSakuraNightPainter oldDelegate) => false;
}

class _SakuraPetal {
  final double x;
  final double y;
  final double size;
  final double speed;
  final double phase;

  const _SakuraPetal({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.phase,
  });

  factory _SakuraPetal.random(Random rng) {
    return _SakuraPetal(
      x: rng.nextDouble(),
      y: rng.nextDouble(),
      size: 3.0 + rng.nextDouble() * 3.5,
      speed: 0.4 + rng.nextDouble() * 0.6,
      phase: rng.nextDouble() * pi * 2,
    );
  }
}

class _AnimatedSakuraNightPainter extends CustomPainter {
  final double progress;
  final List<_SakuraPetal> petals;

  const _AnimatedSakuraNightPainter({
    required this.progress,
    required this.petals,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Twinkling night stars
    for (int i = 0; i < 14; i++) {
      final sx = ((i * 73 + 29) % 100) / 100.0 * w;
      final sy = (0.06 + ((i * 37) % 28) / 100.0) * h;
      final alpha = (90 + 130 * (0.5 + 0.5 * sin(progress * pi * 4 + i))).round();
      canvas.drawCircle(
        Offset(sx, sy),
        i.isEven ? 1.6 : 1.1,
        Paint()..color = const Color(0xFFFFF7D6).withAlpha(alpha),
      );
    }

    // 2. Soft lantern glow pulse
    final pulse = 0.85 + 0.15 * sin(progress * pi * 4);
    for (final (lx, ly) in [(w * 0.11, h * 0.22), (w * 0.88, h * 0.21)]) {
      canvas.drawCircle(
        Offset(lx, ly),
        34 * pulse,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFCC4D).withAlpha(95),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(lx, ly), radius: 34 * pulse)),
      );
    }

    // 3. Shimmering golden pagoda reflection on water
    final waterPaint = Paint()
      ..color = const Color(0xFFFFCB66).withAlpha(110)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.0;
    for (int i = 0; i < 4; i++) {
      final rx = w * 0.72 + sin(progress * pi * 3 + i) * 7;
      final ry = h * (0.72 + i * 0.024);
      canvas.drawLine(Offset(rx, ry), Offset(rx + 26 - i * 4, ry), waterPaint);
    }

    // 4. Drifting pink sakura petals
    for (final p in petals) {
      final t = (p.y + progress * p.speed) % 1.0;
      final px = (p.x * w + sin(progress * pi * 2 + p.phase) * 24) % w;
      final py = t * h * 0.83;
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(progress * pi * 4 + p.phase);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: p.size * 1.6, height: p.size),
        Paint()..color = const Color(0xFFFFA8DC).withAlpha(205),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedSakuraNightPainter oldDelegate) => true;
}
