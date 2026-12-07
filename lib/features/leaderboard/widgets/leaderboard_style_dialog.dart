import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/number_formatter.dart';
import '../leaderboard_controller.dart';

class LeaderboardFrameVisual {
  final Color borderColor;
  final List<Color>? gradientColors;
  final double borderWidth;
  final List<BoxShadow> shadows;

  const LeaderboardFrameVisual({
    required this.borderColor,
    this.gradientColors,
    required this.borderWidth,
    required this.shadows,
  });
}

LeaderboardFrameType parseLeaderboardFrame(String raw) {
  return LeaderboardFrameType.values.firstWhere(
    (e) => e.name == raw,
    orElse: () => LeaderboardFrameType.classic,
  );
}

LeaderboardBadgeType parseLeaderboardBadge(String raw) {
  return LeaderboardBadgeType.values.firstWhere(
    (e) => e.name == raw,
    orElse: () => LeaderboardBadgeType.none,
  );
}

LeaderboardFrameVisual leaderboardFrameVisualFor(
  String frameName, {
  required Color fallbackBorderColor,
  double fallbackBorderWidth = 1.5,
  List<BoxShadow>? fallbackShadows,
}) {
  final frame = parseLeaderboardFrame(frameName);
  switch (frame) {
    case LeaderboardFrameType.classic:
      return LeaderboardFrameVisual(
        borderColor: fallbackBorderColor,
        borderWidth: fallbackBorderWidth,
        shadows: fallbackShadows ?? const [],
      );
    case LeaderboardFrameType.cyan:
      return LeaderboardFrameVisual(
        borderColor: const Color(0xFF00E5FF),
        gradientColors: const [Color(0xFF00E5FF), Color(0xFF0072FF)],
        borderWidth: 2.6,
        shadows: [
          BoxShadow(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.65),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      );
    case LeaderboardFrameType.gold:
      return LeaderboardFrameVisual(
        borderColor: const Color(0xFFFFD700),
        gradientColors: const [Color(0xFFFFF176), Color(0xFFFFB300)],
        borderWidth: 2.8,
        shadows: [
          BoxShadow(
            color: const Color(0xFFFFD700).withValues(alpha: 0.65),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      );
    case LeaderboardFrameType.ember:
      return LeaderboardFrameVisual(
        borderColor: const Color(0xFFFF5252),
        gradientColors: const [Color(0xFFFF8A65), Color(0xFFD50000)],
        borderWidth: 2.8,
        shadows: [
          BoxShadow(
            color: const Color(0xFFFF5252).withValues(alpha: 0.68),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      );
    case LeaderboardFrameType.diamond:
      return LeaderboardFrameVisual(
        borderColor: const Color(0xFF80E5FF),
        gradientColors: const [
          Color(0xFF80E5FF),
          Color(0xFFE040FB),
          Color(0xFF7C4DFF),
        ],
        borderWidth: 3.0,
        shadows: [
          BoxShadow(
            color: const Color(0xFF80E5FF).withValues(alpha: 0.6),
            blurRadius: 14,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: const Color(0xFFE040FB).withValues(alpha: 0.45),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      );
  }
}

class LeaderboardAvatarWidget extends StatelessWidget {
  final String photoUrl;
  final String avatarEmoji;
  final double radius;
  final String frameType;
  final Color fallbackBorderColor;
  final double fallbackBorderWidth;
  final List<BoxShadow>? fallbackShadows;

  const LeaderboardAvatarWidget({
    super.key,
    required this.photoUrl,
    this.avatarEmoji = '',
    required this.radius,
    this.frameType = 'classic',
    required this.fallbackBorderColor,
    this.fallbackBorderWidth = 2.0,
    this.fallbackShadows,
  });

  @override
  Widget build(BuildContext context) {
    final visual = leaderboardFrameVisualFor(
      frameType,
      fallbackBorderColor: fallbackBorderColor,
      fallbackBorderWidth: fallbackBorderWidth,
      fallbackShadows: fallbackShadows,
    );

    final ringSize = radius * 2;

    if (visual.gradientColors != null) {
      return Container(
        width: ringSize,
        height: ringSize,
        padding: EdgeInsets.all(visual.borderWidth),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: visual.gradientColors!,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: visual.shadows,
        ),
        child: Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF082245),
          ),
          child: ClipOval(
            child: _buildPhotoContent(visual.borderColor),
          ),
        ),
      );
    }

    return Container(
      width: ringSize,
      height: ringSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: visual.borderColor,
          width: visual.borderWidth,
        ),
        boxShadow: visual.shadows,
        color: const Color(0xFF082245),
      ),
      child: ClipOval(
        child: _buildPhotoContent(visual.borderColor),
      ),
    );
  }

  Widget _buildPhotoContent(Color loaderColor) {
    if (photoUrl.isNotEmpty) {
      return Image.network(
        photoUrl,
        width: radius * 2,
        height: radius * 2,
        cacheWidth: (radius * 2 * 3).round(),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Center(
          child: avatarEmoji.isNotEmpty
              ? Text(avatarEmoji, style: TextStyle(fontSize: radius * 1.05))
              : Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: radius * 1.1,
                ),
        ),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Center(
            child: SizedBox(
              width: radius * 0.8,
              height: radius * 0.8,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(loaderColor),
              ),
            ),
          );
        },
      );
    }

    return Center(
      child: avatarEmoji.isNotEmpty
          ? Text(avatarEmoji, style: TextStyle(fontSize: radius * 1.05))
          : Icon(
              Icons.person_rounded,
              color: Colors.white70,
              size: radius * 1.1,
            ),
    );
  }
}

