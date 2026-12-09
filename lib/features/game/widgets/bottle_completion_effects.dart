import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'bottle_shape_geometry.dart';

/// Single sparkle particle for bottle completion explosion
class BottleSparkleParticle {
  final double startX;
  final double startY;
  final double targetVx;
  final double targetVy;
  final double size;
  final double rotation;
  final double rotationSpeed;
  final Color color;
  final int shapeType; // 0: 4-point star, 1: diamond glint, 2: glowing orb
  final double delay; // 0.0 to 0.3 offset

  BottleSparkleParticle({
    required this.startX,
    required this.startY,
    required this.targetVx,
    required this.targetVy,
    required this.size,
    required this.rotation,
    required this.rotationSpeed,
    required this.color,
    required this.shapeType,
    this.delay = 0.0,
  });
}

/// Helper generating high-energy burst sparkles around bottle
class BottleSparklesHelper {
  static List<BottleSparkleParticle> generateBurstParticles(
    int? colorId,
    Size bottleSize, {
    String effectStyle = 'classic',
  }) {
    final rand = Random();
    final particles = <BottleSparkleParticle>[];

    final palette = colorId != null ? AppColors.getLiquidPalette(colorId) : null;
    final List<Color> colorOptions;
    switch (effectStyle) {
      case 'prism':
        colorOptions = const [
          Color(0xFFFF5252),
          Color(0xFFFFAB40),
          Color(0xFFFFEE58),
          Color(0xFF69F0AE),
          Color(0xFF40C4FF),
          Color(0xFFE040FB),
          Colors.white,
        ];
        break;
      case 'golden':
        colorOptions = const [
          Color(0xFFFFD700),
          Color(0xFFFFF59D),
          Color(0xFFFFB300),
          Color(0xFFFFE082),
          Colors.white,
        ];
        break;
      case 'plasma':
        colorOptions = const [
          Color(0xFF00E5FF),
          Color(0xFF00FFCC),
          Color(0xFF7C4DFF),
          Color(0xFFE040FB),
          Colors.white,
        ];
        break;
      case 'confetti':
        colorOptions = const [
          Color(0xFFFF4081),
          Color(0xFFFFD740),
          Color(0xFF00E676),
          Color(0xFF00E5FF),
          Color(0xFFFF6E40),
          Color(0xFF7C4DFF),
          Colors.white,
        ];
        break;
      case 'classic':
      default:
        colorOptions = [
          const Color(0xFFFFD700),
          const Color(0xFFFFF176),
          const Color(0xFFFFFFFF),
          if (palette != null) palette.highlight,
          if (palette != null) palette.base,
          const Color(0xFF00E5FF),
          const Color(0xFFFF4081),
        ];
        break;
    }

    final count = effectStyle == 'classic' ? 24 : 30;
    final centerX = bottleSize.width * 0.5;
    final neckY = bottleSize.height * 0.12;

    for (var i = 0; i < count; i++) {
      final angle = (i / count) * 2 * pi + (rand.nextDouble() - 0.5) * 0.4;
      final speed = 35.0 + rand.nextDouble() * 58.0;
      final vx = cos(angle) * speed;
      final vy = sin(angle) * speed - 20.0;

      final startY = neckY + rand.nextDouble() * (bottleSize.height * 0.4);
      final startX = centerX + (rand.nextDouble() - 0.5) * (bottleSize.width * 0.5);

      particles.add(BottleSparkleParticle(
        startX: startX,
        startY: startY,
        targetVx: vx,
        targetVy: vy,
        size: 7.0 + rand.nextDouble() * 9.0,
        rotation: rand.nextDouble() * 2 * pi,
        rotationSpeed: (rand.nextDouble() - 0.5) * 12.0,
        color: colorOptions[rand.nextInt(colorOptions.length)],
        shapeType: i % 3,
        delay: (rand.nextDouble() * 0.12),
      ));
    }

    return particles;
  }
}

