import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../leaderboard/widgets/leaderboard_style_dialog.dart';

/// ---------------------------------------------------------------------------
/// Home HUD design tokens.
///
/// The home screen used to carry eight different accent colours, four border
/// widths and four corner radii, which made the layout read as noise. Every
/// surface below now comes from this single token set:
///   * chrome (panels, borders, dividers) is always [hudBorder] cyan,
///   * gold is reserved for currency & stars,
///   * orange is reserved for the streak,
///   * the warm amber CTA is the only saturated fill on the screen.
/// ---------------------------------------------------------------------------
class HomeHud {
  HomeHud._();

  /// Every top chip is exactly this tall, so the HUD row reads as one band.
  static const double chipHeight = 38;

  static const Color panelTop = Color(0xFF123358);
  static const Color panelBottom = Color(0xFF061527);
  static const Color hudBorder = Color(0xFF00E5FF);
  static const Color gold = Color(0xFFFFD700);
  static const Color streakOrange = Color(0xFFFF9800);
  static const Color danger = Color(0xFFFF5252);

  static LinearGradient panelGradient({double opacity = 0.92}) {
    return LinearGradient(
      colors: [
        panelTop.withValues(alpha: opacity),
        panelBottom.withValues(alpha: (opacity + 0.05).clamp(0.0, 1.0)),
      ],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
  }

  /// One soft drop shadow everywhere — no stacked glow halos.
  static List<BoxShadow> get softShadow => const [
        BoxShadow(
          color: Color(0x73000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ];
}

/// Shared pill shell for every HUD chip: identical height, radius, border
/// weight and shadow, with a thin top gloss for the glass feel.
class _HudChip extends StatelessWidget {
  const _HudChip({
    required this.child,
    required this.onTap,
    this.borderColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 10),
  });

  final Widget child;
  final VoidCallback onTap;
  final Color? borderColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      pressedScale: 0.94,
      child: Container(
        height: HomeHud.chipHeight,
        padding: padding,
        decoration: BoxDecoration(
          gradient: HomeHud.panelGradient(),
          borderRadius: BorderRadius.circular(HomeHud.chipHeight / 2),
          border: Border.all(
            color: (borderColor ?? HomeHud.hudBorder).withValues(alpha: 0.45),
            width: 1.2,
          ),
          boxShadow: HomeHud.softShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [child],
        ),
      ),
    );
  }
}

/// Small circular icon medallion used inside the HUD chips.
class _IconMedallion extends StatelessWidget {
  const _IconMedallion({
    required this.icon,
    required this.colors,
    this.iconSize = 15,
  });

  final IconData icon;
  final List<Color> colors;
  final double iconSize;

  /// Matches the "+" button in the coins chip so all medallions line up.
  static const double size = 26;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: colors),
      ),
      child: Icon(icon, color: Colors.white, size: iconSize),
    );
  }
}

/// Streak chip — fire medallion plus the day count. Deliberately label-free:
/// like the coin and star counters it reads at a glance, and dropping the
/// "DAY STREAK" caption is what lets all three counters sit on one row at
/// 320dp without any of them being scaled down.
class GlassStreakPill extends StatelessWidget {
  const GlassStreakPill({
    super.key,
    required this.streak,
    required this.isBroken,
    required this.freezeCount,
    required this.onTap,
  });

  final int streak;
  final bool isBroken;
  final int freezeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = isBroken ? HomeHud.danger : HomeHud.streakOrange;

    return _HudChip(
      onTap: onTap,
      borderColor: accent,
      padding: const EdgeInsets.only(left: 5, right: 11),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _IconMedallion(
            icon: isBroken
                ? Icons.heart_broken_rounded
                : Icons.local_fire_department_rounded,
            colors: isBroken
                ? const [Color(0xFFFF8A80), Color(0xFFB71C1C)]
                : const [Color(0xFFFFCA28), Color(0xFFE65100)],
          ),
          const SizedBox(width: 7),
          Text(
            '$streak',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: isBroken
                  ? Colors.white.withValues(alpha: 0.65)
                  : Colors.white,
              height: 1.0,
            ),
          ),
          if (freezeCount > 0) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.ac_unit_rounded,
              size: 12,
              color: Color(0xFF80E5FF),
            ),
          ],
        ],
      ),
    );
  }
}

/// Coins chip with the quick "+" free-coins affordance.
class GlassCoinsPill extends StatelessWidget {
  const GlassCoinsPill({
    super.key,
    required this.formattedCoins,
    required this.onTap,
  });

