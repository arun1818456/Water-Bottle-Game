import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../constants/app_constants.dart';
import '../services/storage_service.dart';

/// Color & atmosphere palette for app-wide procedural backgrounds.
class AppScreenThemePalette {
  final List<Color> gradientColors;
  final Color primaryOrb;
  final Color secondaryOrb;
  final Color tertiaryOrb;
  final Color waveHighlight;
  final Color accentColor;
  final Color pedestalFill;

  const AppScreenThemePalette({
    required this.gradientColors,
    required this.primaryOrb,
    required this.secondaryOrb,
    required this.tertiaryOrb,
    required this.waveHighlight,
    required this.accentColor,
    required this.pedestalFill,
  });
}

/// Shared pure-Flutter backdrop for secondary screens (Levels, Shop, Daily,
/// Leaderboard, Settings, Force Update) and classic game stage, selectable from Settings.
/// Home screen keeps its own dynamic time-of-day animated scene.
class AppScreenBackground extends StatelessWidget {
  final AppBackgroundThemeType? themeOverride;

  const AppScreenBackground({super.key, this.themeOverride});

  static AppBackgroundThemeType resolveActiveTheme([
    AppBackgroundThemeType? override,
  ]) {
    if (override != null) return override;
    if (Get.isRegistered<StorageService>()) {
      return StorageService.to.activeAppBackgroundTheme;
    }
    return AppBackgroundThemeType.deepOcean;
  }

  static AppScreenThemePalette paletteFor(AppBackgroundThemeType theme) {
    switch (theme) {
      case AppBackgroundThemeType.deepOcean:
        return const AppScreenThemePalette(
          gradientColors: [
            Color(0xFF092044),
            Color(0xFF0A1D3D),
            Color(0xFF061329),
            Color(0xFF040A16),
          ],
          primaryOrb: Color(0xFF00E5FF),
          secondaryOrb: Color(0xFF2979FF),
          tertiaryOrb: Color(0xFF7C4DFF),
          waveHighlight: Color(0xFF38BDF8),
          accentColor: Color(0xFF00E5FF),
          pedestalFill: Color(0xFF051122),
        );
      case AppBackgroundThemeType.midnightAurora:
        return const AppScreenThemePalette(
          gradientColors: [
            Color(0xFF071D30),
            Color(0xFF0B2C3E),
            Color(0xFF071B2C),
            Color(0xFF040B16),
          ],
          primaryOrb: Color(0xFF00FFA3),
          secondaryOrb: Color(0xFF00E5FF),
          tertiaryOrb: Color(0xFF7C4DFF),
          waveHighlight: Color(0xFF2DD4BF),
          accentColor: Color(0xFF00E676),
          pedestalFill: Color(0xFF04171E),
        );
      case AppBackgroundThemeType.royalNebula:
        return const AppScreenThemePalette(
          gradientColors: [
            Color(0xFF1E1042),
            Color(0xFF170C36),
            Color(0xFF0E0724),
            Color(0xFF060312),
          ],
          primaryOrb: Color(0xFFB388FF),
          secondaryOrb: Color(0xFFE040FB),
          tertiaryOrb: Color(0xFF00E5FF),
          waveHighlight: Color(0xFFA78BFA),
          accentColor: Color(0xFFB388FF),
          pedestalFill: Color(0xFF100728),
        );
      case AppBackgroundThemeType.emeraldLagoon:
        return const AppScreenThemePalette(
          gradientColors: [
            Color(0xFF062C2B),
            Color(0xFF062124),
            Color(0xFF04151A),
            Color(0xFF020A0E),
          ],
          primaryOrb: Color(0xFF1DE9B6),
          secondaryOrb: Color(0xFF00E676),
          tertiaryOrb: Color(0xFF00B0FF),
          waveHighlight: Color(0xFF34D399),
          accentColor: Color(0xFF1DE9B6),
          pedestalFill: Color(0xFF031819),
        );
      case AppBackgroundThemeType.sunsetDusk:
        return const AppScreenThemePalette(
          gradientColors: [
            Color(0xFF31122E),
            Color(0xFF22102C),
            Color(0xFF130B22),
            Color(0xFF080512),
          ],
          primaryOrb: Color(0xFFFF7043),
          secondaryOrb: Color(0xFFFF4081),
          tertiaryOrb: Color(0xFFFFCA28),
          waveHighlight: Color(0xFFFB7185),
          accentColor: Color(0xFFFF8A65),
          pedestalFill: Color(0xFF1B0B1E),
        );
      case AppBackgroundThemeType.obsidianGold:
        return const AppScreenThemePalette(
          gradientColors: [
            Color(0xFF181C28),
            Color(0xFF121621),
            Color(0xFF0B0E16),
            Color(0xFF05070B),
          ],
          primaryOrb: Color(0xFFFFD54F),
          secondaryOrb: Color(0xFFFFA726),
          tertiaryOrb: Color(0xFF60A5FA),
          waveHighlight: Color(0xFFFBBF24),
          accentColor: Color(0xFFFFD54F),
          pedestalFill: Color(0xFF0E1119),
        );
    }
  }

