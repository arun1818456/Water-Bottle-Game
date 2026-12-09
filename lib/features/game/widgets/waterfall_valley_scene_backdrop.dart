import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Pure-Flutter animated Waterfall Valley scene inspired by sunny green
/// mountain meadows, pine & oak trees, wooden fence/signpost, two-tier
/// waterfall into a clear river, and a foreground wooden stage table.
class WaterfallValleySceneBackdrop extends StatefulWidget {
  const WaterfallValleySceneBackdrop({super.key});

  /// Paints a crisp static snapshot of the Waterfall Valley scene onto [canvas].
  static void paintPreviewSnapshot(Canvas canvas, Size size) {
    const _StaticWaterfallValleyPainter().paint(canvas, size);
    _AnimatedWaterfallValleyPainter(progress: 0.3).paint(canvas, size);
  }

  @override
  State<WaterfallValleySceneBackdrop> createState() =>
      _WaterfallValleySceneBackdropState();
}

class _WaterfallValleySceneBackdropState
    extends State<WaterfallValleySceneBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 36),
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
              painter: _StaticWaterfallValleyPainter(),
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AnimatedWaterfallValleyPainter(
                    progress: _controller.value,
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

class _StaticWaterfallValleyPainter extends CustomPainter {
  const _StaticWaterfallValleyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Bright sunny sky
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.60),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF1F9CF2),
            Color(0xFF63D0FF),
            Color(0xFFC3F2FF),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.60)),
    );

    // Subtle top HUD readability scrim
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.22),
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF0A2A4A).withAlpha(115),
            const Color(0xFF0A2A4A).withAlpha(35),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.22)),
    );

    // 2. Distant misty blue mountains
    _drawMountains(canvas, w, h);

    // 3. Right rocky cliff + cascading waterfall & clear blue river
    _drawWaterfallAndRiver(canvas, w, h);

    // 4. Rolling green meadow slopes
    _drawMeadows(canvas, w, h);

    // 5. Pine trees, left oak tree, wooden signpost & fences with daisies
    _drawTreesAndProps(canvas, w, h);

    // 6. Foreground oak wooden stage table
    _drawWoodenTable(canvas, w, h);
  }

  void _drawMountains(Canvas canvas, double w, double h) {
    final backMtn = Path()
      ..moveTo(0, h * 0.52)
      ..lineTo(w * 0.16, h * 0.36)
      ..lineTo(w * 0.32, h * 0.45)
      ..lineTo(w * 0.50, h * 0.32)
      ..lineTo(w * 0.68, h * 0.44)
      ..lineTo(w * 0.84, h * 0.35)
      ..lineTo(w, h * 0.46)
      ..lineTo(w, h * 0.65)
      ..lineTo(0, h * 0.65)
      ..close();
    canvas.drawPath(
      backMtn,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF83C6F2), Color(0xFFB5E4FA)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, h * 0.32, w, h * 0.33)),
    );
  }

  void _drawWaterfallAndRiver(Canvas canvas, double w, double h) {
    // Calm river pool across lower-mid scene
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.58, w, h * 0.27),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF28B5FF), Color(0xFF107AD6)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, h * 0.58, w, h * 0.27)),
    );

    // Rocky cliff behind right waterfall
    final cliffPath = Path()
      ..moveTo(w * 0.68, h * 0.36)
      ..quadraticBezierTo(w * 0.78, h * 0.26, w, h * 0.28)
      ..lineTo(w, h * 0.68)
      ..lineTo(w * 0.64, h * 0.68)
      ..close();
    canvas.drawPath(
      cliffPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF5A8094), Color(0xFF3E5E72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(w * 0.64, h * 0.26, w * 0.36, h * 0.42)),
    );

    // Lush moss ledge atop cliff
    final mossPath = Path()
      ..moveTo(w * 0.69, h * 0.36)
      ..quadraticBezierTo(w * 0.80, h * 0.25, w, h * 0.28)
      ..lineTo(w, h * 0.34)
      ..quadraticBezierTo(w * 0.82, h * 0.32, w * 0.70, h * 0.40)
      ..close();
    canvas.drawPath(mossPath, Paint()..color = const Color(0xFF53C43A));

    // Waterfall stream
    final wfLeft = w * 0.76;
    final wfW = w * 0.14;
    final wfRect = Rect.fromLTWH(wfLeft, h * 0.34, wfW, h * 0.34);
    canvas.drawRRect(
      RRect.fromRectAndRadius(wfRect, const Radius.circular(10)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF9DF2FF), Color(0xFF32BFFF), Color(0xFF7BE8FF)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(wfRect),
    );
  }

  void _drawMeadows(Canvas canvas, double w, double h) {
    // Left green hill sloping toward the river
    final leftHill = Path()
      ..moveTo(0, h * 0.46)
      ..quadraticBezierTo(w * 0.26, h * 0.48, w * 0.52, h * 0.66)
      ..lineTo(w * 0.56, h * 0.84)
      ..lineTo(0, h * 0.84)
      ..close();
    canvas.drawPath(
      leftHill,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF83E544), Color(0xFF3FA829)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, h * 0.46, w * 0.56, h * 0.38)),
    );

    // Right foreground grassy bank
    final rightBank = Path()
      ..moveTo(w * 0.64, h * 0.70)
      ..quadraticBezierTo(w * 0.82, h * 0.64, w, h * 0.65)
      ..lineTo(w, h * 0.84)
      ..lineTo(w * 0.56, h * 0.84)
      ..close();
    canvas.drawPath(
      rightBank,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7AE040), Color(0xFF369823)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(w * 0.56, h * 0.64, w * 0.44, h * 0.20)),
    );
  }

  void _drawTreesAndProps(Canvas canvas, double w, double h) {
    // Pine trees along left slope
    for (final (cx, baseY, scale) in [
      (w * 0.14, h * 0.60, 1.0),
      (w * 0.24, h * 0.62, 0.82),
      (w * 0.06, h * 0.64, 1.15),
    ]) {
      _drawPineTree(canvas, cx, baseY, 34 * scale, 74 * scale);
    }

    // Left oak tree canopy in top-left corner
    canvas.drawRect(
      Rect.fromLTWH(w * 0.02, h * 0.14, 14, h * 0.42),
      Paint()..color = const Color(0xFF8E4B1A),
    );
    for (final (x, y, r, col) in [
      (w * 0.04, h * 0.08, 42.0, const Color(0xFF3EA82A)),
      (w * 0.14, h * 0.11, 34.0, const Color(0xFF5AD03F)),
      (w * 0.08, h * 0.16, 30.0, const Color(0xFF74E550)),
    ]) {
      canvas.drawCircle(Offset(x, y), r, Paint()..color = col);
    }

    // Right cliff foliage
    for (final (x, y, r, col) in [
      (w * 0.94, h * 0.14, 34.0, const Color(0xFF3EA82A)),
      (w * 0.86, h * 0.12, 26.0, const Color(0xFF5AD03F)),
    ]) {
      canvas.drawCircle(Offset(x, y), r, Paint()..color = col);
    }

    // Wooden directional signpost on left meadow
    final signX = w * 0.20;
    final signBaseY = h * 0.78;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(signX - 4, signBaseY - 56, 8, 56),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF9C521A),
    );
    final board = Path()
      ..moveTo(signX - 24, signBaseY - 52)
      ..lineTo(signX + 18, signBaseY - 52)
      ..lineTo(signX + 28, signBaseY - 41)
      ..lineTo(signX + 18, signBaseY - 30)
      ..lineTo(signX - 24, signBaseY - 30)
      ..close();
    canvas.drawPath(board, Paint()..color = const Color(0xFFE89336));
    canvas.drawPath(
      board,
      Paint()
        ..color = const Color(0xFFA0561B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Small wooden fence on right bank + daisies
    final fenceBaseY = h * 0.82;
    for (int i = 0; i < 3; i++) {
      final px = w * 0.78 + i * 18.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(px, fenceBaseY - 32, 7, 32),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFD98732),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(w * 0.77, fenceBaseY - 24, 46, 5),
      Paint()..color = const Color(0xFFE89B42),
    );

    // Corner green bushes with tiny white flowers
    for (final (bx, by) in [
      (w * 0.08, h * 0.79),
      (w * 0.90, h * 0.79),
    ]) {
      canvas.drawCircle(Offset(bx, by), 22, Paint()..color = const Color(0xFF399E28));
      canvas.drawCircle(Offset(bx + 14, by + 4), 18, Paint()..color = const Color(0xFF56C73D));
      canvas.drawCircle(Offset(bx + 4, by - 4), 3.5, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(bx + 4, by - 4), 1.6, Paint()..color = const Color(0xFFFFD54F));
    }
  }

  void _drawPineTree(
      Canvas canvas, double cx, double baseY, double treeW, double treeH) {
    // Trunk
    canvas.drawRect(
      Rect.fromLTWH(cx - 4, baseY - 14, 8, 16),
      Paint()..color = const Color(0xFF7D4116),
    );
    // 3 foliage tiers
    for (int i = 0; i < 3; i++) {
      final tierBottom = baseY - 10 - i * (treeH * 0.24);
      final tierTop = tierBottom - treeH * 0.40;
      final halfW = treeW * (0.55 - i * 0.11);
      final tri = Path()
        ..moveTo(cx, tierTop)
        ..lineTo(cx + halfW, tierBottom)
        ..lineTo(cx - halfW, tierBottom)
        ..close();
      canvas.drawPath(
        tri,
        Paint()
          ..color = i == 0
              ? const Color(0xFF288228)
              : (i == 1 ? const Color(0xFF38A134) : const Color(0xFF52C242)),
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
  bool shouldRepaint(covariant _StaticWaterfallValleyPainter oldDelegate) =>
      false;
}

class _AnimatedWaterfallValleyPainter extends CustomPainter {
  final double progress;

  const _AnimatedWaterfallValleyPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Drifting fluffy clouds
    _drawCloud(canvas, ((w * 0.25 + progress * w * 1.1) % (w + 120)) - 60, h * 0.14, 1.0);
    _drawCloud(canvas, ((w * 0.72 + progress * w * 0.7) % (w + 120)) - 60, h * 0.20, 0.78);

    // 2. Animated falling white-cyan waterfall streaks & foam splash
    final wfLeft = w * 0.76;
    final wfW = w * 0.14;
    final wfTop = h * 0.34;
    final wfBottom = h * 0.68;
    final streakPaint = Paint()
      ..color = Colors.white.withAlpha(185)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6;
    for (int i = 0; i < 6; i++) {
      final x = wfLeft + wfW * (0.14 + i * 0.14);
      final t = (progress * 4.5 + i * 0.23) % 1.0;
      final y1 = wfTop + t * (wfBottom - wfTop - 16);
      final y2 = y1 + 14;
      canvas.drawLine(Offset(x, y1), Offset(x, y2), streakPaint);
    }

    // Foam splash puffs at base of waterfall
    final splashPulse = 0.85 + 0.15 * sin(progress * pi * 6);
    for (int i = 0; i < 4; i++) {
      final sx = wfLeft + wfW * (0.15 + i * 0.23);
      final sy = wfBottom - 2 + cos(progress * pi * 6 + i) * 2.5;
      canvas.drawCircle(
        Offset(sx, sy),
        7.5 * splashPulse,
        Paint()..color = Colors.white.withAlpha(200),
      );
    }

    // 3. Gentle water shimmer ripples on river
    final ripplePaint = Paint()
      ..color = Colors.white.withAlpha(115)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.0;
    for (int i = 0; i < 4; i++) {
      final rx = w * (0.36 + i * 0.12) + sin(progress * pi * 2 + i) * 8;
      final ry = h * (0.71 + (i % 2) * 0.04);
      canvas.drawLine(Offset(rx, ry), Offset(rx + 22, ry), ripplePaint);
    }
  }

  void _drawCloud(Canvas canvas, double cx, double cy, double scale) {
    final p = Paint()..color = Colors.white.withAlpha(225);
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
  bool shouldRepaint(covariant _AnimatedWaterfallValleyPainter oldDelegate) =>
      true;
}