  final String formattedCoins;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _HudChip(
      onTap: onTap,
      borderColor: HomeHud.gold,
      padding: const EdgeInsets.only(left: 5, right: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _IconMedallion(
            icon: Icons.monetization_on_rounded,
            colors: [Color(0xFFFFF59D), Color(0xFFFFA000)],
            iconSize: 16,
          ),
          const SizedBox(width: 7),
          Text(
            formattedCoins,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1.0,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF69F0AE), Color(0xFF00C853)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Color(0xFF00301A),
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}

/// Player identity chip: avatar (with equipped frame), total stars, badge.
class GlassProfileStarsChip extends StatelessWidget {
  const GlassProfileStarsChip({
    super.key,
    required this.photoUrl,
    required this.frameType,
    required this.badgeType,
    required this.totalStars,
    required this.onTap,
  });

  final String photoUrl;
  final String frameType;
  final String badgeType;
  final int totalStars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _HudChip(
      onTap: onTap,
      padding: const EdgeInsets.only(left: 4, right: 11),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LeaderboardAvatarWidget(
            photoUrl: photoUrl,
            avatarEmoji: '🎮',
            radius: 14,
            frameType: frameType,
            fallbackBorderColor: HomeHud.hudBorder,
            fallbackBorderWidth: 1.4,
          ),
          const SizedBox(width: 8),
          const Icon(Icons.star_rounded, size: 15, color: HomeHud.gold),
          const SizedBox(width: 3),
          Text(
            totalStars.formatCompact,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1.0,
            ),
          ),
          if (badgeType != LeaderboardBadgeType.none.name) ...[
            const SizedBox(width: 6),
            LeaderboardBadgeChip(badgeType: badgeType, fontSize: 9),
          ],
        ],
      ),
    );
  }
}

/// Quiet "LEVEL 12" marker that sits directly above the CTA, flanked by
/// hairline rules. Replaces the old boxed pill that floated unattached
/// between the Play button and the dock.
class HomeLevelMarker extends StatelessWidget {
  const HomeLevelMarker({super.key, required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    Widget rule(bool fadeLeft) {
      return Expanded(
        child: Container(
          height: 1,
          constraints: const BoxConstraints(maxWidth: 54),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: fadeLeft ? Alignment.centerLeft : Alignment.centerRight,
              end: fadeLeft ? Alignment.centerRight : Alignment.centerLeft,
              colors: [
                HomeHud.hudBorder.withValues(alpha: 0.0),
                HomeHud.hudBorder.withValues(alpha: 0.5),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        rule(true),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            'LEVEL $level',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.0,
              color: Colors.white.withValues(alpha: 0.82),
              height: 1.0,
            ),
          ),
        ),
        rule(false),
      ],
    );
  }
}

/// The single saturated element on the screen: warm amber-gold 3D capsule CTA.
class GlassPlayNowButton extends StatelessWidget {
  const GlassPlayNowButton({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final button = PressableScale(
      onTap: onTap,
      pressedScale: 0.96,
      child: Container(
        // Bottom lip gives the capsule its physical 3D edge.
        padding: const EdgeInsets.only(bottom: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF9C3D00),
          borderRadius: BorderRadius.circular(34),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF9100).withValues(alpha: 0.38),
              blurRadius: 26,
              spreadRadius: -2,
              offset: const Offset(0, 6),
            ),
            const BoxShadow(
              color: Color(0x99000000),
              blurRadius: 14,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFFFFE082),
                Color(0xFFFFB300),
                Color(0xFFFF6D00),
              ],
              stops: [0.0, 0.5, 1.0],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: const Color(0xFFFFF8E1).withValues(alpha: 0.9),
              width: 1.6,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: -9,
                left: 22,
                right: 22,
                height: 18,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.45),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF4A1800).withValues(alpha: 0.16),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Color(0xFF3E1400),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'PLAY NOW',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF3E1400),
                        letterSpacing: 1.4,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (Get.testMode) return button;

    return RepaintBoundary(
      child: button
          .animate()
          .scale(duration: 400.ms, curve: Curves.easeOutBack)
          .animate(onPlay: (c) => c.repeat())
          .shimmer(
            delay: 2600.ms,
            duration: 1400.ms,
            color: Colors.white.withValues(alpha: 0.35),
          ),
    );
  }
}

/// Bottom dock tile. All tiles share one neutral cyan-tinted frame; the accent
/// colour now lives only in the icon medallion, so the dock reads as a single
/// bar instead of four differently-framed boxes.
class GlassHomeDockCard extends StatelessWidget {
  const GlassHomeDockCard({
    super.key,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.hasBadge = false,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final bool hasBadge;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      pressedScale: 0.93,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 9),
            decoration: BoxDecoration(
              gradient: HomeHud.panelGradient(opacity: 0.90),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: HomeHud.hudBorder.withValues(alpha: 0.28),
                width: 1.1,
              ),
              boxShadow: HomeHud.softShadow,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.16),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.55),
                      width: 1.1,
                    ),
                  ),
                  child: Icon(icon, color: accentColor, size: 18),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white.withValues(alpha: 0.9),
                      letterSpacing: 0.2,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (hasBadge)
            Positioned(
              top: -3,
              right: -2,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFF3D00),
                  border: Border.all(color: Colors.white, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF3D00).withValues(alpha: 0.7),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