  Widget _buildLayeredBackdrop(AppBackgroundThemeType theme) {
    final palette = paletteFor(theme);

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Deep multi-stop atmospheric base gradient
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: palette.gradientColors,
                stops: const [0.0, 0.35, 0.72, 1.0],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // Soft ambient light pools (GPU-friendly radial gradients, zero blur filter)
          Positioned(
            top: -100,
            left: -80,
            child: _GlowOrb(
              size: 300,
              color: palette.primaryOrb,
              alpha: 0.14,
            ),
          ),
          Positioned(
            top: 190,
            right: -120,
            child: _GlowOrb(
              size: 320,
              color: palette.secondaryOrb,
              alpha: 0.11,
            ),
          ),
          Positioned(
            bottom: -130,
            left: -70,
            child: _GlowOrb(
              size: 340,
              color: palette.tertiaryOrb,
              alpha: 0.10,
            ),
          ),

          // Crisp static water-caustic waves, subtle glass rays & micro-specks
          Positioned.fill(
            child: CustomPaint(
              painter: _AppBackdropPatternPainter(
                theme: theme,
                palette: palette,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (themeOverride != null || !Get.isRegistered<StorageService>()) {
      return _buildLayeredBackdrop(resolveActiveTheme(themeOverride));
    }

    return Obx(() {
      final theme = StorageService.to.activeAppBackgroundTheme;
      return _buildLayeredBackdrop(theme);
    });
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color, required this.alpha});

  final double size;
  final Color color;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: alpha * 0.35),
              color.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
        ),
      ),
    );
  }
}

class _AppBackdropPatternPainter extends CustomPainter {
  final AppBackgroundThemeType theme;
  final AppScreenThemePalette palette;

  const _AppBackdropPatternPainter({
    required this.theme,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Subtle diagonal glass light beams near top
    final beamPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          palette.primaryOrb.withValues(alpha: 0.055),
          palette.primaryOrb.withValues(alpha: 0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.65));

    final beam1 = Path()
      ..moveTo(w * 0.08, 0)
      ..lineTo(w * 0.34, 0)
      ..lineTo(w * 0.68, h * 0.58)
      ..lineTo(w * 0.42, h * 0.58)
      ..close();
    canvas.drawPath(beam1, beamPaint);

    final beam2 = Path()
      ..moveTo(w * 0.56, 0)
      ..lineTo(w * 0.74, 0)
      ..lineTo(w * 0.96, h * 0.44)
      ..lineTo(w * 0.78, h * 0.44)
      ..close();
    canvas.drawPath(beam2, beamPaint);

    // 2. Flowing layered fluid ribbons near bottom
    final lowerWave1 = Path()
      ..moveTo(0, h * 0.79)
      ..cubicTo(
        w * 0.28,
        h * 0.72,
        w * 0.66,
        h * 0.87,
        w,
        h * 0.76,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      lowerWave1,
      Paint()..color = palette.waveHighlight.withValues(alpha: 0.045),
    );

    final lowerWave2 = Path()
      ..moveTo(0, h * 0.87)
      ..cubicTo(
        w * 0.35,
        h * 0.94,
        w * 0.72,
        h * 0.80,
        w,
        h * 0.89,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      lowerWave2,
      Paint()..color = palette.secondaryOrb.withValues(alpha: 0.05),
    );

    // Delicate highlight rim on the wave
    final rimPath = Path()
      ..moveTo(0, h * 0.79)
      ..cubicTo(
        w * 0.28,
        h * 0.72,
        w * 0.66,
        h * 0.87,
        w,
        h * 0.76,
      );
    canvas.drawPath(
      rimPath,
      Paint()
        ..color = palette.waveHighlight.withValues(alpha: 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // 3. Soft upper crest curve
    final topArc = Path()
      ..moveTo(0, h * 0.14)
      ..cubicTo(
        w * 0.36,
        h * 0.08,
        w * 0.68,
        h * 0.18,
        w,
        h * 0.10,
      )
      ..lineTo(w, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(
      topArc,
      Paint()..color = palette.primaryOrb.withValues(alpha: 0.03),
    );

    // 4. Crisp deterministic micro-specks / subtle bubble glints
    final rng = math.Random(42);
    final speckPaint = Paint();
    for (int i = 0; i < 28; i++) {
      final px = rng.nextDouble() * w;
      final py = rng.nextDouble() * h;
      final r = 0.8 + rng.nextDouble() * 1.6;
      final alpha = 0.05 + rng.nextDouble() * 0.10;
      speckPaint.color = (i % 3 == 0 ? palette.accentColor : Colors.white)
          .withValues(alpha: alpha);
      canvas.drawCircle(Offset(px, py), r, speckPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AppBackdropPatternPainter oldDelegate) =>
      oldDelegate.theme != theme;
}
