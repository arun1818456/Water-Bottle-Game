import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Pure-Flutter animated Cozy Studio scene inspired by a sunlit room with
/// striped wallpaper, hanging lamp, window, shelf, plants, and wooden table.
class CozyStudioSceneBackdrop extends StatefulWidget {
  const CozyStudioSceneBackdrop({super.key});

  /// Paints a crisp static snapshot of the Cozy Studio scene onto [canvas]
  /// (used to render the Shop preview card).
  static void paintPreviewSnapshot(Canvas canvas, Size size) {
    const _StaticCozyStudioPainter().paint(canvas, size);
    final rng = Random(17);
    final motes = List.generate(14, (_) => _DustMote.random(rng));
    _AnimatedCozyStudioPainter(
      progress: 0.25,
      motes: motes,
    ).paint(canvas, size);
  }

  @override
  State<CozyStudioSceneBackdrop> createState() =>
      _CozyStudioSceneBackdropState();
}

class _CozyStudioSceneBackdropState extends State<CozyStudioSceneBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final List<_DustMote> _motes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final rng = Random(17);
    _motes = List.generate(18, (_) => _DustMote.random(rng));
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 32),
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
              painter: _StaticCozyStudioPainter(),
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AnimatedCozyStudioPainter(
                    progress: _controller.value,
                    motes: _motes,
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

class _StaticCozyStudioPainter extends CustomPainter {
  const _StaticCozyStudioPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Sky-blue striped wallpaper
    final wallPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF479DE8),
          Color(0xFF66B9F8),
          Color(0xFF7FCCFA),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.85));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.85), wallPaint);

    // Vertical wallpaper stripes
    final stripeCount = 13;
    final stripeWidth = w / stripeCount;
    final stripePaint = Paint()..color = const Color(0xFF3E8FD8).withAlpha(55);
    for (int i = 0; i < stripeCount; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(i * stripeWidth, 0, stripeWidth, h * 0.84),
        stripePaint,
      );
    }

    // Wainscoting / baseboard trim behind table
    final trimTop = h * 0.77;
    canvas.drawRect(
      Rect.fromLTWH(0, trimTop, w, h * 0.08),
      Paint()..color = const Color(0xFFE7EFF7),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, trimTop, w, 3.0),
      Paint()..color = const Color(0xFFBED3EA),
    );

    // Subtle top HUD readability scrim
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.22),
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF0A2444).withAlpha(115),
            const Color(0xFF0A2444).withAlpha(38),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.22)),
    );

    // 2. Window with sky, tree & curtains on upper right
    _drawWindow(canvas, w, h);

    // 3. Hanging towel under right window
    _drawHangingTowel(canvas, w, h);

    // 4. Left wooden shelf with jars and potted trailing plant
    _drawWallShelf(canvas, w, h);

    // 5. Left wooden chest of drawers with potted plant
    _drawDresserAndPlant(canvas, w, h);

    // 6. Hanging matte-black pendant lamp near top-center-left
    _drawPendantLamp(canvas, w, h);

    // 7. Foreground leafy plants behind table corners
    _drawCornerFoliage(canvas, w, h);

    // 8. Foreground warm oak wooden stage table
    _drawWoodenTable(canvas, w, h);
  }

  void _drawWindow(Canvas canvas, double w, double h) {
    final winLeft = w * 0.65;
    final winTop = h * 0.14;
    final winW = w * 0.27;
    final winH = h * 0.30;
    final winRect = Rect.fromLTWH(winLeft, winTop, winW, winH);

    // Exterior sky inside window
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(winRect, const Radius.circular(6)));
    canvas.drawRect(
      winRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF39B2FF), Color(0xFF9BE7FF)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(winRect),
    );

    // Fluffy cloud
    final cloudPaint = Paint()..color = Colors.white.withAlpha(235);
    canvas.drawCircle(Offset(winLeft + winW * 0.32, winTop + winH * 0.30), winW * 0.14, cloudPaint);
    canvas.drawCircle(Offset(winLeft + winW * 0.45, winTop + winH * 0.26), winW * 0.17, cloudPaint);
    canvas.drawCircle(Offset(winLeft + winW * 0.58, winTop + winH * 0.32), winW * 0.13, cloudPaint);

    // Green bushes outside window
    canvas.drawCircle(
      Offset(winLeft + winW * 0.25, winTop + winH * 0.85),
      winW * 0.28,
      Paint()..color = const Color(0xFF53C23A),
    );
    canvas.drawCircle(
      Offset(winLeft + winW * 0.68, winTop + winH * 0.80),
      winW * 0.32,
      Paint()..color = const Color(0xFF3FA629),
    );
    canvas.drawCircle(
      Offset(winLeft + winW * 0.52, winTop + winH * 0.90),
      winW * 0.26,
      Paint()..color = const Color(0xFF72DA4E),
    );
    canvas.restore();

    // Window wooden frame + mullions
    final framePaint = Paint()
      ..color = const Color(0xFFD98732)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(winRect, const Radius.circular(6)),
      framePaint,
    );
    final mullionPaint = Paint()
      ..color = const Color(0xFFC97826)
      ..strokeWidth = 3.2;
    canvas.drawLine(
      Offset(winLeft + winW * 0.5, winTop),
      Offset(winLeft + winW * 0.5, winTop + winH),
      mullionPaint,
    );
    canvas.drawLine(
      Offset(winLeft, winTop + winH * 0.52),
      Offset(winLeft + winW, winTop + winH * 0.52),
      mullionPaint,
    );

    // Window sill
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(winLeft - 6, winTop + winH - 2, winW + 12, 8),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFE09542),
    );

    // Curtain rod
    final rodY = winTop - 8;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(winLeft - 14, rodY, winW + 28, 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFF8C4C1C),
    );

    // Left & right white curtains
    final curtainPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFDCE8F5)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(winLeft - 10, rodY, winW + 20, winH + 16));

    final leftCurtain = Path()
      ..moveTo(winLeft - 6, rodY + 4)
      ..lineTo(winLeft + winW * 0.30, rodY + 4)
      ..quadraticBezierTo(winLeft + winW * 0.14, winTop + winH * 0.45, winLeft + winW * 0.24, winTop + winH + 10)
      ..lineTo(winLeft - 8, winTop + winH + 10)
      ..quadraticBezierTo(winLeft - 2, winTop + winH * 0.48, winLeft - 6, rodY + 4)
      ..close();
    canvas.drawPath(leftCurtain, curtainPaint);

    final rightCurtain = Path()
      ..moveTo(winLeft + winW + 6, rodY + 4)
      ..lineTo(winLeft + winW * 0.70, rodY + 4)
      ..quadraticBezierTo(winLeft + winW * 0.86, winTop + winH * 0.45, winLeft + winW * 0.76, winTop + winH + 10)
      ..lineTo(winLeft + winW + 8, winTop + winH + 10)
      ..quadraticBezierTo(winLeft + winW + 2, winTop + winH * 0.48, winLeft + winW + 6, rodY + 4)
      ..close();
    canvas.drawPath(rightCurtain, curtainPaint);
  }

  void _drawHangingTowel(Canvas canvas, double w, double h) {
    final cx = w * 0.84;
    final topY = h * 0.50;
    // Small bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 16, topY - 3, 32, 4),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF9EB4CC),
    );
    final towelPath = Path()
      ..moveTo(cx - 11, topY)
      ..lineTo(cx + 11, topY)
      ..lineTo(cx + 14, topY + h * 0.11)
      ..quadraticBezierTo(cx, topY + h * 0.125, cx - 14, topY + h * 0.11)
      ..close();
    canvas.drawPath(
      towelPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFCA42), Color(0xFFF39C12)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(cx - 14, topY, 28, h * 0.12)),
    );
  }

  void _drawWallShelf(Canvas canvas, double w, double h) {
    final shelfLeft = w * 0.0;
    final shelfW = w * 0.26;
    final shelfY = h * 0.24;

    // Shelf shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(shelfLeft, shelfY + 5, shelfW, 10),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF1F5D99).withAlpha(90),
    );

    // Shelf plank
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(shelfLeft - 4, shelfY, shelfW + 4, 10),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFD68232),
    );

    // Terracotta pot on left of shelf
    final potLeft = w * 0.03;
    final potW = w * 0.085;
    final potH = h * 0.05;
    final potTop = shelfY - potH;
    final potPath = Path()
      ..moveTo(potLeft, potTop)
      ..lineTo(potLeft + potW, potTop)
      ..lineTo(potLeft + potW * 0.85, shelfY)
      ..lineTo(potLeft + potW * 0.15, shelfY)
      ..close();
    canvas.drawPath(potPath, Paint()..color = const Color(0xFFE07A2B));

    // Green leaves above pot
    final leafPaint = Paint()..color = const Color(0xFF53C23A);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(potLeft + potW * 0.35, potTop - 7), width: 16, height: 12),
      leafPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(potLeft + potW * 0.7, potTop - 9), width: 16, height: 12),
      Paint()..color = const Color(0xFF72DA4E),
    );

    // Honey jar in middle of shelf
    final jarLeft = w * 0.135;
    final jarW = w * 0.065;
    final jarH = h * 0.055;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(jarLeft, shelfY - jarH, jarW, jarH),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFE69D38),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(jarLeft + 2, shelfY - jarH - 4, jarW - 4, 6),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF9C5B25),
    );

    // Small teal jar
    final smallLeft = w * 0.205;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(smallLeft, shelfY - jarH * 0.65, jarW * 0.72, jarH * 0.65),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF56C2C9),
    );
  }

  void _drawDresserAndPlant(Canvas canvas, double w, double h) {
    final left = 0.0;
    final dresserW = w * 0.24;
    final dresserTop = h * 0.56;
    final dresserH = h * 0.28;

    // Dresser body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left - 6, dresserTop, dresserW + 6, dresserH),
        const Radius.circular(6),
      ),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFE5913A), Color(0xFFC26D21)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, dresserTop, dresserW, dresserH)),
    );

    // Top overhang
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left - 8, dresserTop - 6, dresserW + 14, 9),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFF2A549),
    );

    // 3 drawer outlines + knobs
    final drawerPaint = Paint()
      ..color = const Color(0xFF9B4F14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final knobPaint = Paint()..color = const Color(0xFF7B3B0A);
    final drawerH = (dresserH - 22) / 3;
    for (int i = 0; i < 3; i++) {
      final dy = dresserTop + 8 + i * (drawerH + 4);
      final rect = Rect.fromLTWH(6, dy, dresserW - 14, drawerH - 2);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)), drawerPaint);
      canvas.drawCircle(Offset(rect.center.dx - 10, rect.center.dy), 2.5, knobPaint);
      canvas.drawCircle(Offset(rect.center.dx + 10, rect.center.dy), 2.5, knobPaint);
    }

    // White ceramic pot on top of dresser
    final potCx = dresserW * 0.45;
    final potBaseY = dresserTop - 6;
    final potH = h * 0.065;
    final potPath = Path()
      ..moveTo(potCx - 16, potBaseY - potH)
      ..lineTo(potCx + 16, potBaseY - potH)
      ..lineTo(potCx + 12, potBaseY)
      ..lineTo(potCx - 12, potBaseY)
      ..close();
    canvas.drawPath(potPath, Paint()..color = const Color(0xFFF3F6FA));

    // Lush upright plant leaves
    final leafCenter = Offset(potCx, potBaseY - potH);
    for (final (dx, dy, angle, color) in [
      (-14.0, -14.0, -0.5, const Color(0xFF43AF32)),
      (14.0, -14.0, 0.5, const Color(0xFF43AF32)),
      (-8.0, -22.0, -0.25, const Color(0xFF63D047)),
      (8.0, -22.0, 0.25, const Color(0xFF63D047)),
      (0.0, -26.0, 0.0, const Color(0xFF7CE85B)),
    ]) {
      canvas.save();
      canvas.translate(leafCenter.dx + dx, leafCenter.dy + dy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 12, height: 24),
        Paint()..color = color,
      );
      canvas.restore();
    }
  }

  void _drawPendantLamp(Canvas canvas, double w, double h) {
    final cx = w * 0.42;
    final cordTop = 0.0;
    final shadeTop = h * 0.07;

    // Cord
    canvas.drawLine(
      Offset(cx, cordTop),
      Offset(cx, shadeTop),
      Paint()
        ..color = const Color(0xFF1F2A38)
        ..strokeWidth = 3.0,
    );

    // Warm bulb glow
    canvas.drawCircle(
      Offset(cx, shadeTop + 26),
      10,
      Paint()..color = const Color(0xFFFFD95A),
    );

    // Matte black lamp dome
    final dome = Path()
      ..moveTo(cx - 8, shadeTop)
      ..lineTo(cx + 8, shadeTop)
      ..quadraticBezierTo(cx + 24, shadeTop + 10, cx + 26, shadeTop + 26)
      ..lineTo(cx - 26, shadeTop + 26)
      ..quadraticBezierTo(cx - 24, shadeTop + 10, cx - 8, shadeTop)
      ..close();
    canvas.drawPath(
      dome,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF344252), Color(0xFF16202B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(cx - 26, shadeTop, 52, 26)),
    );
  }

  void _drawCornerFoliage(Canvas canvas, double w, double h) {
    final baseY = h * 0.84;
    // Left leaves
    for (final (x, y, rx, ry, col) in [
      (w * 0.04, baseY - 12, 22.0, 14.0, const Color(0xFF399E28)),
      (w * 0.11, baseY - 8, 20.0, 12.0, const Color(0xFF56C73D)),
      (w * 0.90, baseY - 16, 26.0, 16.0, const Color(0xFF399E28)),
      (w * 0.96, baseY - 26, 24.0, 18.0, const Color(0xFF56C73D)),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
        Paint()..color = col,
      );
    }
  }

  void _drawWoodenTable(Canvas canvas, double w, double h) {
    final tableTop = h * 0.835;
    final lipH = h * 0.045;

    // Table surface
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop, w, lipH),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF6B458), Color(0xFFE39436)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, tableTop, w, lipH)),
    );

    // Top highlight rim
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop, w, 2.5),
      Paint()..color = const Color(0xFFFFD88A),
    );

    // Table front edge
    canvas.drawRect(
      Rect.fromLTWH(0, tableTop + lipH, w, h - (tableTop + lipH)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFC87424), Color(0xFF9F5212)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, tableTop + lipH, w, h - (tableTop + lipH))),
    );

    // Subtle wood plank horizontal lines
    final grainPaint = Paint()
      ..color = const Color(0xFFB5641A).withAlpha(90)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(0, tableTop + lipH * 0.5), Offset(w, tableTop + lipH * 0.5), grainPaint);
  }

  @override
  bool shouldRepaint(covariant _StaticCozyStudioPainter oldDelegate) => false;
}

