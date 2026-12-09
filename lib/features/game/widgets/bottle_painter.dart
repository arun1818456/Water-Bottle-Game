import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/bottle.dart';
import 'bottle_shape_geometry.dart';

/// High-fidelity CustomPainter rendering water bottle, fluid layers, meniscus waves, shape, and skin styling
class BottlePainter extends CustomPainter {
  final Bottle bottle;
  final String skinType;
  final String shapeType;
  final bool isSelected;
  final bool isHintSource;
  final bool isHintTarget;
  final double wavePhase; // For liquid meniscus subtle animation
  final double tiltAngle; // in radians, negative for tilt left, positive for tilt right
  final double drainAmount; // 0.0 to N (number of layers currently drained)
  final double fillAmount; // 0.0 to N (number of layers currently filling)
  final int? fillColor; // color of incoming liquid
  final bool isColorblindMode;

  BottlePainter({
    required this.bottle,
    this.skinType = 'glass',
    this.shapeType = 'classic',
    this.isSelected = false,
    this.isHintSource = false,
    this.isHintTarget = false,
    this.wavePhase = 0.0,
    this.tiltAngle = 0.0,
    this.drainAmount = 0.0,
    this.fillAmount = 0.0,
    this.fillColor,
    this.isColorblindMode = false,
  });

  // Bottle icon/symbol is visible when upright (including when lifted/selected), and hidden only during active pouring/tilting
  bool get isBottleStable =>
      tiltAngle == 0.0 && drainAmount == 0.0 && fillAmount == 0.0;

  bool get isPouringThisBottle =>
      tiltAngle != 0.0 || drainAmount > 0.0 || fillAmount > 0.0;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;

    // Build selected bottle silhouette path: neck + shoulder + body + base
    final shapeSpec = BottleShapeGeometry.build(
      size: size,
      shapeType: shapeType,
      isTallMulticolor: bottle.isTallMulticolor,
    );
    final bottlePath = shapeSpec.path;
    final neckWidth = shapeSpec.neckWidth;
    final neckHeight = shapeSpec.neckHeight;
    final lipHeight = shapeSpec.lipHeight;
    final lipWidth = shapeSpec.lipWidth;
    final bodyTop = shapeSpec.bodyTop;

    // Draw Hint Glow or Selection Glow hugging the bottle shape (hidden while pouring)
    if ((isHintSource || isHintTarget || isSelected) && !isPouringThisBottle) {
      final Color glowColor;
      if (isHintSource) {
        glowColor = AppColors.accentAmber.withAlpha(190);
      } else if (isHintTarget) {
        glowColor = AppColors.accentNeonGreen.withAlpha(190);
      } else {
        glowColor = AppColors.primaryCyan.withAlpha(175);
      }

      final glowFillPaint = Paint()
        ..color = glowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      canvas.drawPath(bottlePath, glowFillPaint);

      final glowStrokePaint = Paint()
        ..color = glowColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawPath(bottlePath, glowStrokePaint);
    }

    // Subtle lightweight liquid rim aura behind filled bottles (avoids expensive per-frame GPU blur on every bottle)
    if (!isPouringThisBottle && bottle.isNotEmpty) {
      final glowColorId = bottle.topColor ?? bottle.layers.first;
      final auraPalette = AppColors.getLiquidPalette(glowColorId);
      final ambientGlow = Paint()
        ..color = auraPalette.highlight.withAlpha(38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(bottlePath, ambientGlow);
    }

    // Clip to inner bottle shape so liquid and effects stay inside
    canvas.save();
    canvas.clipPath(bottlePath);

    // 1. Draw bottle interior background based on skin
    _drawInteriorBackground(canvas, size);

    // 1b. Draw multicolor band guides & empty-bottle shimmer for tall collector bottles
    if (bottle.isTallMulticolor) {
      _drawTallMulticolorGuides(canvas, size, bodyTop, h);
    }

    // 2. Draw Liquid Layers with natural tilt slosh and drain/fill volume dynamics
    _drawLiquidLayers(canvas, size, bodyTop, h);

    // 3. Draw Skin Specific Overlays (Crystal facets, Gold shimmer, etc.)
    _drawSkinOverlays(canvas, size);

    // 4. Draw Glass Highlight / Reflection Arc (follows any bottle shape)
    _drawGlassReflections(canvas, size, bodyTop, bottlePath);

    canvas.restore();

    // 5. Draw Outer Bottle Border & Lip Rim
    _drawBottleBorders(canvas, bottlePath, size, neckWidth, neckHeight, lipWidth, lipHeight);
  }

