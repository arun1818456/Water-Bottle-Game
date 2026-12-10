import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Time-of-day phases driving the Home Screen sky, celestial body,
/// foliage tint, wooden stage reflection, and pool atmosphere.
enum HomeTimeOfDayPhase {
  morning,   // 05:00 - 10:59 (Sunrise)
  afternoon, // 11:00 - 16:29 (Bright Midday Sun)
  evening,   // 16:30 - 19:29 (Golden Sunset)
  night,     // 19:30 - 04:59 (Starry Night & Moon)
}

/// Pure-Flutter animated Home Screen backdrop adapting automatically to the
/// local time of day (morning sunrise, midday sun, evening sunset, starry night),
/// with drifting clouds, swaying foliage, 3D title emblem, wooden stage,
/// shimmering water pool, and continuously animated pouring glass bottles.
class HomeAnimatedBackground extends StatefulWidget {
  const HomeAnimatedBackground({
    super.key,
    this.overrideTime,
  });

  /// Optional fixed timestamp (useful for deterministic testing or previews).
  final DateTime? overrideTime;

  static HomeTimeOfDayPhase phaseForDateTime(DateTime dt) {
    final minutes = dt.hour * 60 + dt.minute;
    if (minutes >= 300 && minutes < 660) {
      return HomeTimeOfDayPhase.morning;
    }
    if (minutes >= 660 && minutes < 990) {
      return HomeTimeOfDayPhase.afternoon;
    }
    if (minutes >= 990 && minutes < 1170) {
      return HomeTimeOfDayPhase.evening;
    }
    return HomeTimeOfDayPhase.night;
  }

  @override
  State<HomeAnimatedBackground> createState() => _HomeAnimatedBackgroundState();
}

