import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/ads_service.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/widgets/internet_required_dialog.dart';

/// Victory celebration popup modal
class VictoryDialog extends StatefulWidget {
  final int levelId;
  final int stars;
  final int baseCoins;
  final VoidCallback onNextLevel;
  final VoidCallback onRestart;
  final VoidCallback onHome;
  final bool showNextLevel;
  final bool showReplay;
  final bool isTutorial;
  final bool showCoins;
  final String homeLabel;
  final String title;
  final String subtitle;

  const VictoryDialog({
    super.key,
    required this.levelId,
    required this.stars,
    required this.baseCoins,
    required this.onNextLevel,
    required this.onRestart,
    required this.onHome,
    this.showNextLevel = true,
    this.showReplay = true,
    this.isTutorial = false,
    bool? showCoins,
    this.homeLabel = 'Levels',
    this.title = 'VICTORY!',
    String? subtitle,
  })  : showCoins = showCoins ?? (!isTutorial && baseCoins > 0),
        subtitle = subtitle ?? 'Level $levelId Cleared';

  @override
  State<VictoryDialog> createState() => _VictoryDialogState();
}

class _VictoryDialogState extends State<VictoryDialog> {
  bool _coinsClaimed = false;
  bool _doubleCoinsClaimed = false;
  bool _isProcessingAd = false;
  late int _totalEarnedCoins;

  @override
  void initState() {
    super.initState();
    _totalEarnedCoins = widget.baseCoins;
  }

  void _claimBaseCoinsIfNeeded() {
    if (!_coinsClaimed && widget.baseCoins > 0) {
      _coinsClaimed = true;
      StorageService.to.addCoins(widget.baseCoins);
    }
  }

  Future<void> _onDoubleCoinsPressed() async {
    if (_doubleCoinsClaimed || _isProcessingAd || widget.baseCoins <= 0) return;

    final hasInternet = await AdsService.to.checkInternetConnection();
    if (!hasInternet) {
      InternetRequiredDialog.show(
        title: 'Internet Required',
        message: 'An internet connection is required to watch the ad and double your coins (2x). Please connect to the internet and try again.',
      );
      return;
    }

    setState(() {
      _isProcessingAd = true;
    });
    AudioService.to.playButtonClick();

    AdsService.to.showRewardedAd(
      customOfflineMessage: 'An internet connection is required to watch the ad and double your coins (2x). Please connect to the internet and try again.',
      onUserEarnedReward: (reward) {
        // Pay out BEFORE touching the widget: if this dialog was disposed while
        // the fullscreen ad was playing, bailing out on `mounted` would cost the
        // player the 2x coins they just earned.
        //
        // dispose() calls _claimBaseCoinsIfNeeded(), so the base payout may have
        // already gone out by now. _coinsClaimed tells us which case we are in,
        // and we top up accordingly so the player always ends up with exactly
        // 2x and never 3x.
        if (_doubleCoinsClaimed) return;
        final basePaidAlready = _coinsClaimed;
        _doubleCoinsClaimed = true;
        _coinsClaimed = true;
        StorageService.to.addCoins(
          basePaidAlready ? widget.baseCoins : widget.baseCoins * 2,
        );

        if (!mounted) return;
        setState(() {
          _isProcessingAd = false;
          _totalEarnedCoins = widget.baseCoins * 2;
        });
      },
      onAdClosed: () {
        if (mounted) {
          setState(() {
            _isProcessingAd = false;
          });
        }
      },
      onAdFailed: () {
        if (mounted) {
          setState(() {
            _isProcessingAd = false;
          });
        }
      },
    );
  }

  void _handleNavigation(VoidCallback callback) {
    AudioService.to.playButtonClick();
    _claimBaseCoinsIfNeeded();
    if (Get.isSnackbarOpen) Get.closeAllSnackbars();
    Get.back();
    callback();
  }

  @override
  void dispose() {
    _claimBaseCoinsIfNeeded();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(
          color: AppColors.backgroundMid.withAlpha(245),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.primaryCyan.withAlpha(120), width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryCyan.withAlpha(60),
              blurRadius: 28,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title
            FittedBox(
              fit: BoxFit.scaleDown,
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Color(0xFFFFD700), Color(0xFFFF9100)],
                ).createShader(bounds),
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 2.0,
                  ),
                ),
              ),
            ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),

            const SizedBox(height: 8),

            Text(
              widget.subtitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 20),

            // Stars Row (1 to 3 animated stars)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                final isEarned = index < widget.stars;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.star_rounded,
                    size: 48,
                    color: isEarned ? const Color(0xFFFFD700) : Colors.white24,
                  )
                      .animate(delay: (200 + index * 180).ms)
                      .scale(duration: 350.ms, curve: Curves.easeOutBack),
                );
              }),
            ),

            if (widget.showCoins) ...[
              const SizedBox(height: 24),

              // Coins earned badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: AppTheme.glassBox(
                  color: AppColors.glassFillHeavy,
                  borderRadius: 16,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.monetization_on_rounded, color: Color(0xFFFFD700), size: 28),
                      const SizedBox(width: 8),
                      Text(
                        '+${_totalEarnedCoins.formatCompact} Coins',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _doubleCoinsClaimed ? const Color(0xFFFFD700) : AppColors.textPrimary,
                        ),
                      ),
                      if (_doubleCoinsClaimed) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF9100),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '2X',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ] else ...[
              const SizedBox(height: 28),
            ],

            // Double Coins Button (only shown if coins were earned and not yet claimed)
            if (!_doubleCoinsClaimed && widget.baseCoins > 0)
              GestureDetector(
                onTap: _isProcessingAd ? null : _onDoubleCoinsPressed,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isProcessingAd
                          ? [Colors.grey, Colors.grey.shade700]
                          : [const Color(0xFFFF9100), const Color(0xFFFF5722)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.orange.withAlpha(100),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isProcessingAd ? Icons.hourglass_top_rounded : Icons.video_collection_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isProcessingAd ? 'Loading Ad...' : 'Watch Ad • 2x Coins',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                    begin: const Offset(0.97, 0.97),
                    end: const Offset(1.03, 1.03),
                    duration: 800.ms,
                  ),

            const SizedBox(height: 14),

            // Next Level Button
            if (widget.showNextLevel)
              GestureDetector(
                onTap: () => _handleNavigation(widget.onNextLevel),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
                  decoration: AppTheme.gradientButtonBox(),
                  child: const Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'NEXT LEVEL',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF002244),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            SizedBox(height: widget.showNextLevel ? 12 : 0),

            // Restart & Level Select Row
            Row(
              children: [
                if (widget.showReplay)
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white38),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      ),
                      onPressed: () => _handleNavigation(widget.onRestart),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.replay_rounded, size: 18, color: Colors.white),
                            SizedBox(width: 6),
                            Text('Replay', maxLines: 1, style: TextStyle(color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (widget.showReplay) const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white38),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                    ),
                    onPressed: () => _handleNavigation(widget.onHome),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.grid_view_rounded, size: 18, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(widget.homeLabel, maxLines: 1, style: const TextStyle(color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          ),
        ),
      ),
      ),
    );
  }
}