class _DustMote {
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double phase;

  const _DustMote({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.phase,
  });

  factory _DustMote.random(Random rng) {
    return _DustMote(
      x: rng.nextDouble(),
      y: 0.12 + rng.nextDouble() * 0.65,
      radius: 1.4 + rng.nextDouble() * 2.4,
      speed: 0.5 + rng.nextDouble() * 0.8,
      phase: rng.nextDouble() * pi * 2,
    );
  }
}

class _AnimatedCozyStudioPainter extends CustomPainter {
  final double progress;
  final List<_DustMote> motes;

  const _AnimatedCozyStudioPainter({
    required this.progress,
    required this.motes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft breathing warm lamp beam
    final lampCx = w * 0.42;
    final lampTop = h * 0.07 + 26;
    final pulse = 0.88 + 0.12 * sin(progress * pi * 2);
    final conePath = Path()
      ..moveTo(lampCx - 24, lampTop)
      ..lineTo(lampCx + 24, lampTop)
      ..lineTo(lampCx + w * 0.22, h * 0.62)
      ..lineTo(lampCx - w * 0.22, h * 0.62)
      ..close();
    canvas.drawPath(
      conePath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.fromARGB((70 * pulse).round(), 255, 232, 145),
            Color.fromARGB((22 * pulse).round(), 255, 224, 130),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(lampCx - w * 0.22, lampTop, w * 0.44, h * 0.55)),
    );

    // 2. Trailing vine on left shelf gently swaying
    final sway = sin(progress * pi * 2) * 3.5;
    final vineOrigin = Offset(w * 0.075, h * 0.24);
    final vinePaint = Paint()..color = const Color(0xFF63D047);
    for (int i = 0; i < 4; i++) {
      final t = (i + 1) / 4.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            vineOrigin.dx + sway * t + (i.isEven ? -3 : 3),
            vineOrigin.dy + i * 10.0 + 4,
          ),
          width: 10,
          height: 7,
        ),
        vinePaint,
      );
    }

    // 3. Sunlit floating dust motes
    for (final mote in motes) {
      final t = progress * pi * 2 * mote.speed + mote.phase;
      final mx = (mote.x * w + sin(t) * 14) % w;
      final my = mote.y * h + cos(t * 0.8) * 10;
      final alpha = (75 + 75 * sin(t * 1.3)).round().clamp(20, 155);
      canvas.drawCircle(
        Offset(mx, my),
        mote.radius,
        Paint()..color = Colors.white.withAlpha(alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedCozyStudioPainter oldDelegate) => true;
}