class _HomeAnimatedBackgroundState extends State<HomeAnimatedBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final List<_SkyBubble> _poolBubbles;
  late final List<_BottleMicroBubble> _bottleBubbles;
  late final List<_AmbientSparkle> _sparkles;
  late final List<_NightStar> _stars;
  late HomeTimeOfDayPhase _phase;
  Timer? _clockTimer;
  final _TitlePictureCache _titleCache = _TitlePictureCache();

  HomeTimeOfDayPhase _resolvePhase() =>
      HomeAnimatedBackground.phaseForDateTime(widget.overrideTime ?? DateTime.now());

  void _syncPhase() {
    final next = _resolvePhase();
    if (next != _phase && mounted) {
      setState(() => _phase = next);
    }
  }

  void _startClockTimerIfNeeded() {
    if (!Get.testMode && widget.overrideTime == null) {
      _clockTimer ??= Timer.periodic(const Duration(minutes: 1), (_) => _syncPhase());
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _phase = _resolvePhase();
    final rng = Random(2026);
    _poolBubbles = List.generate(20, (_) => _SkyBubble.random(rng));
    _bottleBubbles = List.generate(18, (_) => _BottleMicroBubble.random(rng));
    _sparkles = List.generate(16, (_) => _AmbientSparkle.random(rng));
    _stars = List.generate(42, (_) => _NightStar.random(rng));
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
      value: 0.14,
    );
    if (!Get.testMode) {
      _controller.repeat();
      _startClockTimerIfNeeded();
    }
  }

  @override
  void didUpdateWidget(covariant HomeAnimatedBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.overrideTime != widget.overrideTime) {
      _syncPhase();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncPhase();
      if (!Get.testMode && !_controller.isAnimating) {
        _controller.repeat();
      }
      _startClockTimerIfNeeded();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_controller.isAnimating) {
        _controller.stop(canceled: false);
      }
      _clockTimer?.cancel();
      _clockTimer = null;
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _titleCache.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _StaticHomeStagePainter(phase: _phase),
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AnimatedHomeScenePainter(
                    progress: _controller.value,
                    phase: _phase,
                    poolBubbles: _poolBubbles,
                    bottleBubbles: _bottleBubbles,
                    sparkles: _sparkles,
                    stars: _stars,
                    titleCache: _titleCache,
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

class _StaticHomeStagePainter extends CustomPainter {
  const _StaticHomeStagePainter({required this.phase});

  final HomeTimeOfDayPhase phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stageTop = h * 0.625;
    final stageApronTop = h * 0.662;
    final stageBottom = h * 0.692;
    final palette = _SkyThemePalette.forPhase(phase);

    // 1. Time-of-day sky gradient
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, stageBottom),
      Paint()
        ..shader = LinearGradient(
          colors: palette.skyColors,
          stops: const [0.0, 0.34, 0.72, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, w, stageBottom)),
    );

    // Atmospheric horizon halo behind title & bottles
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.33),
      max(w, h) * 0.44,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.haloColor.withValues(alpha: palette.haloAlpha),
            palette.haloSecondaryColor.withValues(alpha: palette.haloAlpha * 0.36),
            Colors.transparent,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(
          Rect.fromCircle(
            center: Offset(w * 0.5, h * 0.33),
            radius: max(w, h) * 0.44,
          ),
        ),
    );

    // 2. Lower water pool tinted to match time of day
    canvas.drawRect(
      Rect.fromLTWH(0, stageApronTop, w, h - stageApronTop),
      Paint()
        ..shader = LinearGradient(
          colors: palette.poolColors,
          stops: const [0.0, 0.25, 0.65, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, stageApronTop, w, h - stageApronTop)),
    );

    // Soft water drop shadow directly under the wooden dock
    canvas.drawRect(
      Rect.fromLTWH(0, stageBottom - 2, w, h * 0.055),
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF021E52).withValues(alpha: 0.46),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, stageBottom - 2, w, h * 0.055)),
    );

    // 3. Wooden table / stage deck lit for the current time of day
    _drawWoodenStage(canvas, w, h, stageTop, stageApronTop, stageBottom, palette);
  }

  void _drawWoodenStage(
    Canvas canvas,
    double w,
    double h,
    double stageTop,
    double apronTop,
    double stageBottom,
    _SkyThemePalette palette,
  ) {
    final inset = w * 0.036;
    final topLeft = Offset(inset + w * 0.045, stageTop);
    final topRight = Offset(w - inset - w * 0.045, stageTop);
    final botRight = Offset(w - inset * 0.35, apronTop);
    final botLeft = Offset(inset * 0.35, apronTop);

    final topDeck = Path()
      ..moveTo(topLeft.dx, topLeft.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..lineTo(botRight.dx, botRight.dy)
      ..lineTo(botLeft.dx, botLeft.dy)
      ..close();

    canvas.drawPath(
      topDeck,
      Paint()
        ..shader = LinearGradient(
          colors: palette.woodDeckColors,
          stops: const [0.0, 0.55, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTRB(0, stageTop, w, apronTop)),
    );

    // Center highlight pool on the wooden deck
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, (stageTop + apronTop) * 0.5),
        width: w * 0.64,
        height: (apronTop - stageTop) * 0.72,
      ),
      Paint()
        ..color = palette.woodHighlightColor.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Perspective plank joints + organic horizontal wood grain
    final plankPaint = Paint()
      ..color = const Color(0xFF5A2404).withValues(alpha: 0.28)
      ..strokeWidth = 1.2;
    for (var i = 1; i <= 5; i++) {
      final t = i / 6.0;
      final topX = topLeft.dx + (topRight.dx - topLeft.dx) * t;
      final botX = botLeft.dx + (botRight.dx - botLeft.dx) * t;
      canvas.drawLine(Offset(topX, stageTop), Offset(botX, apronTop), plankPaint);
    }

    // Subtle horizontal wood grain streaks
    final grainStroke = Paint()
      ..color = const Color(0xFF4D1E02).withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (var i = 1; i <= 3; i++) {
      final y = stageTop + (apronTop - stageTop) * (i / 4.0);
      final margin = w * (0.10 - i * 0.015);
      final p = Path()
        ..moveTo(margin, y)
        ..quadraticBezierTo(w * 0.5, y + (i.isEven ? 1.8 : -1.5), w - margin, y);
      canvas.drawPath(p, grainStroke);
    }

    // Back edge crisp catchlight
    canvas.drawLine(
      topLeft + const Offset(2, 1),
      topRight + const Offset(-2, 1),
      Paint()
        ..color = palette.woodBevelColor.withValues(alpha: 0.50)
        ..strokeWidth = 1.6,
    );

    // Wooden front apron / lip
    final apronRect = RRect.fromRectAndCorners(
      Rect.fromLTRB(botLeft.dx, apronTop - 1, botRight.dx, stageBottom),
      bottomLeft: const Radius.circular(11),
      bottomRight: const Radius.circular(11),
    );
    canvas.drawRRect(
      apronRect,
      Paint()
        ..shader = LinearGradient(
          colors: palette.woodApronColors,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(apronRect.outerRect),
    );

    // Front bevel highlight
    canvas.drawLine(
      Offset(botLeft.dx + 6, apronTop),
      Offset(botRight.dx - 6, apronTop),
      Paint()
        ..color = palette.woodBevelColor.withValues(alpha: 0.68)
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _StaticHomeStagePainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class _AnimatedHomeScenePainter extends CustomPainter {
  final double progress;
  final HomeTimeOfDayPhase phase;
  final List<_SkyBubble> poolBubbles;
  final List<_BottleMicroBubble> bottleBubbles;
  final List<_AmbientSparkle> sparkles;
  final List<_NightStar> stars;
  final _TitlePictureCache titleCache;

  _AnimatedHomeScenePainter({
    required this.progress,
    required this.phase,
    required this.poolBubbles,
    required this.bottleBubbles,
    required this.sparkles,
    required this.stars,
    required this.titleCache,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final twoPi = pi * 2;
    final stageTop = h * 0.625;
    final stageBottom = h * 0.692;
    final palette = _SkyThemePalette.forPhase(phase);

    // 1. Time-of-day celestial layer (twinkling stars, shooting star, sun or crescent moon)
    _drawCelestialBodies(canvas, w, h, progress, twoPi, palette);

    // 2. Soft diagonal sunbeams / moonbeams
    _drawSunBeams(canvas, w, h, progress, stageTop, palette);

    // 3. Drifting fluffy layered clouds
    _drawDriftingClouds(canvas, w, h, progress, palette);

    // 4. Shimmering water pool ripples & rising bubbles
    _drawAnimatedPool(canvas, w, h, stageBottom, progress, twoPi, palette);

    // 5. Swaying multi-layered tropical foliage & blossoms
    _drawTropicalFoliage(canvas, w, h, progress, twoPi, palette);

    // 6. Stylized 3D Title Emblem with ribbon crest & light sweep
    _drawGameTitle(canvas, w, h, progress, twoPi);

    // 7. Animated pouring & sparkling showcase bottles on the wooden stage
    _drawShowcaseBottles(canvas, w, h, stageTop, progress, twoPi);

    // 8. Gentle ambient sparkles / fireflies drifting in the air
    _drawAmbientSparkles(canvas, w, h, progress, twoPi, palette);
  }

  void _drawCelestialBodies(
    Canvas canvas,
    double w,
    double h,
    double p,
    double twoPi,
    _SkyThemePalette palette,
  ) {
    // Twinkling stars in Night (all 42) and early twilight stars in Evening (first 14)
    if (phase == HomeTimeOfDayPhase.night || phase == HomeTimeOfDayPhase.evening) {
      final starLimit = phase == HomeTimeOfDayPhase.night ? stars.length : 14;
      final baseOpacity = phase == HomeTimeOfDayPhase.night ? 0.92 : 0.42;
      for (var i = 0; i < starLimit; i++) {
        final st = stars[i];
        final sx = st.x * w;
        final sy = st.y * h * (phase == HomeTimeOfDayPhase.night ? 0.56 : 0.25);
        final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(p * twoPi * 5.0 + st.phase));
        final alpha = baseOpacity * twinkle;
        if (st.isFourPoint) {
          _drawFourPointSparkle(
            canvas,
            center: Offset(sx, sy),
            radius: st.radius * 2.3 * (0.8 + 0.2 * twinkle),
            color: const Color(0xFFEAF6FF).withValues(alpha: alpha),
          );
        } else {
          canvas.drawCircle(
            Offset(sx, sy),
            st.radius,
            Paint()..color = const Color(0xFFEAF6FF).withValues(alpha: alpha),
          );
        }
      }
    }

    // Subtle shooting star gliding across the night sky
    if (phase == HomeTimeOfDayPhase.night) {
      final shootCycle = (p * 2.0) % 1.0;
      if (shootCycle < 0.22) {
        final t = shootCycle / 0.22;
        final fade = sin(t * pi);
        final head = Offset(
          w * (0.12 + t * 0.55),
          h * (0.09 + t * 0.14),
        );
        final tail = head - Offset(w * 0.12, h * 0.032);
        canvas.drawLine(
          tail,
          head,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Colors.transparent,
                const Color(0xFFB3EAFF).withValues(alpha: 0.9 * fade),
              ],
            ).createShader(Rect.fromPoints(tail, head))
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          head,
          2.2,
          Paint()..color = Colors.white.withValues(alpha: fade),
        );
      }
    }

    final scale = min(w / 375.0, h / 740.0).clamp(0.75, 1.3);

    // Moon at Night
    if (phase == HomeTimeOfDayPhase.night) {
      final moonPos = Offset(w * 0.82, h * 0.135);
      final moonR = 23.0 * scale;
      final pulse = 1.0 + 0.06 * sin(p * twoPi * 2.0);

      // Lunar glow halo
      canvas.drawCircle(
        moonPos,
        moonR * 3.1 * pulse,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFD9EEFF).withValues(alpha: 0.34),
              const Color(0xFF7CB8FF).withValues(alpha: 0.10),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: moonPos, radius: moonR * 3.1 * pulse)),
      );

      // Glowing crescent moon using Path.combine (no offscreen saveLayer needed)
      final fullMoon = Path()
        ..addOval(Rect.fromCircle(center: moonPos, radius: moonR));
      final cutMoon = Path()
        ..addOval(
          Rect.fromCircle(
            center: moonPos + Offset(moonR * 0.42, -moonR * 0.24),
            radius: moonR * 0.86,
          ),
        );
      final crescent = Path.combine(PathOperation.difference, fullMoon, cutMoon);
      canvas.drawPath(
        crescent,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFD9EAFF), Color(0xFF9AC5FF)],
            center: Alignment(-0.3, -0.3),
          ).createShader(Rect.fromCircle(center: moonPos, radius: moonR)),
      );
      return;
    }

    // Sun for Morning (low sunrise), Afternoon (high blazing midday sun), Evening (setting coral sun)
    final Offset sunPos;
    final double sunR;
    final Color sunCoreColor;
    final Color sunRimColor;
    final Color sunRayColor;

    switch (phase) {
      case HomeTimeOfDayPhase.morning:
        sunPos = Offset(w * 0.83, h * 0.31);
        sunR = 26.0 * scale;
        sunCoreColor = const Color(0xFFFFF8D6);
        sunRimColor = const Color(0xFFFFAB40);
        sunRayColor = const Color(0xFFFFD180);
        break;
      case HomeTimeOfDayPhase.afternoon:
        sunPos = Offset(w * 0.82, h * 0.135);
        sunR = 24.0 * scale;
        sunCoreColor = const Color(0xFFFFFFFF);
        sunRimColor = const Color(0xFFFFD54F);
        sunRayColor = const Color(0xFFFFEE93);
        break;
      case HomeTimeOfDayPhase.evening:
        sunPos = Offset(w * 0.83, h * 0.32);
        sunR = 27.0 * scale;
        sunCoreColor = const Color(0xFFFFE59E);
        sunRimColor = const Color(0xFFFF5E3A);
        sunRayColor = const Color(0xFFFF9068);
        break;
      case HomeTimeOfDayPhase.night:
        return;
    }

    final pulse = 1.0 + 0.07 * sin(p * twoPi * 3.0);

    // Wide outer solar corona
    canvas.drawCircle(
      sunPos,
      sunR * 3.4 * pulse,
      Paint()
        ..shader = RadialGradient(
          colors: [
            sunRayColor.withValues(alpha: 0.48),
            sunRimColor.withValues(alpha: 0.16),
            Colors.transparent,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(Rect.fromCircle(center: sunPos, radius: sunR * 3.4 * pulse)),
    );

    // Gently rotating solar rays
    canvas.save();
    canvas.translate(sunPos.dx, sunPos.dy);
    canvas.rotate(p * twoPi * 0.5);
    const rayCount = 10;
    for (var i = 0; i < rayCount; i++) {
      canvas.save();
      canvas.rotate((twoPi / rayCount) * i);
      final rayLen = sunR * (i.isEven ? 1.85 : 1.55);
      final rayPath = Path()
        ..moveTo(-sunR * 0.14, sunR * 0.9)
        ..lineTo(0, rayLen)
        ..lineTo(sunR * 0.14, sunR * 0.9)
        ..close();
      canvas.drawPath(
        rayPath,
        Paint()..color = sunRayColor.withValues(alpha: 0.42),
      );
      canvas.restore();
    }
    canvas.restore();

    // Bright solar disc
    canvas.drawCircle(
      sunPos,
      sunR,
      Paint()
        ..shader = RadialGradient(
          colors: [sunCoreColor, sunRimColor],
          stops: const [0.4, 1.0],
        ).createShader(Rect.fromCircle(center: sunPos, radius: sunR)),
    );
  }

  void _drawSunBeams(
    Canvas canvas,
    double w,
    double h,
    double p,
    double stageTop,
    _SkyThemePalette palette,
  ) {
    final sway = sin(p * pi * 2) * w * 0.04;
    final beamDefs = [
      (0.16, 0.14, 0.09),
      (0.47, 0.24, 0.11),
      (0.77, 0.15, 0.08),
    ];
    for (final (cxFrac, widthFrac, alpha) in beamDefs) {
      final topX = w * cxFrac + sway;
      final bw = w * widthFrac;
      final effectiveAlpha = alpha * palette.beamAlphaScale;
      final path = Path()
        ..moveTo(topX - bw * 0.35, 0)
        ..lineTo(topX + bw * 0.35, 0)
        ..lineTo(topX + bw * 1.15, stageTop)
        ..lineTo(topX - bw * 0.85, stageTop)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            colors: [
              palette.beamColor.withValues(alpha: effectiveAlpha),
              palette.beamSecondaryColor.withValues(alpha: effectiveAlpha * 0.45),
              Colors.transparent,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Rect.fromLTWH(0, 0, w, stageTop)),
      );
    }
  }

  void _drawDriftingClouds(
    Canvas canvas,
    double w,
    double h,
    double p,
    _SkyThemePalette palette,
  ) {
    final span = w + 210;
    final c1x = ((w * 0.14 + p * span) % span) - 105;
    final c2x = ((w * 0.72 + p * span * 0.75) % span) - 105;
    final c3x = ((w * 0.44 + p * span * 0.5) % span) - 105;

    _drawCloud(canvas, c1x, h * 0.125, min(w * 0.26, 98), 0.92 * palette.cloudAlphaScale, palette);
    _drawCloud(canvas, c2x, h * 0.165, min(w * 0.30, 114), 0.86 * palette.cloudAlphaScale, palette);
    _drawCloud(canvas, c3x, h * 0.255, min(w * 0.22, 82), 0.52 * palette.cloudAlphaScale, palette);
  }

  void _drawCloud(
    Canvas canvas,
    double cx,
    double cy,
    double width,
    double alpha,
    _SkyThemePalette palette,
  ) {
    final r = width * 0.24;
    final cloudPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          palette.cloudTopColor.withValues(alpha: alpha),
          palette.cloudBottomColor.withValues(alpha: alpha * 0.92),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromCenter(center: Offset(cx, cy), width: width, height: r * 2));

    final path = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx - width * 0.25, cy + r * 0.22), radius: r * 0.84))
      ..addOval(Rect.fromCircle(center: Offset(cx - width * 0.04, cy - r * 0.14), radius: r * 1.08))
      ..addOval(Rect.fromCircle(center: Offset(cx + width * 0.21, cy + r * 0.12), radius: r * 0.92))
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + r * 0.38), width: width * 0.90, height: r * 0.92),
          Radius.circular(r * 0.46),
        ),
      );
    canvas.drawPath(path, cloudPaint);
  }

  void _drawAnimatedPool(
    Canvas canvas,
    double w,
    double h,
    double stageBottom,
    double p,
    double twoPi,
    _SkyThemePalette palette,
  ) {
    final poolH = h - stageBottom;
    if (poolH <= 0) return;

    // Dock-edge water foam/reflection ring right beneath wooden stage
    final dockRipple = sin(p * twoPi * 4.0) * 1.8;
    canvas.drawLine(
      Offset(w * 0.06, stageBottom + 4 + dockRipple),
      Offset(w * 0.94, stageBottom + 4 - dockRipple),
      Paint()
        ..color = palette.poolRippleColor.withValues(alpha: 0.34)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Shimmering horizontal caustic wave bands
    for (var i = 0; i < 6; i++) {
      final t = i / 6.0;
      final yBase = stageBottom + poolH * (0.10 + t * 0.78);
      final wavePath = Path();
      final amp = 2.2 + t * 2.4;
      final phase = p * twoPi * 2.0 + i * 1.15;
      wavePath.moveTo(0, yBase);
      for (double x = 0; x <= w; x += max(16, w / 16)) {
        final dy = sin((x / w) * twoPi * 2.2 + phase) * amp;
        wavePath.lineTo(x, yBase + dy);
      }
      canvas.drawPath(
        wavePath,
        Paint()
          ..color = palette.poolRippleColor.withValues(alpha: 0.22 - t * 0.09)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2 + t * 1.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // Rising glossy bubbles in the pool
    for (final b in poolBubbles) {
      final yNorm = (b.startY - p * b.speed) % 1.0;
      final by = stageBottom + poolH * (0.05 + yNorm * 0.90);
      final bx = b.x * w + sin(p * twoPi * 2 + b.phase) * 7.0;
      final r = b.radius;

      canvas.drawCircle(
        Offset(bx, by),
        r,
        Paint()
          ..color = palette.poolRippleColor.withValues(alpha: b.alpha * 0.26)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset(bx, by),
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: b.alpha * 0.56)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
      canvas.drawCircle(
        Offset(bx - r * 0.32, by - r * 0.32),
        r * 0.26,
        Paint()..color = Colors.white.withValues(alpha: b.alpha * 0.85),
      );
    }
  }

  void _drawTropicalFoliage(
    Canvas canvas,
    double w,
    double h,
    double p,
    double twoPi,
    _SkyThemePalette palette,
  ) {
    final swaySlow = sin(p * twoPi * 2.0) * 0.055;
    final swayAlt = sin(p * twoPi * 2.0 + 1.4) * 0.065;
    final scale = min(w / 380.0, h / 760.0).clamp(0.75, 1.35);

    // Top-left lush layered palm cluster + blossom
    _drawLeafCluster(
      canvas,
      origin: Offset(-10 * scale, -6 * scale),
      baseAngles: const [0.24, 0.56, 0.88, 1.18],
      lengths: [96 * scale, 114 * scale, 92 * scale, 70 * scale],
      widths: [24 * scale, 28 * scale, 22 * scale, 18 * scale],
      sway: swaySlow,
      darkColor: palette.foliageTopDark,
      midColor: palette.foliageTopMid,
      lightColor: palette.foliageTopLight,
    );
    _drawTropicalFlower(
      canvas,
      center: Offset(22 * scale, 36 * scale),
      radius: 9.5 * scale,
      rotation: p * 0.6,
      petalColor: phase == HomeTimeOfDayPhase.night
          ? const Color(0xFFB388FF)
          : const Color(0xFFFF66B2),
    );

    // Top-right lush layered palm cluster + blossom
    _drawLeafCluster(
      canvas,
      origin: Offset(w + 10 * scale, -6 * scale),
      baseAngles: const [pi - 0.24, pi - 0.56, pi - 0.88, pi - 1.18],
      lengths: [94 * scale, 112 * scale, 90 * scale, 68 * scale],
      widths: [24 * scale, 28 * scale, 22 * scale, 18 * scale],
      sway: -swayAlt,
      darkColor: palette.foliageTopDark,
      midColor: palette.foliageTopMid,
      lightColor: palette.foliageTopLight,
    );
    _drawTropicalFlower(
      canvas,
      center: Offset(w - 22 * scale, 36 * scale),
      radius: 9.5 * scale,
      rotation: -p * 0.6 + 0.5,
      petalColor: phase == HomeTimeOfDayPhase.night
          ? const Color(0xFF40E0D0)
          : const Color(0xFFFFCA28),
    );

    // Mid-left & mid-right side vine leaves framing the bottles
    _drawLeafCluster(
      canvas,
      origin: Offset(-6 * scale, h * 0.43),
      baseAngles: const [-0.48, -0.04, 0.44],
      lengths: [52 * scale, 64 * scale, 48 * scale],
      widths: [16 * scale, 19 * scale, 15 * scale],
      sway: swayAlt,
      darkColor: palette.foliageTopDark,
      midColor: palette.foliageTopMid,
      lightColor: palette.foliageTopLight,
    );

    _drawLeafCluster(
      canvas,
      origin: Offset(w + 6 * scale, h * 0.42),
      baseAngles: const [pi + 0.48, pi + 0.04, pi - 0.44],
      lengths: [52 * scale, 64 * scale, 48 * scale],
      widths: [16 * scale, 19 * scale, 15 * scale],
      sway: -swaySlow,
      darkColor: palette.foliageTopDark,
      midColor: palette.foliageTopMid,
      lightColor: palette.foliageTopLight,
    );

    // Bottom-left & bottom-right foreground tropical leaves
    _drawLeafCluster(
      canvas,
      origin: Offset(-12 * scale, h * 0.87),
      baseAngles: const [-1.02, -0.60, -0.22],
      lengths: [84 * scale, 96 * scale, 70 * scale],
      widths: [22 * scale, 25 * scale, 19 * scale],
      sway: swaySlow,
      darkColor: palette.foliageBotDark,
      midColor: palette.foliageBotMid,
      lightColor: palette.foliageBotLight,
    );

    _drawLeafCluster(
      canvas,
      origin: Offset(w + 12 * scale, h * 0.87),
      baseAngles: const [pi + 1.02, pi + 0.60, pi + 0.22],
      lengths: [84 * scale, 96 * scale, 70 * scale],
      widths: [22 * scale, 25 * scale, 19 * scale],
      sway: -swayAlt,
      darkColor: palette.foliageBotDark,
      midColor: palette.foliageBotMid,
      lightColor: palette.foliageBotLight,
    );
  }

  void _drawLeafCluster(
    Canvas canvas, {
    required Offset origin,
    required List<double> baseAngles,
    required List<double> lengths,
    required List<double> widths,
    required double sway,
    required Color darkColor,
    required Color midColor,
    required Color lightColor,
  }) {
    for (var i = 0; i < baseAngles.length; i++) {
      final angle = baseAngles[i] + sway * (i.isEven ? 1.0 : 0.75);
      final len = lengths[i];
      final wid = widths[i];

      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.rotate(angle);

      // Soft leaf drop shadow
      final leafPath = Path()
        ..moveTo(0, 0)
        ..cubicTo(len * 0.28, -wid * 1.05, len * 0.72, -wid * 0.68, len, 0)
        ..cubicTo(len * 0.72, wid * 0.68, len * 0.28, wid * 1.05, 0, 0)
        ..close();

      canvas.drawPath(
        leafPath.shift(const Offset(0, 3)),
        Paint()..color = const Color(0xFF042D00).withValues(alpha: 0.22),
      );

      canvas.drawPath(
        leafPath,
        Paint()
          ..shader = LinearGradient(
            colors: [darkColor, midColor, lightColor],
            stops: const [0.0, 0.56, 1.0],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ).createShader(Rect.fromLTWH(0, -wid, len, wid * 2)),
      );

      // Center leaf vein + side veins
      final veinPaint = Paint()
        ..color = lightColor.withValues(alpha: 0.52)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(4, 0), Offset(len * 0.88, 0), veinPaint);
      for (var v = 1; v <= 3; v++) {
        final vx = len * (0.24 * v);
        final vw = wid * (0.45 - v * 0.08);
        canvas.drawLine(Offset(vx, 0), Offset(vx + len * 0.11, -vw), veinPaint);
        canvas.drawLine(Offset(vx, 0), Offset(vx + len * 0.11, vw), veinPaint);
      }

      canvas.restore();
    }
  }

  void _drawTropicalFlower(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double rotation,
    required Color petalColor,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    for (var i = 0; i < 5; i++) {
      canvas.save();
      canvas.rotate((pi * 2 / 5) * i);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, -radius * 0.62), width: radius * 0.75, height: radius * 1.05),
        Paint()
          ..shader = RadialGradient(
            colors: [Colors.white, petalColor],
            center: const Alignment(0, 0.6),
            radius: 0.9,
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius * 1.3)),
      );
      canvas.restore();
    }
    canvas.drawCircle(
      Offset.zero,
      radius * 0.30,
      Paint()..color = const Color(0xFFFFEA00),
    );
    canvas.restore();
  }

  void _drawGameTitle(
    Canvas canvas,
    double w,
    double h,
    double p,
    double twoPi,
  ) {
    final bobY = sin(p * twoPi * 3.0) * (h * 0.004);
    final center = Offset(w * 0.5, h * 0.222 + bobY);
    final titleScale = min(w / 370.0, h / 760.0).clamp(0.72, 1.32);

    // 1 & 3 & 4 (static 3D emblem layers) cached once per titleScale in a ui.Picture
    final cached = titleCache.getOrBuild(titleScale);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.drawPicture(cached.picture);
    canvas.restore();

    // 2. Curved water-splash swoosh beneath the title
    _drawTitleWaterSplash(
      canvas,
      center + Offset(0, 46 * titleScale),
      titleScale,
      p,
      twoPi,
    );

    // 5. Periodic diagonal specular sheen across WATER / BOTTLE (only when visible)
    final sheenPhase = (p * 4.0) % 1.0;
    final sweepCenter = -0.35 + sheenPhase * 1.7;
    if (sweepCenter > -0.18 && sweepCenter < 1.18) {
      _paintTextSheen(
        canvas,
        text: 'WATER',
        center: Offset(center.dx, center.dy - 6 * titleScale),
        fontSize: 38 * titleScale,
        letterSpacing: 2.2 * titleScale,
        textSize: cached.waterSize,
        sweepCenter: sweepCenter,
      );
      _paintTextSheen(
        canvas,
        text: 'BOTTLE',
        center: Offset(center.dx, center.dy + 28 * titleScale),
        fontSize: 32 * titleScale,
        letterSpacing: 2.0 * titleScale,
        textSize: cached.bottleSize,
        sweepCenter: sweepCenter,
      );
    }

    // Cute sparkling 4-point stars flanking the logo & AIS crest
    _drawFourPointSparkle(
      canvas,
      center: Offset(center.dx - 104 * titleScale, center.dy - 12 * titleScale),
      radius: 7.5 * titleScale * (0.75 + 0.25 * sin(p * twoPi * 6.0)),
      color: const Color(0xFFFFFFFF),
    );
    _drawFourPointSparkle(
      canvas,
      center: Offset(center.dx + 106 * titleScale, center.dy + 18 * titleScale),
      radius: 8.5 * titleScale * (0.75 + 0.25 * cos(p * twoPi * 6.0)),
      color: const Color(0xFFFFEE88),
    );
    _drawFourPointSparkle(
      canvas,
      center: Offset(center.dx + 48 * titleScale, center.dy - 54 * titleScale),
      radius: 5.2 * titleScale * (0.7 + 0.3 * sin(p * twoPi * 6.0 + 1.2)),
      color: const Color(0xFF9BF6FF),
    );
  }

  void _drawTitleWaterSplash(
    Canvas canvas,
    Offset baseCenter,
    double scale,
    double p,
    double twoPi,
  ) {
    final waveOffset = sin(p * twoPi * 4.0) * 1.5 * scale;
    final arcPath = Path()
      ..moveTo(baseCenter.dx - 92 * scale, baseCenter.dy - 6 * scale)
      ..quadraticBezierTo(
        baseCenter.dx,
        baseCenter.dy + 14 * scale + waveOffset,
        baseCenter.dx + 92 * scale,
        baseCenter.dy - 6 * scale,
      )
      ..quadraticBezierTo(
        baseCenter.dx,
        baseCenter.dy + 7 * scale + waveOffset,
        baseCenter.dx - 92 * scale,
        baseCenter.dy - 6 * scale,
      )
      ..close();

    canvas.drawPath(
      arcPath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF4CE8FF).withValues(alpha: 0.0),
            const Color(0xFF8DF4FF).withValues(alpha: 0.78),
            Colors.white.withValues(alpha: 0.90),
            const Color(0xFF8DF4FF).withValues(alpha: 0.78),
            const Color(0xFF4CE8FF).withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.22, 0.5, 0.78, 1.0],
        ).createShader(
          Rect.fromCenter(center: baseCenter, width: 190 * scale, height: 24 * scale),
        ),
    );

    // Cute floating water droplets around the splash arc
    final droplets = [
      (Offset(-96 * scale, -12 * scale), 3.4 * scale),
      (Offset(-82 * scale, 4 * scale), 2.3 * scale),
      (Offset(96 * scale, -12 * scale), 3.4 * scale),
      (Offset(82 * scale, 4 * scale), 2.3 * scale),
    ];
    for (final (offset, r) in droplets) {
      final pos = baseCenter + offset + Offset(0, waveOffset * 0.6);
      canvas.drawCircle(
        pos,
        r,
        Paint()..color = const Color(0xFFA9F7FF).withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        pos - Offset(r * 0.28, r * 0.28),
        r * 0.35,
        Paint()..color = Colors.white,
      );
    }
  }

  void _paintTextSheen(
    Canvas canvas, {
    required String text,
    required Offset center,
    required double fontSize,
    required double letterSpacing,
    required Size textSize,
    required double sweepCenter,
  }) {
    final topLeft = Offset(center.dx - textSize.width / 2, center.dy - textSize.height / 2);
    final localBounds = Rect.fromLTWH(0, 0, textSize.width, textSize.height);
    canvas.save();
    canvas.translate(topLeft.dx, topLeft.dy);
    final sheenPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: letterSpacing,
          height: 1.0,
          foreground: Paint()
            ..shader = LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.0),
                Colors.white.withValues(alpha: 0.55),
                Colors.white.withValues(alpha: 0.0),
              ],
              stops: [
                (sweepCenter - 0.16).clamp(0.0, 1.0),
                sweepCenter.clamp(0.0, 1.0),
                (sweepCenter + 0.16).clamp(0.0, 1.0),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(localBounds),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    sheenPainter.paint(canvas, Offset.zero);
    canvas.restore();
  }

  void _drawShowcaseBottles(
    Canvas canvas,
    double w,
    double h,
    double stageTop,
    double p,
    double twoPi,
  ) {
    // 8-second continuous pour cycle (3 cycles per 24s controller loop)
    final cycle = (p * 3.0) % 1.0;

    // Pour kinematics: lift+tilt (0..0.18), pour stream (0.14..0.68), return (0.68..0.85)
    final double tiltProgress;
    if (cycle < 0.18) {
      tiltProgress = Curves.easeOutCubic.transform(cycle / 0.18);
    } else if (cycle < 0.68) {
      tiltProgress = 1.0;
    } else if (cycle < 0.85) {
      tiltProgress = 1.0 - Curves.easeInOutCubic.transform((cycle - 0.68) / 0.17);
    } else {
      tiltProgress = 0.0;
    }

    final double pourAmount = cycle < 0.14
        ? 0.0
        : cycle < 0.68
            ? ((cycle - 0.14) / 0.54).clamp(0.0, 1.0)
            : cycle < 0.85
                ? 1.0
                : 1.0 - ((cycle - 0.85) / 0.15).clamp(0.0, 1.0);

    final double streamAlpha = (cycle >= 0.14 && cycle <= 0.68)
        ? sin(((cycle - 0.14) / 0.54) * pi).clamp(0.0, 1.0)
        : 0.0;

    final scale = min(w / 375.0, h / 740.0).clamp(0.72, 1.28);
    final bottleW = 46.0 * scale;
    final bottleH = 118.0 * scale;
    final deckY = stageTop + h * 0.017;
    final centerX = w * 0.5;
    final spacing = 64.0 * scale;

    // Bottle 1 (Far Left standing): Completed / glowing Cyan & Emerald bottle with sparkle
    _drawGlassBottle(
      canvas,
      baseCenter: Offset(centerX - spacing * 1.48, deckY),
      width: bottleW,
      height: bottleH,
      layers: const [
        (Color(0xFF0172F4), 1.0),
        (Color(0xFF23BD10), 1.0),
        (Color(0xFF07EFFD), 1.0),
      ],
      wavePhase: p * twoPi * 4.0,
      tiltAngle: 0.0,
      bubbleSeed: 0,
      progress: p,
      glowColor: const Color(0xFF07EFFD),
    );

    // Bottle 2 (Center-Left receiving bottle): Blue + Gold, filling with glowing Magenta
    final receivingBase = Offset(centerX - spacing * 0.44, deckY + 4 * scale);
    final receivingW = bottleW * 1.05;
    final receivingH = bottleH * 1.05;
    _drawGlassBottle(
      canvas,
      baseCenter: receivingBase,
      width: receivingW,
      height: receivingH,
      layers: [
        const (Color(0xFF0172F4), 1.0),
        const (Color(0xFFFDCA05), 1.0),
        if (pourAmount > 0.02) (const Color(0xFFFC15B5), pourAmount * 1.25),
      ],
      wavePhase: p * twoPi * 4.5 + 1.1,
      tiltAngle: 0.0,
      bubbleSeed: 1,
      progress: p,
      isReceivingRipple: streamAlpha > 0.1,
      glowColor: const Color(0xFFFC15B5),
    );

    // Bottle 4 (Far Right standing): Purple, Gold, Aqua
    _drawGlassBottle(
      canvas,
      baseCenter: Offset(centerX + spacing * 1.48, deckY),
      width: bottleW,
      height: bottleH,
      layers: const [
        (Color(0xFF6A02E9), 1.0),
        (Color(0xFFFDCA05), 1.0),
        (Color(0xFF25F4FE), 1.0),
      ],
      wavePhase: p * twoPi * 4.0 + 2.3,
      tiltAngle: 0.0,
      bubbleSeed: 2,
      progress: p,
      glowColor: const Color(0xFF6A02E9),
    );

    // Bottle 3 (Center-Right elevated & tilting to pour Magenta into Bottle 2)
    final restPos = Offset(centerX + spacing * 0.54, deckY + 2 * scale);
    final pourW = bottleW * 1.02;
    final pourH = bottleH * 1.02;
    final pourPos = Offset(
      receivingBase.dx + 64 * scale,
      receivingBase.dy - receivingH * 0.88,
    );
    final pourBottleCenter = Offset.lerp(restPos, pourPos, tiltProgress)!;
    final tiltAngle = -0.86 * tiltProgress;

    // Compute exact 2D rotated mouth coordinates from _drawGlassBottle's pivot
    if (streamAlpha > 0.03) {
      final rotCenter = Offset(pourBottleCenter.dx, pourBottleCenter.dy - pourH * 0.5);
      final localMouth = Offset(-pourW * 0.21, -pourH * 0.5);
      final cosT = cos(tiltAngle);
      final sinT = sin(tiltAngle);
      final startPoint = rotCenter +
          Offset(
            localMouth.dx * cosT - localMouth.dy * sinT,
            localMouth.dx * sinT + localMouth.dy * cosT,
          );

      // Receiving bottle mouth entry & liquid impact surface
      final receivingMouth = Offset(
        receivingBase.dx,
        receivingBase.dy - receivingH * 0.94,
      );
      final impactPoint = Offset(
        receivingBase.dx,
        receivingBase.dy - receivingH * (0.45 + pourAmount * 0.16),
      );

      _drawPourStream(
        canvas,
        start: startPoint,
        mouth: receivingMouth,
        end: impactPoint,
        alpha: streamAlpha,
        scale: scale,
        progress: p,
      );
    }

    _drawGlassBottle(
      canvas,
      baseCenter: pourBottleCenter,
      width: pourW,
      height: pourH,
      layers: [
        const (Color(0xFF6A02E9), 1.0),
        const (Color(0xFFFDCA05), 0.9),
        if (1.0 - pourAmount * 0.85 > 0.05)
          (const Color(0xFFFC15B5), 1.1 - pourAmount * 0.9),
      ],
      wavePhase: p * twoPi * 5.0 + 0.6,
      tiltAngle: tiltAngle,
      bubbleSeed: 3,
      progress: p,
      drawShadow: tiltProgress < 0.25,
      glowColor: const Color(0xFFFD4FD7),
    );
  }

  void _drawPourStream(
    Canvas canvas, {
    required Offset start,
    required Offset mouth,
    required Offset end,
    required double alpha,
    required double scale,
    required double progress,
  }) {
    final control = Offset((start.dx + mouth.dx) * 0.5 - 8 * scale, start.dy - 6 * scale);
    final streamPath = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, mouth.dx, mouth.dy)
      ..lineTo(end.dx, end.dy);

    // Outer neon-magenta glow
    canvas.drawPath(
      streamPath,
      Paint()
        ..color = const Color(0xFFFD4FD7).withValues(alpha: alpha * 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.5 * scale
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Solid rich liquid stream
    canvas.drawPath(
      streamPath,
      Paint()
        ..color = const Color(0xFFFC15B5).withValues(alpha: alpha * 0.96)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.6 * scale
        ..strokeCap = StrokeCap.round,
    );

    // Crisp white specular core
    canvas.drawPath(
      streamPath,
      Paint()
        ..color = const Color(0xFFFFD0F4).withValues(alpha: alpha * 0.90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9 * scale
        ..strokeCap = StrokeCap.round,
    );

    // Falling stream droplets
    for (var i = 0; i < 4; i++) {
      final t = (progress * 12.0 + i * 0.25) % 1.0;
      final p1 = Offset.lerp(start, control, t)!;
      final p2 = Offset.lerp(control, mouth, t)!;
      final dropPos = Offset.lerp(p1, p2, t)!;
      canvas.drawCircle(
        dropPos,
        (1.8 + (i % 2) * 0.7) * scale,
        Paint()..color = const Color(0xFFFFA8F0).withValues(alpha: alpha * 0.92),
      );
    }

    // Impact splash crown droplets inside receiving bottle
    for (var i = 0; i < 4; i++) {
      final splashT = (progress * 14.0 + i * 0.25) % 1.0;
      final angle = -pi * 0.85 + (i / 3.0) * pi * 0.7;
      final dist = splashT * 11.0 * scale;
      final sx = end.dx + cos(angle) * dist;
      final sy = end.dy + sin(angle) * dist + splashT * splashT * 6.0 * scale;
      canvas.drawCircle(
        Offset(sx, sy),
        (2.0 * (1.0 - splashT * 0.6)) * scale,
        Paint()..color = const Color(0xFFFF8CE8).withValues(alpha: alpha * (1.0 - splashT) * 0.95),
      );
    }
  }

  void _drawGlassBottle(
    Canvas canvas, {
    required Offset baseCenter,
    required double width,
    required double height,
    required List<(Color, double)> layers,
    required double wavePhase,
    required double tiltAngle,
    required int bubbleSeed,
    required double progress,
    required Color glowColor,
    bool drawShadow = true,
    bool isReceivingRipple = false,
  }) {
    // Contact shadow + colorful liquid bounce glow on wooden stage
    if (drawShadow) {
      canvas.drawOval(
        Rect.fromCenter(
          center: baseCenter + const Offset(0, 3),
          width: width * 0.96,
          height: width * 0.26,
        ),
        Paint()
          ..color = const Color(0xFF4A1800).withValues(alpha: 0.36)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: baseCenter + const Offset(0, 1),
          width: width * 0.72,
          height: width * 0.18,
        ),
        Paint()
          ..color = glowColor.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }

    canvas.save();
    canvas.translate(baseCenter.dx, baseCenter.dy - height * 0.5);
    canvas.rotate(tiltAngle);
    canvas.translate(-width * 0.5, -height * 0.5);

    final neckW = width * 0.44;
    final neckLeft = (width - neckW) * 0.5;
    final neckRight = neckLeft + neckW;
    final neckH = height * 0.14;
    final shoulderH = height * 0.13;
    final bodyTop = neckH + shoulderH;
    final rBottom = width * 0.28;

    final bottlePath = Path()
      ..moveTo(neckLeft, 0)
      ..lineTo(neckRight, 0)
      ..lineTo(neckRight, neckH)
      ..cubicTo(neckRight, neckH + shoulderH * 0.45, width, neckH + shoulderH * 0.5, width, bodyTop)
      ..lineTo(width, height - rBottom)
      ..quadraticBezierTo(width, height, width - rBottom, height)
      ..lineTo(rBottom, height)
      ..quadraticBezierTo(0, height, 0, height - rBottom)
      ..lineTo(0, bodyTop)
      ..cubicTo(0, neckH + shoulderH * 0.5, neckLeft, neckH + shoulderH * 0.45, neckLeft, neckH)
      ..close();

    // Soft glass interior backdrop
    canvas.drawPath(
      bottlePath,
      Paint()..color = Colors.white.withValues(alpha: 0.17),
    );

    // Clip to interior for liquid layers, bubbles & glass reflections
    canvas.save();
    canvas.clipPath(bottlePath);

    final usableH = height - bodyTop - 5;
    final slotH = usableH / 3.7;
    var currentBottom = height - 3;

    for (var i = 0; i < layers.length; i++) {
      final (color, ratio) = layers[i];
      final layerH = slotH * ratio;
      final layerTop = currentBottom - layerH;
      final isTop = i == layers.length - 1;
      final amp = isTop ? (isReceivingRipple ? 3.2 : 1.7) : 0.9;

      final liquidPath = Path()..moveTo(-10, currentBottom + 6);
      liquidPath.lineTo(-10, layerTop);
      for (double x = -10; x <= width + 10; x += 5) {
        final waveY = layerTop + sin((x / width) * pi * 2 + wavePhase + i) * amp;
        liquidPath.lineTo(x, waveY);
      }
      liquidPath
        ..lineTo(width + 10, currentBottom + 6)
        ..close();

      canvas.drawPath(
        liquidPath,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Color.lerp(color, Colors.white, 0.26)!,
              color,
              Color.lerp(color, Colors.black, 0.22)!,
            ],
            stops: const [0.0, 0.52, 1.0],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ).createShader(Rect.fromLTWH(0, layerTop, width, layerH)),
      );

      // Meniscus top surface highlight
      if (isTop) {
        final meniscusPath = Path();
        for (double x = 0; x <= width; x += 4) {
          final wy = layerTop + sin((x / width) * pi * 2 + wavePhase + i) * amp;
          if (x == 0) {
            meniscusPath.moveTo(x, wy);
          } else {
            meniscusPath.lineTo(x, wy);
          }
        }
        canvas.drawPath(
          meniscusPath,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.62)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }

      currentBottom = layerTop + 1;
    }

    // Gentle low-opacity micro-bubbles inside filled liquid
    for (final mb in bottleBubbles) {
      if (mb.seed != bubbleSeed) continue;
      final yNorm = (mb.startY - progress * mb.speed) % 1.0;
      final by = currentBottom + (height - currentBottom) * yNorm;
      final bx = width * (0.22 + mb.x * 0.56);
      canvas.drawCircle(
        Offset(bx, by),
        mb.radius * (width / 46.0),
        Paint()..color = Colors.white.withValues(alpha: 0.24),
      );
    }

    // Thick glass base refraction crescent
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(width * 0.14, height - 6.5, width * 0.72, 4.2),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    // Left vertical specular highlight streak
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(width * 0.13, bodyTop + 4, width * 0.13, height - bodyTop - 16),
        Radius.circular(width * 0.06),
      ),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.54),
            Colors.white.withValues(alpha: 0.08),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, bodyTop, width, height - bodyTop)),
    );

    // Subtle right rim glass highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(width * 0.82, bodyTop + 8, width * 0.06, height - bodyTop - 22),
        Radius.circular(width * 0.03),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );

    canvas.restore();

    // Outer glass rim border & flared lip
    canvas.drawPath(
      bottlePath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9,
    );

    final lipRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(neckLeft - 3.5, -2, neckW + 7, 6.5),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(
      lipRect,
      Paint()..color = Colors.white.withValues(alpha: 0.34),
    );
    canvas.drawRRect(
      lipRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7,
    );

    canvas.restore();
  }

  void _drawAmbientSparkles(
    Canvas canvas,
    double w,
    double h,
    double p,
    double twoPi,
    _SkyThemePalette palette,
  ) {
    final isEveningOrNight =
        phase == HomeTimeOfDayPhase.night || phase == HomeTimeOfDayPhase.evening;
    for (final sp in sparkles) {
      final x = sp.x * w + sin(p * twoPi * 2.0 + sp.phase) * 10.0;
      final y = ((sp.y - p * sp.speed) % 0.65) * h + h * 0.08;
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(p * twoPi * 6.0 + sp.phase));
      if (isEveningOrNight) {
        // Warm firefly ambient glow in evening & night
        canvas.drawCircle(
          Offset(x, y),
          sp.radius * 2.1 * twinkle,
          Paint()
            ..color = palette.sparkleColor.withValues(alpha: 0.24 * twinkle)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
      _drawFourPointSparkle(
        canvas,
        center: Offset(x, y),
        radius: sp.radius * twinkle,
        color: palette.sparkleColor.withValues(alpha: (isEveningOrNight ? 0.85 : 0.65) * twinkle),
      );
    }
  }

  void _drawFourPointSparkle(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    if (radius <= 0.4) return;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _AnimatedHomeScenePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.phase != phase;
  }
}

