import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/number_formatter.dart';

/// Cyber-glass choice dialog letting players activate an in-game power-up
/// using Coins (works offline too) or by watching a Rewarded Ad.
class PowerUpChoiceDialog extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final int coinCost;
  final int packCount;
  final VoidCallback? onUsePack;
  final VoidCallback onUseCoins;
  final VoidCallback onWatchAd;

  const PowerUpChoiceDialog({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.coinCost,
    this.packCount = 0,
    this.onUsePack,
    required this.onUseCoins,
    required this.onWatchAd,
  });

  @override
  Widget build(BuildContext context) {
    final currentCoins = StorageService.to.coins.value;
    final hasEnoughCoins = currentCoins >= coinCost;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF0E2547),
              Color(0xFF08162D),
              Color(0xFF040D1B),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.65),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.25),
              blurRadius: 28,
              spreadRadius: 2,
            ),
            const BoxShadow(
              color: Colors.black87,
              blurRadius: 20,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Icon Badge
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor.withValues(alpha: 0.16),
                  border: Border.all(color: accentColor, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.35),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: Icon(icon, color: accentColor, size: 30),
              ),

              const SizedBox(height: 14),

              // Title
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // Description
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.8),
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 14),

              // Current Balance Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.35),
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
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Your Coins: ${currentCoins.formatCompact}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFFFE57F),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Option 0: Use Booster Pack Inventory (if player owns packs)
              if (packCount > 0 && onUsePack != null) ...[
                GestureDetector(
                  onTap: () {
                    AudioService.to.playButtonClick();
                    Get.back();
                    onUsePack!();
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFAB47BC), Color(0xFF7C4DFF)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF7C4DFF).withValues(alpha: 0.38),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.inventory_2_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'USE PACK ($packCount LEFT)',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Option 1: Pay with Coins
              Opacity(
                opacity: hasEnoughCoins ? 1.0 : 0.55,
                child: GestureDetector(
                  onTap: () {
                    AudioService.to.playButtonClick();
                    if (!hasEnoughCoins) {
                      Get.snackbar(
                        'Not Enough Coins',
                        'You need $coinCost coins (you have $currentCoins). Watch an ad instead!',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor: const Color(0xFF143767),
                        colorText: Colors.white,
                        duration: const Duration(seconds: 2),
                      );
                      return;
                    }
                    Get.back();
                    onUseCoins();
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: hasEnoughCoins
                            ? [const Color(0xFFFFD54F), const Color(0xFFFF9100)]
                            : [Colors.grey.shade700, Colors.grey.shade800],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: hasEnoughCoins
                          ? [
                              BoxShadow(
                                color: const Color(0xFFFFB300).withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.monetization_on_rounded,
                            color: hasEnoughCoins ? const Color(0xFF331B00) : Colors.white70,
                            size: 21,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'USE $coinCost COINS',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: hasEnoughCoins ? const Color(0xFF331B00) : Colors.white70,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Option 2: Watch Ad
              GestureDetector(
                onTap: () {
                  AudioService.to.playButtonClick();
                  Get.back();
                  onWatchAd();
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00E676), Color(0xFF00B0FF)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00E5FF).withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.play_circle_filled_rounded,
                          color: Color(0xFF002233),
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'WATCH AD (FREE)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF002233),
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              TextButton(
                onPressed: () {
                  AudioService.to.playButtonClick();
                  Get.back();
                },
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().scale(duration: 240.ms, curve: Curves.easeOutBack).fadeIn(duration: 180.ms);
  }
}