  void _drawInteriorBackground(Canvas canvas, Size size) {
    final bgPaint = Paint();
    switch (skinType) {
      case 'dark':
        bgPaint.color = const Color(0x33000000);
        break;
      case 'crystal':
        bgPaint.color = const Color(0x1A00FFFF);
        break;
      case 'gold':
        bgPaint.color = const Color(0x1AFFD700);
        break;
      case 'diamond':
        bgPaint.color = const Color(0x26B2FEFA);
        break;
      case 'emerald':
        bgPaint.shader = const LinearGradient(
          colors: [Color(0x2A064E3B), Color(0x3410B981), Color(0x2A065F46)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
        break;
      case 'galaxy':
        bgPaint.shader = const LinearGradient(
          colors: [Color(0x381A0B3B), Color(0x284A148C), Color(0x380D0620)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
        break;
      case 'aurora':
        bgPaint.shader = const LinearGradient(
          colors: [Color(0x2E00E5FF), Color(0x2869F0AE), Color(0x2EB388FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
        break;
      case 'lava':
        bgPaint.shader = const LinearGradient(
          colors: [Color(0x22260804), Color(0x30BF360C), Color(0x40FF6D00)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
        break;
      case 'roseGold':
        bgPaint.shader = const LinearGradient(
          colors: [Color(0x2CF48FB1), Color(0x24FFCCBC), Color(0x2CCE93D8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
        break;
      case 'cyber':
        bgPaint.shader = const LinearGradient(
          colors: [Color(0x28003344), Color(0x22220044), Color(0x28002B36)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
        break;
      default:
        bgPaint.color = const Color(0x14FFFFFF);
        break;
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);
  }

  void _drawTallMulticolorGuides(
    Canvas canvas,
    Size size,
    double bodyTop,
    double totalHeight,
  ) {
    final targets = bottle.targetColors;
    if (targets.isEmpty) return;

    final usableHeight = totalHeight - bodyTop - 6.0;
    final bandCount = targets.length;
    final bandHeight = usableHeight / bandCount;
    final currentLayers = bottle.layers.length + fillAmount;
    final activeBandIndex =
        bottle.isFull ? -1 : (bottle.layers.length ~/ 4).clamp(0, bandCount - 1);

    // Subtle crystal water pool shimmer at very bottom when empty
    if (bottle.isEmpty && fillAmount <= 0.01) {
      final shimmerTop = totalHeight - 38.0 + sin(wavePhase) * 2.0;
      final shimmerPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0x55A7F3FF),
            const Color(0x3300B0FF),
            const Color(0x550066CC),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTRB(0, shimmerTop, size.width, totalHeight));

      final shimmerPath = Path()
        ..moveTo(0, shimmerTop)
        ..quadraticBezierTo(
          size.width * 0.5,
          shimmerTop - 4.0 + cos(wavePhase) * 2.0,
          size.width,
          shimmerTop,
        )
        ..lineTo(size.width, totalHeight + 10)
        ..lineTo(0, totalHeight + 10)
        ..close();
      canvas.drawPath(shimmerPath, shimmerPaint);

      // Tiny sparkling bubbles in the empty glass base
      final bubblePaint = Paint()
        ..color = Colors.white.withAlpha(75)
        ..style = PaintingStyle.fill;
      for (var i = 0; i < 6; i++) {
        final bx = size.width * (0.2 + (i * 0.12));
        final by = totalHeight - 10.0 - ((i * 5.0 + sin(wavePhase + i) * 3.0) % 22.0);
        canvas.drawCircle(Offset(bx, by), 1.3 + (i % 2) * 0.6, bubblePaint);
      }
    }

    final isTransparentOnly =
        targets.every((c) => c == AppColors.transparentWaterColorId);

    if (isTransparentOnly) {
      // Crystal Transparent Water Tall Bottle: faint 1/3 and 2/3 measurement lines
      // + translucent water tint & pulsing droplet guide until full.
      final remainingTop = bodyTop;
      final remainingBottom =
          totalHeight - 3.0 - (currentLayers / bottle.capacity) * usableHeight;

      if (remainingBottom > remainingTop + 6.0) {
        final mistPaint = Paint()
          ..color = const Color(0xFF80E5FF).withAlpha(22);
        canvas.drawRect(
          Rect.fromLTRB(0, remainingTop, size.width, remainingBottom),
          mistPaint,
        );
      }

      for (var b = 1; b < bandCount; b++) {
        final dividerY = totalHeight - 3.0 - (b * bandHeight);
        final dividerPaint = Paint()
          ..color = Colors.white.withAlpha(65)
          ..strokeWidth = 1.0;
        const dashW = 5.0;
        const gapW = 4.0;
        for (double x = 5.0; x < size.width - 5.0; x += dashW + gapW) {
          canvas.drawLine(
            Offset(x, dividerY),
            Offset(min(x + dashW, size.width - 5.0), dividerY),
            dividerPaint,
          );
        }
      }

      if (currentLayers < bottle.capacity - 1.5) {
        final centerY = (remainingTop + remainingBottom) * 0.5;
        final badgeCenter = Offset(size.width / 2, centerY);
        final pulseAlpha = (95 + ((sin(wavePhase) + 1) * 0.5 * 85)).toInt();
        final haloPaint = Paint()
          ..color = const Color(0xFF80E5FF).withAlpha(pulseAlpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
        canvas.drawCircle(badgeCenter, 15.0, haloPaint);

        // Draw crisp water droplet silhouette
        final dropPath = Path()
          ..moveTo(badgeCenter.dx, badgeCenter.dy - 12.0)
          ..quadraticBezierTo(
            badgeCenter.dx + 10.0,
            badgeCenter.dy + 1.0,
            badgeCenter.dx,
            badgeCenter.dy + 11.0,
          )
          ..quadraticBezierTo(
            badgeCenter.dx - 10.0,
            badgeCenter.dy + 1.0,
            badgeCenter.dx,
            badgeCenter.dy - 12.0,
          )
          ..close();

        final dropFill = Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0xDDE8FAFF),
              Color(0x997CE8FF),
              Color(0xCC00A8E8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(Rect.fromCircle(center: badgeCenter, radius: 12.0));
        canvas.drawPath(dropPath, dropFill);

        final dropStroke = Paint()
          ..color = Colors.white.withAlpha(220)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        canvas.drawPath(dropPath, dropStroke);
      }
      return;
    }

    for (var b = 0; b < bandCount; b++) {
      final bandBottomY = totalHeight - 3.0 - (b * bandHeight);
      final bandTopY = bandBottomY - bandHeight;
      final palette = AppColors.getLiquidPalette(targets[b]);
      final isActive = b == activeBandIndex;
      final bandFilledUnits = (currentLayers - (b * 4)).clamp(0.0, 4.0);

      // Soft translucent tint for unfilled portion of each band
      if (bandFilledUnits < 4.0) {
        final tintTop = bandTopY;
        final tintBottom = bandBottomY - (bandFilledUnits / 4.0) * bandHeight;
        final tintPaint = Paint()
          ..color = palette.base.withAlpha(isActive ? 34 : 16);
        canvas.drawRect(
          Rect.fromLTRB(0, tintTop, size.width, tintBottom),
          tintPaint,
        );

        // Glowing target color badge in center of unfilled band
        final badgeCenter = Offset(size.width / 2, (bandTopY + bandBottomY) / 2);
        if (bandFilledUnits < 2.2) {
          if (isActive) {
            final pulseAlpha = (110 + ((sin(wavePhase) + 1) * 0.5 * 80)).toInt();
            final haloPaint = Paint()
              ..color = palette.highlight.withAlpha(pulseAlpha)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
            canvas.drawCircle(badgeCenter, 13.0, haloPaint);
          }

          final dotPaint = Paint()
            ..shader = LinearGradient(
              colors: [palette.highlight, palette.base, palette.shadow],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromCircle(center: badgeCenter, radius: 10.0));
          canvas.drawCircle(badgeCenter, isActive ? 10.5 : 8.5, dotPaint);

          final ringPaint = Paint()
            ..color = isActive
                ? Colors.white.withAlpha(230)
                : Colors.white.withAlpha(110)
            ..style = PaintingStyle.stroke
            ..strokeWidth = isActive ? 1.8 : 1.2;
          canvas.drawCircle(badgeCenter, isActive ? 10.5 : 8.5, ringPaint);

          if (isColorblindMode) {
            final symbol = AppColors.getColorblindSymbol(targets[b]);
            final tp = TextPainter(
              text: TextSpan(
                text: symbol,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.0,
                  fontWeight: FontWeight.bold,
                ),
              ),
              textDirection: TextDirection.ltr,
            )..layout();
            tp.paint(
              canvas,
              Offset(badgeCenter.dx - tp.width / 2, badgeCenter.dy - tp.height / 2),
            );
          }
        }
      }

      // Horizontal band divider line between sections
      if (b > 0) {
        final dividerPaint = Paint()
          ..color = Colors.white.withAlpha(70)
          ..strokeWidth = 1.0;
        const dashW = 5.0;
        const gapW = 4.0;
        for (double x = 5.0; x < size.width - 5.0; x += dashW + gapW) {
          canvas.drawLine(
            Offset(x, bandBottomY),
            Offset(min(x + dashW, size.width - 5.0), bandBottomY),
            dividerPaint,
          );
        }
      }
    }
  }

  void _drawLiquidLayers(Canvas canvas, Size size, double bodyTop, double totalHeight) {
    final effectiveLayers = List<int>.from(bottle.layers);
    if (effectiveLayers.isEmpty && (fillAmount <= 0.0 || fillColor == null)) return;

    final usableHeight = totalHeight - bodyTop - 6; // Leave slight room at base
    final segmentHeight = usableHeight / bottle.capacity;

    // Calculate total liquid volume units currently in bottle
    double totalVolume = effectiveLayers.length.toDouble();
    if (drainAmount > 0.0) {
      totalVolume = max(0.0, totalVolume - drainAmount);
    }

    // Build visual layer segments
    final segments = <_LiquidSegment>[];
    double accumulated = 0.0;

    for (var i = 0; i < effectiveLayers.length; i++) {
      if (accumulated >= totalVolume) break;
      final segBottom = accumulated;
      final segTop = min(accumulated + 1.0, totalVolume);
      if (segTop > segBottom) {
        segments.add(_LiquidSegment(
          colorId: effectiveLayers[i],
          bottomVol: segBottom,
          topVol: segTop,
          layerIndex: i,
        ));
      }
      accumulated += 1.0;
    }

    // If filling, add incoming fill segment on top
    if (fillAmount > 0.0 && fillColor != null) {
      final fillBottom = accumulated;
      final fillTop = accumulated + fillAmount;
      segments.add(_LiquidSegment(
        colorId: fillColor!,
        bottomVol: fillBottom,
        topVol: fillTop,
        layerIndex: effectiveLayers.length,
      ));
    }

    if (segments.isEmpty) return;

    // Tilt slosh geometry calculation: exact gravity-aligned surface delta across bottle width
    final tiltDelta = size.width * tan(tiltAngle.clamp(-1.25, 1.25));

    Offset getSurfacePoint(double volFraction, double x) {
      final yMid = totalHeight - 3.0 - (volFraction * usableHeight);
      final normX = (x / size.width) - 0.5;
      final y = yMid - (normX * tiltDelta);
      return Offset(x, y);
    }

    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final isTopMost = (i == segments.length - 1);
      final isHidden = bottle.isLayerHidden(seg.layerIndex);

      final bottomFrac = seg.bottomVol / bottle.capacity;
      final topFrac = seg.topVol / bottle.capacity;

      final pBottomLeft = getSurfacePoint(bottomFrac, 0);
      final pBottomRight = getSurfacePoint(bottomFrac, size.width);
      final pTopLeft = getSurfacePoint(topFrac, 0);
      final pTopRight = getSurfacePoint(topFrac, size.width);

      final layerPath = Path();

      if (i == 0) {
        // Bottom layer covers the entire rounded bottle base
        layerPath.moveTo(0, totalHeight + 10);
        layerPath.lineTo(size.width, totalHeight + 10);
        layerPath.lineTo(pTopRight.dx, pTopRight.dy);
      } else {
        layerPath.moveTo(pBottomLeft.dx, pBottomLeft.dy);
        layerPath.lineTo(pBottomRight.dx, pBottomRight.dy);
        layerPath.lineTo(pTopRight.dx, pTopRight.dy);
      }

      if (isTopMost) {
        // Top-most surface has dynamic wavy meniscus
        final midY = (pTopLeft.dy + pTopRight.dy) / 2 + sin(wavePhase) * 2.0;
        layerPath.quadraticBezierTo(
          size.width * 0.5,
          midY - 2.5,
          pTopLeft.dx,
          pTopLeft.dy,
        );
      } else {
        layerPath.lineTo(pTopLeft.dx, pTopLeft.dy);
      }

      layerPath.close();

      final minY = min(pTopLeft.dy, pTopRight.dy);
      final maxY = max(pBottomLeft.dy, pBottomRight.dy).clamp(minY + 10, totalHeight + 10);

      if (isHidden) {
        // Semi-transparent glassy frosted translucent liquid layer
        final mysteryPaint = Paint()
          ..shader = LinearGradient(
            colors: [
              const Color(0x994F46E5), // Translucent Indigo
              const Color(0x7706B6D4), // Translucent Cyan
              const Color(0x997C3AED), // Translucent Purple
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(Rect.fromLTRB(0, minY, size.width, maxY));

        canvas.drawPath(layerPath, mysteryPaint);

        // Draw sparkling star glints inside the mystery layer
        final centerY = (minY + maxY) / 2;
        final pulse1 = (sin(wavePhase + seg.layerIndex * 1.5) + 1.0) / 2.0;
        final pulse2 = (cos(wavePhase * 1.3 + seg.layerIndex) + 1.0) / 2.0;

        _drawStarGlint(
          canvas,
          Offset(size.width * 0.22, centerY - 2 + sin(wavePhase) * 2),
          3.0 + pulse1 * 2.0,
          Colors.cyanAccent.withAlpha((140 + pulse1 * 115).toInt()),
        );

        _drawStarGlint(
          canvas,
          Offset(size.width * 0.78, centerY + 3 - cos(wavePhase) * 2),
          2.5 + pulse2 * 2.0,
          Colors.purpleAccent.withAlpha((140 + pulse2 * 115).toInt()),
        );

        _drawStarGlint(
          canvas,
          Offset(size.width * 0.5, minY + 5),
          2.0 + pulse1 * 1.5,
          Colors.white.withAlpha((160 + pulse1 * 95).toInt()),
        );

        // Draw glowing question mark '?' in center of mystery layer segment (only when bottle is stable)
        if (isBottleStable) {
          final tp = TextPainter(
            text: TextSpan(
              text: '?',
              style: TextStyle(
                color: Colors.white.withAlpha(220),
                fontSize: max(14.0, (maxY - minY) * 0.55),
                fontWeight: FontWeight.w800,
                shadows: [
                  const Shadow(color: Colors.black45, blurRadius: 3, offset: Offset(0, 1)),
                  Shadow(color: const Color(0xFF00E5FF).withAlpha(150), blurRadius: 6),
                ],
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();

          tp.paint(canvas, Offset((size.width - tp.width) / 2, centerY - (tp.height / 2)));
        }
      } else if (seg.colorId == AppColors.transparentWaterColorId) {
        // Crystal-clear translucent water with micro-bubbles and crisp meniscus
        final waterPaint = Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0xBBE8FAFF),
              Color(0x587CE8FF),
              Color(0x8800A8E8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(Rect.fromLTRB(0, minY, size.width, maxY));

        canvas.drawPath(layerPath, waterPaint);

        // Micro-bubbles inside crystal water
        final bubbleStroke = Paint()
          ..color = Colors.white.withAlpha(75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8;
        final bubbleFill = Paint()
          ..color = Colors.white.withAlpha(24)
          ..style = PaintingStyle.fill;
        final segH = max(10.0, maxY - minY);
        for (var bIdx = 0; bIdx < 3; bIdx++) {
          final bx = size.width * (0.24 + ((bIdx + seg.layerIndex) % 3) * 0.24);
          final by = minY + segH * (0.28 + ((bIdx * 0.25 + sin(wavePhase + bIdx) * 0.08).clamp(0.1, 0.8)));
          final r = 1.5 + (bIdx % 2) * 0.7;
          canvas.drawCircle(Offset(bx, by), r, bubbleFill);
          canvas.drawCircle(Offset(bx, by), r, bubbleStroke);
        }

        // Crisp translucent surface meniscus highlight
        if (isTopMost) {
          final midY = (pTopLeft.dy + pTopRight.dy) / 2 + sin(wavePhase) * 2.0;
          final meniscusPath = Path()
            ..moveTo(pTopLeft.dx, pTopLeft.dy)
            ..quadraticBezierTo(size.width * 0.5, midY - 2.5, pTopRight.dx, pTopRight.dy);
          final meniscusPaint = Paint()
            ..color = Colors.white.withAlpha(195)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4;
          canvas.drawPath(meniscusPath, meniscusPaint);
        }

        // Glossy vertical reflection along the crystal water
        final shinePaint = Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.white.withAlpha(90),
              Colors.white.withAlpha(0),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ).createShader(Rect.fromLTWH(4, minY, size.width * 0.3, segmentHeight));

        canvas.drawRect(
          Rect.fromLTWH(4, minY, size.width * 0.25, maxY - minY),
          shinePaint,
        );

        if (isColorblindMode && isBottleStable) {
          final symbol = AppColors.getColorblindSymbol(seg.colorId);
          final tp = TextPainter(
            text: TextSpan(
              text: symbol,
              style: TextStyle(
                color: Colors.white.withAlpha(235),
                fontSize: max(12.0, (maxY - minY) * 0.50),
                fontWeight: FontWeight.bold,
                shadows: const [
                  Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1)),
                ],
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();

          final centerY = (minY + maxY) / 2;
          tp.paint(canvas, Offset((size.width - tp.width) / 2, centerY - (tp.height / 2)));
        }
      } else {
        final palette = AppColors.getLiquidPalette(seg.colorId);
        final liquidPaint = Paint()
          ..shader = LinearGradient(
            colors: [
              palette.highlight,
              palette.base,
              palette.shadow,
            ],
            stops: const [0.0, 0.48, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(Rect.fromLTRB(0, minY, size.width, maxY));

        canvas.drawPath(layerPath, liquidPaint);

        // Soft luminous core glow inside liquid
        final segH = max(10.0, maxY - minY);
        final coreGlow = Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withAlpha(48),
              palette.highlight.withAlpha(18),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(
            size.width * 0.14,
            minY + segH * 0.12,
            size.width * 0.72,
            segH * 0.76,
          ));
        canvas.drawPath(layerPath, coreGlow);

        // Add subtle glossy shine streak down along the fluid
        final shinePaint = Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.white.withAlpha(85),
              Colors.white.withAlpha(0),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ).createShader(Rect.fromLTWH(4, minY, size.width * 0.3, segmentHeight));

        canvas.drawRect(
          Rect.fromLTWH(4, minY, size.width * 0.24, maxY - minY),
          shinePaint,
        );

        // Glossy micro-bubbles & twinkling star sparkles inside the liquid
        final seed = (seg.layerIndex * 31 + seg.colorId * 17) % 100;
        final bubbleFill = Paint()..color = Colors.white.withAlpha(20);
        final bubbleRim = Paint()
          ..color = Colors.white.withAlpha(65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75;

        for (var bIdx = 0; bIdx < 2; bIdx++) {
          final bx = size.width * (0.26 + ((seed + bIdx * 37) % 48) / 100.0);
          final bob = sin(wavePhase + seg.layerIndex + bIdx * 2.1) * 1.8;
          final by = (minY + segH * (0.34 + bIdx * 0.32) + bob)
              .clamp(minY + 3.0, maxY - 3.0);
          final br = 1.6 + ((seed + bIdx) % 2) * 1.1;
          canvas.drawCircle(Offset(bx, by), br, bubbleFill);
          canvas.drawCircle(Offset(bx, by), br, bubbleRim);
          canvas.drawCircle(
            Offset(bx - br * 0.32, by - br * 0.32),
            max(0.5, br * 0.28),
            Paint()..color = Colors.white.withAlpha(90),
          );
        }

        // Twinkling 4-point star sparkles + magic dust inside liquid
        final pulse = (sin(wavePhase + seg.layerIndex * 1.7 + seed * 0.1) + 1.0) * 0.5;
        final starX = size.width * (0.28 + (seed % 44) / 100.0);
        final starY = minY + segH * (0.28 + ((seed * 3) % 42) / 100.0);
        _drawStarGlint(
          canvas,
          Offset(starX, starY),
          2.1 + pulse * 1.6,
          Colors.white.withAlpha((155 + pulse * 90).toInt()),
        );

        final dotPaint = Paint()
          ..color = Colors.white.withAlpha((65 + (1 - pulse) * 55).toInt());
        canvas.drawCircle(
          Offset(
            size.width * (0.76 - (seed % 32) / 100.0),
            minY + segH * 0.65,
          ),
          1.1,
          dotPaint,
        );

        // Top-most glossy meniscus highlight arc
        if (isTopMost) {
          final midY = (pTopLeft.dy + pTopRight.dy) / 2 + sin(wavePhase) * 2.0;
          final meniscusPath = Path()
            ..moveTo(pTopLeft.dx, pTopLeft.dy)
            ..quadraticBezierTo(
              size.width * 0.5,
              midY - 2.5,
              pTopRight.dx,
              pTopRight.dy,
            );
          final meniscusPaint = Paint()
            ..color = Colors.white.withAlpha(185)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4;
          canvas.drawPath(meniscusPath, meniscusPaint);
        }

        // Draw distinct symbol for Colorblind Mode (only when bottle is stable)
        if (isColorblindMode && isBottleStable) {
          final symbol = AppColors.getColorblindSymbol(seg.colorId);
          final tp = TextPainter(
            text: TextSpan(
              text: symbol,
              style: TextStyle(
                color: Colors.white.withAlpha(220),
                fontSize: max(12.0, (maxY - minY) * 0.50),
                fontWeight: FontWeight.bold,
                shadows: const [
                  Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1)),
                ],
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();

          final centerY = (minY + maxY) / 2;
          tp.paint(canvas, Offset((size.width - tp.width) / 2, centerY - (tp.height / 2)));
        }
      }
    }
  }

  void _drawStarGlint(Canvas canvas, Offset center, double radius, Color color) {
    if (radius <= 0) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(center.dx, center.dy - radius);
    path.quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy);
    path.quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius);
    path.quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy);
    path.quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius);

    canvas.drawPath(path, paint);

    final glowPaint = Paint()
      ..color = Colors.white.withAlpha((color.a * 0.9).toInt().clamp(0, 255))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawCircle(center, max(0.8, radius * 0.35), glowPaint);
  }

  void _drawSkinOverlays(Canvas canvas, Size size) {
    if (skinType == 'crystal') {
      // Geometric facet lines
      final facetPaint = Paint()
        ..color = Colors.white.withAlpha(45)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(size.width * 0.2, 0),
        Offset(size.width * 0.8, size.height),
        facetPaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.8, 0),
        Offset(size.width * 0.2, size.height),
        facetPaint,
      );
    } else if (skinType == 'gold') {
      // Golden corner glints
      final glintPaint = Paint()
        ..color = const Color(0x66FFD700)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(size.width * 0.3, size.height * 0.3), 8, glintPaint);
    } else if (skinType == 'diamond') {
      // Multi-cut diamond prism lattice
      final facetPaint = Paint()
        ..color = const Color(0x88E0FFFF)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset(size.width * 0.5, size.height * 0.14),
        Offset(0, size.height * 0.52),
        facetPaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.5, size.height * 0.14),
        Offset(size.width, size.height * 0.52),
        facetPaint,
      );
      canvas.drawLine(
        Offset(0, size.height * 0.52),
        Offset(size.width * 0.5, size.height * 0.92),
        facetPaint,
      );
      canvas.drawLine(
        Offset(size.width, size.height * 0.52),
        Offset(size.width * 0.5, size.height * 0.92),
        facetPaint,
      );
      _drawStarGlint(
        canvas,
        Offset(size.width * 0.72, size.height * 0.28),
        5.5,
        const Color(0xDDF0FFFF),
      );
    } else if (skinType == 'galaxy') {
      // Nebula glow + twinkling starlight specks
      final nebulaPaint = Paint()
        ..color = const Color(0x44BA68C8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(Offset(size.width * 0.55, size.height * 0.45), 14, nebulaPaint);

      final starPositions = [
        Offset(size.width * 0.25, size.height * 0.25),
        Offset(size.width * 0.72, size.height * 0.38),
        Offset(size.width * 0.34, size.height * 0.62),
        Offset(size.width * 0.68, size.height * 0.78),
      ];
      for (var i = 0; i < starPositions.length; i++) {
        final twinkle = 2.2 + ((sin(wavePhase + i) + 1) * 1.1);
        _drawStarGlint(canvas, starPositions[i], twinkle, const Color(0xDDFFF59D));
      }
    } else if (skinType == 'lava') {
      // Glowing magma embers near lower chamber
      final emberGlow = Paint()
        ..color = const Color(0x66FF6D00)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.86), 14, emberGlow);

      final sparkPaint = Paint()..color = const Color(0xDDFFCC80);
      for (var i = 0; i < 4; i++) {
        final yShift = ((wavePhase * 4 + i * 16) % 40);
        canvas.drawCircle(
          Offset(size.width * (0.24 + i * 0.16), size.height - 12 - yShift),
          1.4,
          sparkPaint,
        );
      }
    } else if (skinType == 'emerald') {
      final jadeGlow = Paint()
        ..color = const Color(0x4434D399)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.55), 14, jadeGlow);

      final filigreePaint = Paint()
        ..color = const Color(0x88FBBF24)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset(size.width * 0.5, size.height * 0.24),
        Offset(size.width * 0.26, size.height * 0.52),
        filigreePaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.5, size.height * 0.24),
        Offset(size.width * 0.74, size.height * 0.52),
        filigreePaint,
      );
      _drawStarGlint(
        canvas,
        Offset(size.width * 0.5, size.height * 0.24),
        4.2,
        const Color(0xDDFDE68A),
      );
    } else if (skinType == 'aurora') {
      final waveGlow = Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x5500E5FF), Color(0x5569F0AE), Color(0x55B388FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      final ribbon = Path()
        ..moveTo(0, size.height * 0.36 + sin(wavePhase) * 3)
        ..quadraticBezierTo(
          size.width * 0.5,
          size.height * 0.50 + cos(wavePhase) * 4,
          size.width,
          size.height * 0.68 + sin(wavePhase) * 3,
        );
      canvas.drawPath(ribbon, waveGlow);
      _drawStarGlint(
        canvas,
        Offset(size.width * 0.30, size.height * 0.32),
        3.8,
        const Color(0xDDE0FFFF),
      );
      _drawStarGlint(
        canvas,
        Offset(size.width * 0.72, size.height * 0.70),
        3.2,
        const Color(0xDDD1C4E9),
      );
    } else if (skinType == 'roseGold') {
      final pearlGlow = Paint()
        ..color = const Color(0x44F8BBD0)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      canvas.drawCircle(Offset(size.width * 0.45, size.height * 0.42), 13, pearlGlow);
      _drawStarGlint(
        canvas,
        Offset(size.width * 0.70, size.height * 0.30),
        4.4,
        const Color(0xEEFFF0F5),
      );
      _drawStarGlint(
        canvas,
        Offset(size.width * 0.28, size.height * 0.74),
        3.2,
        const Color(0xDDFFCDD2),
      );
    } else if (skinType == 'cyber') {
      // Dual-neon holographic circuit traces
      final tracePaint = Paint()
        ..color = const Color(0x6600FFCC)
        ..strokeWidth = 1.1
        ..style = PaintingStyle.stroke;
      final magentaTrace = Paint()
        ..color = const Color(0x55FF4081)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset(size.width * 0.18, size.height * 0.24),
        Offset(size.width * 0.18, size.height * 0.78),
        tracePaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.18, size.height * 0.45),
        Offset(size.width * 0.38, size.height * 0.45),
        tracePaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.82, size.height * 0.32),
        Offset(size.width * 0.82, size.height * 0.85),
        magentaTrace,
      );
    }
  }

  void _drawGlassReflections(
    Canvas canvas,
    Size size,
    double bodyTop,
    Path bottlePath,
  ) {
    final w = size.width;
    final h = size.height;

    // 0. Shape-hugging inner glass wall thickness glint (works for every silhouette)
    canvas.drawPath(
      bottlePath,
      Paint()
        ..color = Colors.white.withAlpha(42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeJoin = StrokeJoin.round,
    );

    // 0b. Crisp facet bevel lines for geometric diamond & hexagon shapes
    if (shapeType == 'diamond' || shapeType == 'hexagon') {
      final bevelPaint = Paint()
        ..color = Colors.white.withAlpha(52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawLine(
        Offset(w * 0.28, bodyTop),
        Offset(w * 0.28, h - 8),
        bevelPaint,
      );
      canvas.drawLine(
        Offset(w * 0.72, bodyTop),
        Offset(w * 0.72, h - 8),
        bevelPaint,
      );
    }

    // 1. Primary left vertical glossy glass highlight stripe
    final highlightPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withAlpha(115),
          Colors.white.withAlpha(42),
          Colors.white.withAlpha(0),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Rect.fromLTWH(4, bodyTop, w * 0.22, h - bodyTop));

    final highlightPath = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(4.2, bodyTop + 4, w * 0.15, h - bodyTop - 16),
        const Radius.circular(8),
      ));
    canvas.drawPath(highlightPath, highlightPaint);

    // 2. Crisp thin left-shoulder specular arc
    final shoulderArc = Path()
      ..moveTo(w * 0.30, bodyTop * 0.62)
      ..quadraticBezierTo(w * 0.11, bodyTop * 0.80, w * 0.10, bodyTop + 12);
    canvas.drawPath(
      shoulderArc,
      Paint()
        ..color = Colors.white.withAlpha(140)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // 3. Secondary crisp right-edge glass reflection
    final rightHighlight = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(w - 7.5, bodyTop + 8, 3.2, h - bodyTop - 22),
        const Radius.circular(4),
      ));
    canvas.drawPath(
      rightHighlight,
      Paint()..color = Colors.white.withAlpha(85),
    );

    // 4. Curved bottom thick glass base sheen
    final baseArc = Path()
      ..moveTo(w * 0.22, h - 5.5)
      ..quadraticBezierTo(w * 0.50, h - 1.5, w * 0.78, h - 5.5);
    canvas.drawPath(
      baseArc,
      Paint()
        ..color = Colors.white.withAlpha(120)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawBottleBorders(
    Canvas canvas,
    Path bottlePath,
    Size size,
    double neckWidth,
    double neckHeight,
    double lipWidth,
    double lipHeight,
  ) {
    // Border color depending on skin
    Color borderColor;
    double borderWidth = 2.6;

    switch (skinType) {
      case 'neon':
        borderColor = AppColors.primaryCyan;
        borderWidth = 3.0;
        break;
      case 'gold':
        borderColor = const Color(0xFFFFD700);
        borderWidth = 2.8;
        break;
      case 'crystal':
        borderColor = const Color(0xFFE0F7FA);
        borderWidth = 2.5;
        break;
      case 'dark':
        borderColor = const Color(0xFF455A64);
        borderWidth = 2.5;
        break;
      case 'diamond':
        borderColor = const Color(0xFFB2FEFA);
        borderWidth = 2.9;
        break;
      case 'emerald':
        borderColor = const Color(0xFF34D399);
        borderWidth = 2.8;
        break;
      case 'galaxy':
        borderColor = const Color(0xFFCE93D8);
        borderWidth = 2.8;
        break;
      case 'aurora':
        borderColor = const Color(0xFF84FFFF);
        borderWidth = 2.9;
        break;
      case 'lava':
        borderColor = const Color(0xFFFF7043);
        borderWidth = 2.9;
        break;
      case 'roseGold':
        borderColor = const Color(0xFFF48FB1);
        borderWidth = 2.8;
        break;
      case 'cyber':
        borderColor = const Color(0xFF00FFCC);
        borderWidth = 3.0;
        break;
      case 'glass':
      default:
        borderColor = Colors.white.withAlpha(215);
        borderWidth = 2.6;
        break;
    }

    // Subtle thick inner glass wall highlight for 3D glass look
    if (skinType == 'glass' ||
        skinType == 'crystal' ||
        skinType == 'diamond' ||
        skinType == 'aurora') {
      final innerWallPaint = Paint()
        ..color = Colors.white.withAlpha(65)
        ..strokeWidth = 4.6
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(bottlePath, innerWallPaint);
    }

    // Outer Stroke
    final borderPaint = Paint()
      ..color = borderColor
      ..strokeWidth = borderWidth
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(bottlePath, borderPaint);

    // 3D Rolled Glass Lip Rim Cap
    final lipRect = RRect.fromRectAndRadius(
      Rect.fromLTWH((size.width - lipWidth) / 2, 0, lipWidth, lipHeight + 2.5),
      const Radius.circular(5),
    );

    final Color lipColor;
    switch (skinType) {
      case 'gold':
        lipColor = const Color(0xFFFFD700);
        break;
      case 'neon':
        lipColor = AppColors.primaryCyan;
        break;
      case 'diamond':
        lipColor = const Color(0xFFE0FFFF);
        break;
      case 'emerald':
        lipColor = const Color(0xFFFBBF24);
        break;
      case 'galaxy':
        lipColor = const Color(0xFFE040FB);
        break;
      case 'aurora':
        lipColor = const Color(0xFFB388FF);
        break;
      case 'lava':
        lipColor = const Color(0xFFFFAB40);
        break;
      case 'roseGold':
        lipColor = const Color(0xFFFFCDD2);
        break;
      case 'cyber':
        lipColor = const Color(0xFF00FFCC);
        break;
      default:
        lipColor = Colors.white.withAlpha(210);
        break;
    }

    canvas.drawRRect(
      lipRect,
      Paint()
        ..color = Colors.white.withAlpha(45)
        ..style = PaintingStyle.fill,
    );

    final lipFillPaint = Paint()
      ..color = lipColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    canvas.drawRRect(lipRect, lipFillPaint);

    // Bright specular glint on top of bottle lip
    canvas.drawLine(
      Offset((size.width - lipWidth) / 2 + 4, 1.5),
      Offset((size.width + lipWidth) / 2 - 4, 1.5),
      Paint()
        ..color = Colors.white.withAlpha(190)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant BottlePainter oldDelegate) {
    return oldDelegate.bottle != bottle ||
        oldDelegate.skinType != skinType ||
        oldDelegate.shapeType != shapeType ||
        oldDelegate.isSelected != isSelected ||
        oldDelegate.isHintSource != isHintSource ||
        oldDelegate.isHintTarget != isHintTarget ||
        oldDelegate.wavePhase != wavePhase ||
        oldDelegate.tiltAngle != tiltAngle ||
        oldDelegate.drainAmount != drainAmount ||
        oldDelegate.fillAmount != fillAmount ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.isColorblindMode != isColorblindMode;
  }
}

class _LiquidSegment {
  final int colorId;
  final double bottomVol;
  final double topVol;
  final int layerIndex;

  _LiquidSegment({
    required this.colorId,
    required this.bottomVol,
    required this.topVol,
    required this.layerIndex,
  });
}