class _SkyBubble {
  final double x;
  final double startY;
  final double radius;
  final double speed;
  final double alpha;
  final double phase;

  const _SkyBubble({
    required this.x,
    required this.startY,
    required this.radius,
    required this.speed,
    required this.alpha,
    required this.phase,
  });

  factory _SkyBubble.random(Random rng) {
    return _SkyBubble(
      x: rng.nextDouble(),
      startY: rng.nextDouble(),
      radius: 2.2 + rng.nextDouble() * 4.5,
      speed: 0.6 + rng.nextDouble() * 1.1,
      alpha: 0.45 + rng.nextDouble() * 0.45,
      phase: rng.nextDouble() * pi * 2,
    );
  }
}

class _BottleMicroBubble {
  final int seed;
  final double x;
  final double startY;
  final double radius;
  final double speed;

  const _BottleMicroBubble({
    required this.seed,
    required this.x,
    required this.startY,
    required this.radius,
    required this.speed,
  });

  factory _BottleMicroBubble.random(Random rng) {
    return _BottleMicroBubble(
      seed: rng.nextInt(4),
      x: rng.nextDouble(),
      startY: rng.nextDouble(),
      radius: 1.1 + rng.nextDouble() * 1.3,
      speed: 1.5 + rng.nextDouble() * 2.0,
    );
  }
}