class LeaderboardBadgeChip extends StatelessWidget {
  final String badgeType;
  final double fontSize;

  const LeaderboardBadgeChip({
    super.key,
    required this.badgeType,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    final badge = parseLeaderboardBadge(badgeType);
    if (badge == LeaderboardBadgeType.none || badge.iconEmoji.isEmpty) {
      return const SizedBox.shrink();
    }

    final Color bgTint = switch (badge) {
      LeaderboardBadgeType.starAce => const Color(0xFFFFD700),
      LeaderboardBadgeType.aquaMaster => const Color(0xFF00E5FF),
      LeaderboardBadgeType.grandChamp => const Color(0xFFFF9100),
      LeaderboardBadgeType.none => Colors.white,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: bgTint.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: bgTint.withValues(alpha: 0.75),
          width: 0.9,
        ),
      ),
      child: Text(
        badge.iconEmoji,
        style: TextStyle(fontSize: fontSize, height: 1.05),
      ),
    );
  }
}

class LeaderboardStyleDialog extends StatefulWidget {
  const LeaderboardStyleDialog({super.key});

  @override
  State<LeaderboardStyleDialog> createState() => _LeaderboardStyleDialogState();
}

class _LeaderboardStyleDialogState extends State<LeaderboardStyleDialog> {
  int _selectedTab = 0; // 0 = Frames, 1 = Badges