/// Custom painter rendering animated bottle cap, sparkle burst, and ambient magical stars
class BottleCompletionPainter extends CustomPainter {
  final String skinType;
  final String shapeType;
  final bool isTallMulticolor;
  final String effectStyle;
  final double capProgress; // 0.0 (hidden above) -> 1.0 (firmly capped)
  final double burstProgress; // 0.0 -> 1.0 (sparkle explosion)
  final double ambientPhase; // Looping 0.0 -> 2*PI for gentle continuous twinkling
  final List<BottleSparkleParticle> burstParticles;
  final int? liquidColorId;

  BottleCompletionPainter({
    required this.skinType,
    this.shapeType = 'classic',
    this.isTallMulticolor = false,
    this.effectStyle = 'classic',
    required this.capProgress,
    required this.burstProgress,
    required this.ambientPhase,
    required this.burstParticles,
    this.liquidColorId,
  });

  @override
  void paint(Canvas canvas, Size size) {

    // 1. Draw Sparkle Explosion Burst (behind or around bottle)
    if (burstProgress > 0.0 && burstProgress < 1.0) {
      _drawBurstSparkles(canvas, size);
      _drawShockwaveRing(canvas, size);
    }

    // 2. Draw Ambient Magical Stars on completed bottle
    if (capProgress >= 0.8) {
      _drawAmbientSparkles(canvas, size);
    }

    // 3. Draw Animated Cap / Cork on top of the bottle neck
    if (capProgress > 0.0) {
      _drawAnimatedCap(canvas, size);
    }
  }