class _AmbientSparkle {
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double phase;

  const _AmbientSparkle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.phase,
  });

  factory _AmbientSparkle.random(Random rng) {
    return _AmbientSparkle(
      x: 0.08 + rng.nextDouble() * 0.84,
      y: rng.nextDouble() * 0.65,
      radius: 2.4 + rng.nextDouble() * 3.0,
      speed: 0.15 + rng.nextDouble() * 0.25,
      phase: rng.nextDouble() * pi * 2,
    );
  }
}

class _NightStar {
  final double x;
  final double y;
  final double radius;
  final double phase;
  final bool isFourPoint;

  const _NightStar({
    required this.x,
    required this.y,
    required this.radius,
    required this.phase,
    required this.isFourPoint,
  });

  factory _NightStar.random(Random rng) {
    return _NightStar(
      x: 0.04 + rng.nextDouble() * 0.92,
      y: 0.04 + rng.nextDouble() * 0.92,
      radius: 0.9 + rng.nextDouble() * 1.5,
      phase: rng.nextDouble() * pi * 2,
      isFourPoint: rng.nextDouble() < 0.22,
    );
  }
}

class _SkyThemePalette {
  final List<Color> skyColors;
  final Color haloColor;
  final double haloAlpha;
  final Color haloSecondaryColor;
  final List<Color> poolColors;
  final Color poolRippleColor;
  final List<Color> woodDeckColors;
  final Color woodHighlightColor;
  final List<Color> woodApronColors;
  final Color woodBevelColor;
  final Color beamColor;
  final Color beamSecondaryColor;
  final double beamAlphaScale;
  final Color cloudTopColor;
  final Color cloudBottomColor;
  final double cloudAlphaScale;
  final Color foliageTopDark;
  final Color foliageTopMid;
  final Color foliageTopLight;
  final Color foliageBotDark;
  final Color foliageBotMid;
  final Color foliageBotLight;
  final Color sparkleColor;

