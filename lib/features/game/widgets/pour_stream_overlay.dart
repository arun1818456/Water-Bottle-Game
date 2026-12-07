import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

/// Overlay widget rendering the liquid stream flowing between two bottles during pour animation
class PourStreamOverlay extends StatelessWidget {
  final Offset startPoint;
  final Offset endPoint;
  final int colorId;
  final double streamProgress; // 0.0 to 1.0
  final String effectStyle;

  const PourStreamOverlay({
    super.key,
    required this.startPoint,
    required this.endPoint,
    required this.colorId,
    required this.streamProgress,
    this.effectStyle = 'classic',
  });

  @override
  Widget build(BuildContext context) {
    if (streamProgress <= 0.01) return const SizedBox.shrink();

    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _StreamPainter(
            start: startPoint,
            end: endPoint,
            colorId: colorId,
            progress: streamProgress,
            effectStyle: effectStyle,
          ),
        ),
      ),
    );
  }
}

class _StreamPainter extends CustomPainter {
  final Offset start;
  final Offset end;
  final int colorId;
  final double progress;
  final String effectStyle;

  _StreamPainter({
    required this.start,
    required this.end,
    required this.colorId,
    required this.progress,
    required this.effectStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.01) return;

    final palette = AppColors.getLiquidPalette(colorId);

    // Stream width tapers down from mouth to drop
    final streamWidth = 8.0 * (1.0 - (progress - 0.7).clamp(0.0, 0.3) / 0.3);

    // Control point for smooth gravity arc curve
    final midX = (start.dx + end.dx) / 2;
    final midY = min(start.dy, end.dy) - 10;
    final controlPoint = Offset(midX, midY);

    // Interpolated stream reach based on progress
    final reach = (progress * 2.0).clamp(0.0, 1.0);
    final currentEnd = Offset.lerp(start, end, reach)!;

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(controlPoint.dx, controlPoint.dy, currentEnd.dx, currentEnd.dy);

    // Optional outer trail aura for unlockable pour effects
    if (effectStyle != 'classic') {
      final List<Color> auraColors;
      switch (effectStyle) {
        case 'prism':
          auraColors = const [
            Color(0xBBFF5252),
            Color(0xBBFFEE58),
            Color(0xBB40C4FF),
            Color(0xBBE040FB),
          ];
          break;
        case 'golden':
          auraColors = const [
            Color(0xCCFFF59D),
            Color(0xCCFFD700),
            Color(0xCCFF8F00),
          ];
          break;
        case 'plasma':
          auraColors = const [
            Color(0xCC00FFCC),
            Color(0xCC00E5FF),
            Color(0xCC7C4DFF),
          ];
          break;
        case 'confetti':
          auraColors = const [
            Color(0xCCFF4081),
            Color(0xCCFFD740),
            Color(0xCC00E676),
            Color(0xCC00E5FF),
          ];
          break;
        default:
          auraColors = [palette.highlight, palette.base];
          break;
      }

      final auraPaint = Paint()
        ..shader = LinearGradient(
          colors: auraColors,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromPoints(start, end))
        ..strokeWidth = streamWidth + 6.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5);

      canvas.drawPath(path, auraPaint);
    }

    final streamPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          palette.highlight,
          palette.base,
          palette.shadow,
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromPoints(start, end))
      ..strokeWidth = streamWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, streamPaint);

    // Trail particles gliding along the pour curve for unlocked effects
    if (effectStyle != 'classic') {
      final rand = Random(17);
      final trailPalette = switch (effectStyle) {
        'prism' => const [Color(0xFFFF5252), Color(0xFFFFEE58), Color(0xFF40C4FF), Color(0xFFE040FB)],
        'golden' => const [Color(0xFFFFF59D), Color(0xFFFFD700), Colors.white],
        'plasma' => const [Color(0xFF00FFCC), Color(0xFF00E5FF), Color(0xFFE040FB)],
        'confetti' => const [Color(0xFFFF4081), Color(0xFFFFD740), Color(0xFF00E676), Color(0xFF00E5FF)],
        _ => [palette.highlight],
      };

      for (var i = 0; i < 6; i++) {
        final t = ((progress * 1.4 + i * 0.16) % 1.0).clamp(0.0, reach);
        final oneMinusT = 1.0 - t;
        final px = oneMinusT * oneMinusT * start.dx +
            2 * oneMinusT * t * controlPoint.dx +
            t * t * currentEnd.dx +
            (rand.nextDouble() - 0.5) * 8.0;
        final py = oneMinusT * oneMinusT * start.dy +
            2 * oneMinusT * t * controlPoint.dy +
            t * t * currentEnd.dy +
            (rand.nextDouble() - 0.5) * 6.0;
        final speckPaint = Paint()
          ..color = trailPalette[i % trailPalette.length].withAlpha(220);
        canvas.drawCircle(Offset(px, py), 2.2 + (i % 2) * 0.9, speckPaint);
      }
    }

    // Splash droplets at the target mouth once liquid reaches it
    if (progress > 0.4) {
      final splashPaint = Paint()
        ..color = palette.highlight.withAlpha(200)
        ..style = PaintingStyle.fill;

      final rand = Random(42);
      for (var i = 0; i < 6; i++) {
        final angle = rand.nextDouble() * pi;
        final dist = 4.0 + rand.nextDouble() * 12.0 * (progress - 0.4);
        final dropX = end.dx + cos(angle) * dist;
        final dropY = end.dy - sin(angle) * dist * 0.8;
        final radius = 2.0 + rand.nextDouble() * 2.0;

        canvas.drawCircle(Offset(dropX, dropY), radius, splashPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StreamPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.start != start ||
        oldDelegate.end != end ||
        oldDelegate.colorId != colorId ||
        oldDelegate.effectStyle != effectStyle;
  }
}