  void _drawAnimatedCap(Canvas canvas, Size size) {
    final w = size.width;
    final shapeSpec = BottleShapeGeometry.build(
      size: size,
      shapeType: shapeType,
      isTallMulticolor: isTallMulticolor,
    );
    final neckWidth = shapeSpec.neckWidth;
    final lipWidth = shapeSpec.lipWidth - 1.0;

    // Cap dimensions
    final capHeadWidth = lipWidth + 4.0;
    final capHeadHeight = 13.0;
    final capPlugWidth = neckWidth - 4.0;
    final capPlugHeight = 7.0;

    // Cap vertical motion: falls from y = -45 with bounce/settle to y = -10
    // When capProgress = 1.0, cap head sits perfectly on top rim (y = -10 to +3)
    final startY = -48.0;
    final targetY = -9.0;
    final currentY = startY + (targetY - startY) * capProgress;

    // Subtle squash & stretch bounce upon landing
    double scaleX = 1.0;
    double scaleY = 1.0;
    if (capProgress > 0.7 && capProgress < 1.0) {
      final bounceT = (capProgress - 0.7) / 0.3;
      scaleX = 1.0 + sin(bounceT * pi) * 0.14;
      scaleY = 1.0 - sin(bounceT * pi) * 0.12;
    }

    final capOpacity = (capProgress * 2.5).clamp(0.0, 1.0);

    canvas.save();
    canvas.translate(w / 2, currentY + capHeadHeight / 2);
    canvas.scale(scaleX, scaleY);
    canvas.translate(-w / 2, -(currentY + capHeadHeight / 2));

    // Cap Plug (inserted into bottle neck)
    final plugRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        (w - capPlugWidth) / 2,
        currentY + capHeadHeight - 2,
        capPlugWidth,
        capPlugHeight,
      ),
      const Radius.circular(2.5),
    );

    // Cap Head (cork / metallic lid)
    final headRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        (w - capHeadWidth) / 2,
        currentY,
        capHeadWidth,
        capHeadHeight,
      ),
      const Radius.circular(4.5),
    );

    _paintCapBasedOnSkin(canvas, headRect, plugRect, capOpacity);

    canvas.restore();
  }

  void _paintCapBasedOnSkin(
    Canvas canvas,
    RRect headRect,
    RRect plugRect,
    double opacity,
  ) {
    Paint plugPaint = Paint();
    Paint headPaint = Paint();
    Paint strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final alpha255 = (opacity * 255).toInt().clamp(0, 255);

    if (skinType == 'gold') {
      // Polished 24K Gold Crown Cap
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFFFFF176).withAlpha(alpha255),
          const Color(0xFFFFD54F).withAlpha(alpha255),
          const Color(0xFFFF8F00).withAlpha(alpha255),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(headRect.outerRect);

      plugPaint.color = const Color(0xFFB8860B).withAlpha(alpha255);
      strokePaint.color = const Color(0xFFFFF9C4).withAlpha(alpha255);

      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

      // Gold center jewel / gem
      final gemPaint = Paint()..color = const Color(0xFFE91E63).withAlpha(alpha255);
      canvas.drawCircle(headRect.center, 3.2, gemPaint);
      final gemShine = Paint()..color = Colors.white.withAlpha((alpha255 * 0.8).toInt());
      canvas.drawCircle(headRect.center - const Offset(1, 1), 1.0, gemShine);

    } else if (skinType == 'neon') {
      // Cyber Dark Titanium + Neon Cyan Ring Cap
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFF263238).withAlpha(alpha255),
          const Color(0xFF102027).withAlpha(alpha255),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(headRect.outerRect);

      plugPaint.color = const Color(0xFF004D40).withAlpha(alpha255);
      strokePaint.color = AppColors.primaryCyan.withAlpha(alpha255);

      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

      // Neon glowing line through center
      final neonLinePaint = Paint()
        ..color = AppColors.primaryCyan.withAlpha(alpha255)
        ..strokeWidth = 2.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawLine(
        Offset(headRect.left + 4, headRect.center.dy),
        Offset(headRect.right - 4, headRect.center.dy),
        neonLinePaint,
      );

    } else if (skinType == 'crystal') {
      // Prismatic Crystal Gem Cap
      headPaint.shader = LinearGradient(
        colors: [
          Colors.white.withAlpha(alpha255),
          const Color(0xFFB2EBF2).withAlpha(alpha255),
          const Color(0xFF00ACC1).withAlpha(alpha255),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(headRect.outerRect);

      plugPaint.color = const Color(0xFF00838F).withAlpha((alpha255 * 0.7).toInt());
      strokePaint.color = Colors.white.withAlpha(alpha255);

      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

      // Crystal facet highlight lines
      final facetPaint = Paint()
        ..color = Colors.white.withAlpha((alpha255 * 0.6).toInt())
        ..strokeWidth = 1.0;
      canvas.drawLine(
        Offset(headRect.left, headRect.top),
        Offset(headRect.right, headRect.bottom),
        facetPaint,
      );
      canvas.drawLine(
        Offset(headRect.right, headRect.top),
        Offset(headRect.left, headRect.bottom),
        facetPaint,
      );

    } else if (skinType == 'dark') {
      // Obsidian Matte Cap with Chrome Rim
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFF455A64).withAlpha(alpha255),
          const Color(0xFF212121).withAlpha(alpha255),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(headRect.outerRect);

      plugPaint.color = const Color(0xFF1C1C1C).withAlpha(alpha255);
      strokePaint.color = const Color(0xFFCFD8DC).withAlpha(alpha255);

      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

    } else if (skinType == 'diamond') {
      // Diamond Prism Crown Cap
      headPaint.shader = LinearGradient(
        colors: [
          Colors.white.withAlpha(alpha255),
          const Color(0xFFB2FEFA).withAlpha(alpha255),
          const Color(0xFF00B8D4).withAlpha(alpha255),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(headRect.outerRect);
      plugPaint.color = const Color(0xFF0097A7).withAlpha(alpha255);
      strokePaint.color = const Color(0xFFE0FFFF).withAlpha(alpha255);
      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

    } else if (skinType == 'galaxy') {
      // Cosmic Nebula Cap
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFFE040FB).withAlpha(alpha255),
          const Color(0xFF4A148C).withAlpha(alpha255),
          const Color(0xFF1A0B3B).withAlpha(alpha255),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(headRect.outerRect);
      plugPaint.color = const Color(0xFF311B92).withAlpha(alpha255);
      strokePaint.color = const Color(0xFFE1BEE7).withAlpha(alpha255);
      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

    } else if (skinType == 'lava') {
      // Molten Magma Core Cap
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFFFFAB40).withAlpha(alpha255),
          const Color(0xFFFF5722).withAlpha(alpha255),
          const Color(0xFF4E1609).withAlpha(alpha255),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(headRect.outerRect);
      plugPaint.color = const Color(0xFFBF360C).withAlpha(alpha255);
      strokePaint.color = const Color(0xFFFFCC80).withAlpha(alpha255);
      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

    } else if (skinType == 'emerald') {
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFF6EE7B7).withAlpha(alpha255),
          const Color(0xFF059669).withAlpha(alpha255),
          const Color(0xFF064E3B).withAlpha(alpha255),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(headRect.outerRect);
      plugPaint.color = const Color(0xFF047857).withAlpha(alpha255);
      strokePaint.color = const Color(0xFFFBBF24).withAlpha(alpha255);
      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

    } else if (skinType == 'aurora') {
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFF84FFFF).withAlpha(alpha255),
          const Color(0xFF69F0AE).withAlpha(alpha255),
          const Color(0xFFB388FF).withAlpha(alpha255),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(headRect.outerRect);
      plugPaint.color = const Color(0xFF00838F).withAlpha(alpha255);
      strokePaint.color = const Color(0xFFE0FFFF).withAlpha(alpha255);
      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

    } else if (skinType == 'roseGold') {
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFFFFEBEE).withAlpha(alpha255),
          const Color(0xFFF48FB1).withAlpha(alpha255),
          const Color(0xFFC2185B).withAlpha(alpha255),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(headRect.outerRect);
      plugPaint.color = const Color(0xFFAD1457).withAlpha(alpha255);
      strokePaint.color = const Color(0xFFFFCDD2).withAlpha(alpha255);
      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

    } else if (skinType == 'cyber') {
      // Cyber Core Holographic Cap
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFF00FFCC).withAlpha(alpha255),
          const Color(0xFF1A237E).withAlpha(alpha255),
          const Color(0xFFFF4081).withAlpha(alpha255),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(headRect.outerRect);
      plugPaint.color = const Color(0xFF004D40).withAlpha(alpha255);
      strokePaint.color = const Color(0xFF00FFCC).withAlpha(alpha255);
      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

    } else {
      // Default: Premium Natural Oak Cork with Golden Seal Ring
      headPaint.shader = LinearGradient(
        colors: [
          const Color(0xFFE0B589).withAlpha(alpha255),
          const Color(0xFFBA8250).withAlpha(alpha255),
          const Color(0xFF8D5B2F).withAlpha(alpha255),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(headRect.outerRect);

      plugPaint.shader = LinearGradient(
        colors: [
          const Color(0xFFBA8250).withAlpha(alpha255),
          const Color(0xFF7A4820).withAlpha(alpha255),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(plugRect.outerRect);

      strokePaint.color = const Color(0xFF5D3817).withAlpha(alpha255);

      canvas.drawRRect(plugRect, plugPaint);
      canvas.drawRRect(headRect, headPaint);
      canvas.drawRRect(headRect, strokePaint);

      // Gold seal band across cork bottom
      final goldBandRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          headRect.left + 1,
          headRect.bottom - 3.5,
          headRect.width - 2,
          2.5,
        ),
        const Radius.circular(1.0),
      );
      final goldBandPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFFFE082).withAlpha(alpha255),
            const Color(0xFFFFB300).withAlpha(alpha255),
            const Color(0xFFFFE082).withAlpha(alpha255),
          ],
        ).createShader(goldBandRect.outerRect);
      canvas.drawRRect(goldBandRect, goldBandPaint);

      // Subtle horizontal cork grain lines
      final grainPaint = Paint()
        ..color = const Color(0xFF6B4226).withAlpha((alpha255 * 0.45).toInt())
        ..strokeWidth = 0.8;
      canvas.drawLine(
        Offset(headRect.left + 3, headRect.top + 4),
        Offset(headRect.right - 3, headRect.top + 4),
        grainPaint,
      );
      canvas.drawLine(
        Offset(headRect.left + 5, headRect.top + 7.5),
        Offset(headRect.right - 5, headRect.top + 7.5),
        grainPaint,
      );

      // Specular highlight gleam on top left
      final gleamPaint = Paint()
        ..color = Colors.white.withAlpha((alpha255 * 0.6).toInt())
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(headRect.left + 4, headRect.top + 2),
        Offset(headRect.left + 12, headRect.top + 2),
        gleamPaint,
      );
    }

    // Optional Royal Crown / Effect Crest on top of cap when equipped
    if (effectStyle == 'golden' || effectStyle == 'confetti') {
      final crestColor = effectStyle == 'golden'
          ? const Color(0xFFFFD700).withAlpha(alpha255)
          : const Color(0xFF00E5FF).withAlpha(alpha255);
      final crestPaint = Paint()..color = crestColor;
      final cx = headRect.center.dx;
      final topY = headRect.top;
      final crown = Path()
        ..moveTo(cx - 7, topY)
        ..lineTo(cx - 8, topY - 6)
        ..lineTo(cx - 3, topY - 2)
        ..lineTo(cx, topY - 8)
        ..lineTo(cx + 3, topY - 2)
        ..lineTo(cx + 8, topY - 6)
        ..lineTo(cx + 7, topY)
        ..close();
      canvas.drawPath(crown, crestPaint);
    }
  }

  void _drawBurstSparkles(Canvas canvas, Size size) {
    for (final p in burstParticles) {
      final adjustedProgress = (burstProgress - p.delay) / (1.0 - p.delay);
      if (adjustedProgress <= 0.0 || adjustedProgress >= 1.0) continue;

      final t = adjustedProgress;
      final curvedT = Curves.easeOutCubic.transform(t);

      final currentX = p.startX + p.targetVx * curvedT;
      final currentY = p.startY + p.targetVy * curvedT;

      final scaleFactor = (t < 0.25)
          ? (t / 0.25) * 1.3
          : (1.0 - (t - 0.25) / 0.75);

      final alpha = ((1.0 - t) * 255).toInt().clamp(0, 255);
      final currentSize = p.size * scaleFactor;

      canvas.save();
      canvas.translate(currentX, currentY);
      canvas.rotate(p.rotation + p.rotationSpeed * t);

      final particlePaint = Paint()
        ..color = p.color.withAlpha(alpha)
        ..style = PaintingStyle.fill;

      if (p.shapeType == 0) {
        _drawFourPointStar(canvas, currentSize, particlePaint);
        final corePaint = Paint()..color = Colors.white.withAlpha(alpha);
        _drawFourPointStar(canvas, currentSize * 0.45, corePaint);
      } else if (p.shapeType == 1) {
        final diamondPath = Path()
          ..moveTo(0, -currentSize)
          ..lineTo(currentSize * 0.65, 0)
          ..lineTo(0, currentSize)
          ..lineTo(-currentSize * 0.65, 0)
          ..close();
        canvas.drawPath(diamondPath, particlePaint);
      } else {
        final glowPaint = Paint()
          ..color = p.color.withAlpha((alpha * 0.5).toInt())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
        canvas.drawCircle(Offset.zero, currentSize * 1.2, glowPaint);
        canvas.drawCircle(Offset.zero, currentSize * 0.7, particlePaint);
      }

      canvas.restore();
    }
  }

  void _drawShockwaveRing(Canvas canvas, Size size) {
    if (burstProgress > 0.0 && burstProgress < 0.8) {
      final t = burstProgress / 0.8;
      final radius = 10.0 + t * 42.0;
      final alpha = ((1.0 - t) * 200).toInt().clamp(0, 255);

      final Color ringColor;
      switch (effectStyle) {
        case 'prism':
          ringColor = const Color(0xFFE040FB);
          break;
        case 'plasma':
          ringColor = const Color(0xFF00E5FF);
          break;
        case 'confetti':
          ringColor = const Color(0xFFFF4081);
          break;
        case 'golden':
        case 'classic':
        default:
          ringColor = const Color(0xFFFFD700);
          break;
      }

      final shockwavePaint = Paint()
        ..color = ringColor.withAlpha(alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.0 - t) * 3.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

      canvas.drawCircle(
        Offset(size.width / 2, size.height * 0.12),
        radius,
        shockwavePaint,
      );

      if (effectStyle != 'classic') {
        final outerPaint = Paint()
          ..color = Colors.white.withAlpha((alpha * 0.65).toInt())
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1.0 - t) * 1.8;
        canvas.drawCircle(
          Offset(size.width / 2, size.height * 0.12),
          radius * 1.28,
          outerPaint,
        );
      }
    }
  }

  void _drawAmbientSparkles(Canvas canvas, Size size) {
    final stars = [
      Offset(size.width * 0.15, size.height * 0.28),
      Offset(size.width * 0.85, size.height * 0.52),
      Offset(size.width * 0.22, size.height * 0.75),
    ];

    final List<Color> starPalette;
    switch (effectStyle) {
      case 'prism':
        starPalette = const [Color(0xFF40C4FF), Color(0xFFE040FB), Color(0xFF69F0AE)];
        break;
      case 'plasma':
        starPalette = const [Color(0xFF00E5FF), Color(0xFF7C4DFF), Color(0xFF00FFCC)];
        break;
      case 'confetti':
        starPalette = const [Color(0xFFFF4081), Color(0xFFFFD740), Color(0xFF00E5FF)];
        break;
      case 'golden':
      case 'classic':
      default:
        starPalette = const [Color(0xFFFFD700), Color(0xFFFFD700), Color(0xFFFFD700)];
        break;
    }

    for (var i = 0; i < stars.length; i++) {
      final phaseOffset = i * (2 * pi / 3);
      final intensity = (sin(ambientPhase + phaseOffset) + 1.0) / 2.0;

      if (intensity > 0.2) {
        final starSize = 4.0 + intensity * 4.5;
        final alpha = (intensity * 230).toInt().clamp(0, 255);

        canvas.save();
        canvas.translate(stars[i].dx, stars[i].dy);
        canvas.rotate((ambientPhase + phaseOffset) * 0.5);

        final starPaint = Paint()..color = starPalette[i % starPalette.length].withAlpha(alpha);
        _drawFourPointStar(canvas, starSize, starPaint);

        final whiteCenter = Paint()..color = Colors.white.withAlpha(alpha);
        _drawFourPointStar(canvas, starSize * 0.45, whiteCenter);

        canvas.restore();
      }
    }
  }

  void _drawFourPointStar(Canvas canvas, double radius, Paint paint) {
    if (radius <= 0.1) return;
    final path = Path();
    final inner = radius * 0.22;

    for (var i = 0; i < 4; i++) {
      final a = i * (pi / 2);
      final x1 = cos(a) * radius;
      final y1 = sin(a) * radius;
      final x2 = cos(a + pi / 4) * inner;
      final y2 = sin(a + pi / 4) * inner;

      if (i == 0) {
        path.moveTo(x1, y1);
      } else {
        path.lineTo(x1, y1);
      }
      path.lineTo(x2, y2);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant BottleCompletionPainter oldDelegate) {
    final hasActiveEffects = capProgress >= 0.8 || burstProgress > 0.0 || (capProgress > 0.0 && capProgress < 1.0);
    final oldHasActive = oldDelegate.capProgress >= 0.8 || oldDelegate.burstProgress > 0.0 || (oldDelegate.capProgress > 0.0 && oldDelegate.capProgress < 1.0);

    if (!hasActiveEffects && !oldHasActive) {
      return oldDelegate.skinType != skinType ||
          oldDelegate.shapeType != shapeType ||
          oldDelegate.isTallMulticolor != isTallMulticolor ||
          oldDelegate.effectStyle != effectStyle ||
          oldDelegate.liquidColorId != liquidColorId;
    }

    return oldDelegate.skinType != skinType ||
        oldDelegate.shapeType != shapeType ||
        oldDelegate.isTallMulticolor != isTallMulticolor ||
        oldDelegate.effectStyle != effectStyle ||
        oldDelegate.capProgress != capProgress ||
        oldDelegate.burstProgress != burstProgress ||
        oldDelegate.ambientPhase != ambientPhase ||
        oldDelegate.liquidColorId != liquidColorId;
  }
}