  const _SkyThemePalette({
    required this.skyColors,
    required this.haloColor,
    required this.haloAlpha,
    required this.haloSecondaryColor,
    required this.poolColors,
    required this.poolRippleColor,
    required this.woodDeckColors,
    required this.woodHighlightColor,
    required this.woodApronColors,
    required this.woodBevelColor,
    required this.beamColor,
    required this.beamSecondaryColor,
    required this.beamAlphaScale,
    required this.cloudTopColor,
    required this.cloudBottomColor,
    required this.cloudAlphaScale,
    required this.foliageTopDark,
    required this.foliageTopMid,
    required this.foliageTopLight,
    required this.foliageBotDark,
    required this.foliageBotMid,
    required this.foliageBotLight,
    required this.sparkleColor,
  });

  factory _SkyThemePalette.forPhase(HomeTimeOfDayPhase phase) {
    switch (phase) {
      case HomeTimeOfDayPhase.morning:
        return const _SkyThemePalette(
          skyColors: [
            Color(0xFF0A66C2),
            Color(0xFF39A9E6),
            Color(0xFFFFC196),
            Color(0xFFFFE1A8),
          ],
          haloColor: Color(0xFFFFF3C4),
          haloAlpha: 0.48,
          haloSecondaryColor: Color(0xFFFFB27D),
          poolColors: [
            Color(0xFF1CC5DE),
            Color(0xFF0FA1E8),
            Color(0xFF0867BA),
            Color(0xFF043B7C),
          ],
          poolRippleColor: Color(0xFFFFF0C2),
          woodDeckColors: [
            Color(0xFFE5862A),
            Color(0xFFC25C10),
            Color(0xFF933C04),
          ],
          woodHighlightColor: Color(0xFFFFE09E),
          woodApronColors: [Color(0xFFAE4B08), Color(0xFF6B2A02)],
          woodBevelColor: Color(0xFFFFD898),
          beamColor: Color(0xFFFFF2C6),
          beamSecondaryColor: Color(0xFFFFBE85),
          beamAlphaScale: 1.05,
          cloudTopColor: Color(0xFFFFFAF2),
          cloudBottomColor: Color(0xFFFFD7BD),
          cloudAlphaScale: 0.94,
          foliageTopDark: Color(0xFF0D4E06),
          foliageTopMid: Color(0xFF2B8D17),
          foliageTopLight: Color(0xFF7BE048),
          foliageBotDark: Color(0xFF083903),
          foliageBotMid: Color(0xFF1F740E),
          foliageBotLight: Color(0xFF5DC436),
          sparkleColor: Color(0xFFFFF4C2),
        );

      case HomeTimeOfDayPhase.afternoon:
        return const _SkyThemePalette(
          skyColors: [
            Color(0xFF005EDB),
            Color(0xFF08A2F7),
            Color(0xFF3BD5FE),
            Color(0xFFA0F4FF),
          ],
          haloColor: Color(0xFFFFFFFF),
          haloAlpha: 0.42,
          haloSecondaryColor: Color(0xFF72EAFF),
          poolColors: [
            Color(0xFF28D6EE),
            Color(0xFF0FA7F4),
            Color(0xFF066BCB),
            Color(0xFF033B87),
          ],
          poolRippleColor: Color(0xFFA8F7FF),
          woodDeckColors: [
            Color(0xFFDD7E22),
            Color(0xFFB9540B),
            Color(0xFF8C3602),
          ],
          woodHighlightColor: Color(0xFFFFD586),
          woodApronColors: [Color(0xFFA84706), Color(0xFF662701)],
          woodBevelColor: Color(0xFFFFCF80),
          beamColor: Color(0xFFFFFFFF),
          beamSecondaryColor: Color(0xFFA4F5FF),
          beamAlphaScale: 1.0,
          cloudTopColor: Color(0xFFFFFFFF),
          cloudBottomColor: Color(0xFFD9F7FF),
          cloudAlphaScale: 1.0,
          foliageTopDark: Color(0xFF0B4804),
          foliageTopMid: Color(0xFF278212),
          foliageTopLight: Color(0xFF72D943),
          foliageBotDark: Color(0xFF073602),
          foliageBotMid: Color(0xFF1D6E0B),
          foliageBotLight: Color(0xFF56BD31),
          sparkleColor: Color(0xFFFFFFFF),
        );

      case HomeTimeOfDayPhase.evening:
        return const _SkyThemePalette(
          skyColors: [
            Color(0xFF1F1C58),
            Color(0xFF7B2869),
            Color(0xFFD9565A),
            Color(0xFFFFA959),
          ],
          haloColor: Color(0xFFFFD180),
          haloAlpha: 0.46,
          haloSecondaryColor: Color(0xFFFF5E7E),
          poolColors: [
            Color(0xFF6E4380),
            Color(0xFF3C3276),
            Color(0xFF1B2358),
            Color(0xFF0C1236),
          ],
          poolRippleColor: Color(0xFFFFA88A),
          woodDeckColors: [
            Color(0xFFB35723),
            Color(0xFF8A3711),
            Color(0xFF5D2106),
          ],
          woodHighlightColor: Color(0xFFFFAD73),
          woodApronColors: [Color(0xFF732C0C), Color(0xFF421603)],
          woodBevelColor: Color(0xFFFF9E73),
          beamColor: Color(0xFFFFC580),
          beamSecondaryColor: Color(0xFFFF758C),
          beamAlphaScale: 0.72,
          cloudTopColor: Color(0xFFFFD8C8),
          cloudBottomColor: Color(0xFFCF798B),
          cloudAlphaScale: 0.78,
          foliageTopDark: Color(0xFF0A2E1A),
          foliageTopMid: Color(0xFF1B572A),
          foliageTopLight: Color(0xFF4F9342),
          foliageBotDark: Color(0xFF061E11),
          foliageBotMid: Color(0xFF144220),
          foliageBotLight: Color(0xFF3A7533),
          sparkleColor: Color(0xFFFFDA75),
        );

      case HomeTimeOfDayPhase.night:
        return const _SkyThemePalette(
          skyColors: [
            Color(0xFF04091E),
            Color(0xFF091B45),
            Color(0xFF12346C),
            Color(0xFF1E4E8E),
          ],
          haloColor: Color(0xFF85C4FF),
          haloAlpha: 0.28,
          haloSecondaryColor: Color(0xFF3E6FD4),
          poolColors: [
            Color(0xFF113F76),
            Color(0xFF0B2A57),
            Color(0xFF061A3A),
            Color(0xFF030D24),
          ],
          poolRippleColor: Color(0xFF8FD4FF),
          woodDeckColors: [
            Color(0xFF6B3E26),
            Color(0xFF4D2A18),
            Color(0xFF331B0E),
          ],
          woodHighlightColor: Color(0xFF8AB9E6),
          woodApronColors: [Color(0xFF422313), Color(0xFF241108)],
          woodBevelColor: Color(0xFF9AC7F2),
          beamColor: Color(0xFFBAE2FF),
          beamSecondaryColor: Color(0xFF629DE8),
          beamAlphaScale: 0.45,
          cloudTopColor: Color(0xFF7CA4D9),
          cloudBottomColor: Color(0xFF39588A),
          cloudAlphaScale: 0.44,
          foliageTopDark: Color(0xFF031C14),
          foliageTopMid: Color(0xFF0C3B29),
          foliageTopLight: Color(0xFF256D4C),
          foliageBotDark: Color(0xFF02140E),
          foliageBotMid: Color(0xFF092C1F),
          foliageBotLight: Color(0xFF1C563D),
          sparkleColor: Color(0xFFFFE57F),
        );
    }
  }
}