  Future<void> _onFrameTap(LeaderboardFrameType frame) async {
    final storage = StorageService.to;
    AudioService.to.playButtonClick();

    if (storage.unlockedLeaderboardFrames.contains(frame.name)) {
      await storage.equipLeaderboardFrame(frame.name);
      if (Get.isRegistered<LeaderboardController>()) {
        Get.find<LeaderboardController>().syncCurrentUserStyle();
      }
      return;
    }

    final success = await storage.buyAndUnlockLeaderboardFrame(frame);
    if (!success) {
      Get.snackbar(
        'Not Enough Coins',
        'You need ${frame.price} coins for ${frame.title}.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF143767),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return;
    }

    AudioService.to.playWinSound();
    if (Get.isRegistered<LeaderboardController>()) {
      Get.find<LeaderboardController>().syncCurrentUserStyle();
    }
  }

  Future<void> _onBadgeTap(LeaderboardBadgeType badge) async {
    final storage = StorageService.to;
    AudioService.to.playButtonClick();

    if (storage.unlockedLeaderboardBadges.contains(badge.name)) {
      await storage.equipLeaderboardBadge(badge.name);
      if (Get.isRegistered<LeaderboardController>()) {
        Get.find<LeaderboardController>().syncCurrentUserStyle();
      }
      return;
    }

    final success = await storage.buyAndUnlockLeaderboardBadge(badge);
    if (!success) {
      Get.snackbar(
        'Not Enough Coins',
        'You need ${badge.price} coins for ${badge.title}.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF143767),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return;
    }

    AudioService.to.playWinSound();
    if (Get.isRegistered<LeaderboardController>()) {
      Get.find<LeaderboardController>().syncCurrentUserStyle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService.to;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0E223D), Color(0xFF071528)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.7),
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.22),
                blurRadius: 24,
                spreadRadius: 1,
              ),
              const BoxShadow(
                color: Colors.black87,
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Obx(() {
            final coins = storage.coins.value;
            final equippedFrame = storage.equippedLeaderboardFrame.value;
            final equippedBadge = storage.equippedLeaderboardBadge.value;
            final unlockedFrames = storage.unlockedLeaderboardFrames;
            final unlockedBadges = storage.unlockedLeaderboardBadges;
            final userName = storage.getOrCreateUserName();
            final photoUrl = storage.userPhotoUrl.value;

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Row(
                    children: [
                      const Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'PROFILE STYLE',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 94),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFFFD700).withValues(alpha: 0.6),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.monetization_on_rounded,
                                  color: Color(0xFFFFD700),
                                  size: 15,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  coins.formatCompact,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          AudioService.to.playButtonClick();
                          Navigator.of(context).pop();
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Live Preview Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF143564), Color(0xFF0B2040)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        LeaderboardAvatarWidget(
                          photoUrl: photoUrl,
                          avatarEmoji: '🎮',
                          radius: 22,
                          frameType: equippedFrame,
                          fallbackBorderColor: const Color(0xFF00E5FF),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      userName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: equippedBadge ==
                                                LeaderboardBadgeType
                                                    .grandChamp.name
                                            ? const Color(0xFFFFD54F)
                                            : Colors.white,
                                      ),
                                    ),
                                  ),
                                  if (equippedBadge !=
                                      LeaderboardBadgeType.none.name) ...[
                                    const SizedBox(width: 6),
                                    LeaderboardBadgeChip(
                                      badgeType: equippedBadge,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${parseLeaderboardFrame(equippedFrame).title} • ${parseLeaderboardBadge(equippedBadge).title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.72),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Segmented Tabs (Frames | Badges)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF061325),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildTabButton(
                            label: 'Avatar Frames',
                            isSelected: _selectedTab == 0,
                            onTap: () {
                              AudioService.to.playButtonClick();
                              setState(() => _selectedTab = 0);
                            },
                          ),
                        ),
                        Expanded(
                          child: _buildTabButton(
                            label: 'Name Badges',
                            isSelected: _selectedTab == 1,
                            onTap: () {
                              AudioService.to.playButtonClick();
                              setState(() => _selectedTab = 1);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (_selectedTab == 0)
                    ...LeaderboardFrameType.values.map((frame) {
                      final isUnlocked = unlockedFrames.contains(frame.name);
                      final isEquipped = equippedFrame == frame.name;
                      return _buildFrameItem(
                        frame: frame,
                        isUnlocked: isUnlocked,
                        isEquipped: isEquipped,
                        canAfford: coins >= frame.price,
                        photoUrl: photoUrl,
                        onTap: () => _onFrameTap(frame),
                      );
                    })
                  else
                    ...LeaderboardBadgeType.values.map((badge) {
                      final isUnlocked = unlockedBadges.contains(badge.name);
                      final isEquipped = equippedBadge == badge.name;
                      return _buildBadgeItem(
                        badge: badge,
                        isUnlocked: isUnlocked,
                        isEquipped: isEquipped,
                        canAfford: coins >= badge.price,
                        onTap: () => _onBadgeTap(badge),
                      );
                    }),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF00E5FF), Color(0xFF0072FF)],
                )
              : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: isSelected ? Colors.white : Colors.white60,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFrameItem({
    required LeaderboardFrameType frame,
    required bool isUnlocked,
    required bool isEquipped,
    required bool canAfford,
    required String photoUrl,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isEquipped
              ? const Color(0xFF00E5FF).withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isEquipped
                ? const Color(0xFF00E5FF)
                : Colors.white.withValues(alpha: 0.1),
            width: isEquipped ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            LeaderboardAvatarWidget(
              photoUrl: photoUrl,
              avatarEmoji: '🎮',
              radius: 17,
              frameType: frame.name,
              fallbackBorderColor: Colors.white30,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    frame.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    frame.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Colors.white.withValues(alpha: 0.68),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildStatusPill(
              isEquipped: isEquipped,
              isUnlocked: isUnlocked,
              price: frame.price,
              canAfford: canAfford,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadgeItem({
    required LeaderboardBadgeType badge,
    required bool isUnlocked,
    required bool isEquipped,
    required bool canAfford,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isEquipped
              ? const Color(0xFF00E5FF).withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isEquipped
                ? const Color(0xFF00E5FF)
                : Colors.white.withValues(alpha: 0.1),
            width: isEquipped ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF0B1E38),
                border: Border.all(color: Colors.white24),
              ),
              child: Center(
                child: Text(
                  badge.iconEmoji.isEmpty ? '—' : badge.iconEmoji,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    badge.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    badge.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Colors.white.withValues(alpha: 0.68),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildStatusPill(
              isEquipped: isEquipped,
              isUnlocked: isUnlocked,
              price: badge.price,
              canAfford: canAfford,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill({
    required bool isEquipped,
    required bool isUnlocked,
    required int price,
    required bool canAfford,
  }) {
    if (isEquipped) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF00E676),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'EQUIPPED',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: Colors.black,
          ),
        ),
      );
    }

    if (isUnlocked) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF00E5FF).withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF00E5FF)),
        ),
        child: const Text(
          'EQUIP',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: Color(0xFF00E5FF),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: canAfford
              ? [const Color(0xFFFFD54F), const Color(0xFFFF9100)]
              : [Colors.grey.shade700, Colors.grey.shade800],
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.monetization_on_rounded,
            size: 12,
            color: canAfford ? const Color(0xFF331B00) : Colors.white70,
          ),
          const SizedBox(width: 3),
          Text(
            price.formatCompact,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: canAfford ? const Color(0xFF331B00) : Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}