class _CachedTitleRecord {
  final ui.Picture picture;
  final double scale;
  final Size waterSize;
  final Size bottleSize;

  _CachedTitleRecord({
    required this.picture,
    required this.scale,
    required this.waterSize,
    required this.bottleSize,
  });
}

/// Records the static 3D title emblem (glow, AIS pill, shadows, extrusions,
/// borders, gradient fills) once per `titleScale` into a [ui.Picture] so
/// per-frame animations only replay the picture instead of calling
/// `TextPainter.layout()` 15 times every frame.
class _TitlePictureCache {
  _CachedTitleRecord? _cached;

  _CachedTitleRecord getOrBuild(double titleScale) {
    final existing = _cached;
    if (existing != null && (existing.scale - titleScale).abs() < 0.0005) {
      return existing;
    }
    existing?.picture.dispose();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // 1. Soft sunlit cloud-glow behind the floating logo (no boxy frame)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, 2 * titleScale),
        width: 278 * titleScale,
        height: 128 * titleScale,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.44),
            const Color(0xFF7BEFFF).withValues(alpha: 0.20),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(
          Rect.fromCenter(
            center: Offset(0, 2 * titleScale),
            width: 278 * titleScale,
            height: 128 * titleScale,
          ),
        ),
    );

    final waterSize = _recordStyledText(
      canvas,
      text: 'WATER',
      center: Offset(0, -6 * titleScale),
      fontSize: 38 * titleScale,
      letterSpacing: 2.2 * titleScale,
      strokeWidth: 7.8 * titleScale,
      topColor: const Color(0xFFFFFFFF),
      midColor: const Color(0xFFCFF9FF),
      bottomColor: const Color(0xFF3FDFFF),
      extrudeDepth: 4.5 * titleScale,
      titleScale: titleScale,
    );

    final bottleSize = _recordStyledText(
      canvas,
      text: 'BOTTLE',
      center: Offset(0, 28 * titleScale),
      fontSize: 32 * titleScale,
      letterSpacing: 2.0 * titleScale,
      strokeWidth: 7.0 * titleScale,
      topColor: const Color(0xFFFFFCE0),
      midColor: const Color(0xFFFFD84D),
      bottomColor: const Color(0xFFFF9500),
      extrudeDepth: 4.2 * titleScale,
      titleScale: titleScale,
    );

    // 2. Elevated jewel-glass "AIS" crest cleanly above WATER (zero overlap)
    final pillCenter = Offset(0, -47 * titleScale);
    final pillRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: pillCenter,
        width: 84 * titleScale,
        height: 22 * titleScale,
      ),
      Radius.circular(12 * titleScale),
    );

    // Soft cyan outer aura + crisp drop shadow
    canvas.drawRRect(
      pillRect.inflate(1.5 * titleScale),
      Paint()
        ..color = const Color(0xFF47E5FF).withValues(alpha: 0.32)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * titleScale),
    );
    canvas.drawRRect(
      pillRect.shift(Offset(0, 2.4 * titleScale)),
      Paint()..color = const Color(0xFF01134A).withValues(alpha: 0.55),
    );

    // Royal sapphire jewel fill
    canvas.drawRRect(
      pillRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF1EA2FF),
            Color(0xFF0952D6),
            Color(0xFF03217A),
          ],
          stops: [0.0, 0.52, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(pillRect.outerRect),
    );

    // Top-half glossy glass reflection inside the pill
    canvas.save();
    canvas.clipRRect(pillRect);
    canvas.drawRect(
      Rect.fromLTWH(
        pillRect.left,
        pillRect.top,
        pillRect.width,
        pillRect.height * 0.52,
      ),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.34),
            Colors.white.withValues(alpha: 0.04),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(pillRect.outerRect),
    );
    canvas.restore();

    // Shimmering aqua-gold gradient rim
    canvas.drawRRect(
      pillRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF9BF6FF),
            Color(0xFFFFE57F),
            Color(0xFF9BF6FF),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(pillRect.outerRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * titleScale,
    );

    // Left: glossy mini water droplet with specular dot
    final dropX = pillCenter.dx - 25 * titleScale;
    final dropY = pillCenter.dy + 0.4 * titleScale;
    final dropR = 4.0 * titleScale;
    final miniDrop = Path()
      ..moveTo(dropX, dropY - dropR * 1.45)
      ..quadraticBezierTo(
        dropX + dropR * 1.35,
        dropY + dropR * 0.2,
        dropX,
        dropY + dropR * 1.1,
      )
      ..quadraticBezierTo(
        dropX - dropR * 1.35,
        dropY + dropR * 0.2,
        dropX,
        dropY - dropR * 1.45,
      )
      ..close();
    canvas.drawPath(
      miniDrop,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFF42EAFF)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(
          Rect.fromCircle(center: Offset(dropX, dropY), radius: dropR * 1.4),
        ),
    );
    canvas.drawCircle(
      Offset(dropX - dropR * 0.28, dropY + dropR * 0.05),
      dropR * 0.28,
      Paint()..color = Colors.white,
    );

    // Right: matching 4-point golden star accent to balance the crest
    final starX = pillCenter.dx + 25.5 * titleScale;
    final starY = pillCenter.dy;
    final starR = 4.2 * titleScale;
    final starPath = Path()
      ..moveTo(starX, starY - starR)
      ..quadraticBezierTo(starX, starY, starX + starR, starY)
      ..quadraticBezierTo(starX, starY, starX, starY + starR)
      ..quadraticBezierTo(starX, starY, starX - starR, starY)
      ..quadraticBezierTo(starX, starY, starX, starY - starR)
      ..close();
    canvas.drawPath(starPath, Paint()..color = const Color(0xFFFFE57F));

    // Centered crisp "AIS" lettering
    final aisPainter = TextPainter(
      text: TextSpan(
        text: 'AIS',
        style: TextStyle(
          fontSize: 12.2 * titleScale,
          fontWeight: FontWeight.w900,
          letterSpacing: 3.0 * titleScale,
          color: Colors.white,
          height: 1.0,
          shadows: [
            Shadow(
              color: const Color(0xFF011042),
              offset: Offset(0, 1.5 * titleScale),
              blurRadius: 2.5,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    aisPainter.paint(
      canvas,
      Offset(
        pillCenter.dx - aisPainter.width / 2 + 1.2 * titleScale,
        pillCenter.dy - aisPainter.height / 2,
      ),
    );

    final record = _CachedTitleRecord(
      picture: recorder.endRecording(),
      scale: titleScale,
      waterSize: waterSize,
      bottleSize: bottleSize,
    );
    _cached = record;
    return record;
  }

  static Size _recordStyledText(
    Canvas canvas, {
    required String text,
    required Offset center,
    required double fontSize,
    required double letterSpacing,
    required double strokeWidth,
    required Color topColor,
    required Color midColor,
    required Color bottomColor,
    required double extrudeDepth,
    required double titleScale,
  }) {
    final baseStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      letterSpacing: letterSpacing,
      height: 1.0,
    );

    final measurePainter = TextPainter(
      text: TextSpan(text: text, style: baseStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    final textW = measurePainter.width;
    final textH = measurePainter.height;
    final topLeft = Offset(center.dx - textW / 2, center.dy - textH / 2);

    canvas.save();
    canvas.translate(topLeft.dx, topLeft.dy);

    final shadowPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: baseStyle.copyWith(
          foreground: Paint()
            ..color = const Color(0xFF010B38).withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth + 3.0 * titleScale
            ..strokeJoin = StrokeJoin.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    shadowPainter.paint(canvas, Offset(0, extrudeDepth + 2.5 * titleScale));

    final extrudePainter = TextPainter(
      text: TextSpan(
        text: text,
        style: baseStyle.copyWith(
          foreground: Paint()
            ..color = const Color(0xFF021159)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth + 0.8 * titleScale
            ..strokeJoin = StrokeJoin.round,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    const steps = 4;
    for (var s = steps; s >= 1; s--) {
      final dy = extrudeDepth * (s / steps);
      extrudePainter.paint(canvas, Offset(0, dy));
    }

    final outerOutlinePainter = TextPainter(
      text: TextSpan(
        text: text,
        style: baseStyle.copyWith(
          foreground: Paint()
            ..color = const Color(0xFF031E85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeJoin = StrokeJoin.round,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    outerOutlinePainter.paint(canvas, Offset.zero);

    final innerRimPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: baseStyle.copyWith(
          foreground: Paint()
            ..color = Colors.white.withValues(alpha: 0.92)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.1 * titleScale
            ..strokeJoin = StrokeJoin.round,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    innerRimPainter.paint(canvas, Offset(0, -0.5 * titleScale));

    final localBounds = Rect.fromLTWH(0, 0, textW, textH);
    final fillPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: baseStyle.copyWith(
          foreground: Paint()
            ..shader = LinearGradient(
              colors: [topColor, midColor, bottomColor],
              stops: const [0.0, 0.52, 1.0],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(localBounds),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    fillPainter.paint(canvas, Offset.zero);

    canvas.restore();
    return Size(textW, textH);
  }

  void dispose() {
    _cached?.picture.dispose();
    _cached = null;
  }
}
