import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/utils/haptic_feedback_helper.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/widgets/free_coins_dialog.dart';
import '../../core/widgets/google_features_dialog.dart';
import 'home_controller.dart';
import 'widgets/home_animated_background.dart';
import 'widgets/home_glass_widgets.dart';

/// Main Menu Screen showcasing the illustrated artwork framed by crisp Cyber-Glass HUD & controls
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver {
  late final HomeController controller;
  bool _isPromoCheckPending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController(), permanent: true);

    _checkAndShowGooglePromo();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAndShowGooglePromo();
    }
  }

  bool get _isGoogleLoggedIn {
    final storage = controller.storage;
    if (storage.userEmail.value.isNotEmpty) return true;
    return Get.isRegistered<FirebaseService>() && FirebaseService.to.isUserLoggedIn;
  }

  void _checkAndShowGooglePromo() {
    final storage = controller.storage;
    if (!storage.shouldShowGooglePromo(isLoggedIn: _isGoogleLoggedIn)) {
      return;
    }
    if (_isPromoCheckPending || (Get.isDialogOpen ?? false)) {
      return;
    }

    _isPromoCheckPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted) return;
        await Future.delayed(const Duration(milliseconds: 650));
        if (!mounted) return;
        final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
        if (!_isGoogleLoggedIn &&
            isCurrentRoute &&
            !(Get.isDialogOpen ?? false) &&
            storage.shouldShowGooglePromo(isLoggedIn: false)) {
          await storage.setGooglePromoShown();
          if (mounted) {
            Get.dialog(
              const GoogleFeaturesDialog(),
              barrierDismissible: true,
            );
          }
        }
      } finally {
        _isPromoCheckPending = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final storage = controller.storage;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _showExitDialog();
      },
      child: Scaffold(
        body: Obx(() {
          final streak = storage.dailyStreak.value;
          final isStreakBroken = storage.isStreakBroken();
          final freezeCount = storage.streakFreezeCount.value;
          final formattedCoins = storage.coins.value.formatCompact;
          final photoUrl = storage.userPhotoUrl.value;
          final frameType = storage.equippedLeaderboardFrame.value;
          final badgeType = storage.equippedLeaderboardBadge.value;
          final totalStars = storage.totalStarsCollected;
          final unlockedLevel = storage.unlockedLevel.value;
          final dailyClaimable = storage.isDailyRewardClaimable();

          return Stack(
            fit: StackFit.expand,
            children: [
              // Pure-Flutter animated scenic backdrop (no asset image)
              const Positioned.fill(
                child: HomeAnimatedBackground(),
              ),
              Container(
                // Soft top & bottom gradient scrims so HUD & Dock pop with high contrast
                // while keeping the central animated title & pouring bottles crystal-clear
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF050E1B).withValues(alpha: 0.56),
                      const Color(0xFF050E1B).withValues(alpha: 0.02),
                      const Color(0xFF050E1B).withValues(alpha: 0.06),
                      const Color(0xFF040C18).withValues(alpha: 0.90),
                    ],
                    stops: const [0.0, 0.14, 0.67, 1.0],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: IntrinsicHeight(
                          child: Column(
                            children: [
                              // Single unified HUD band: identity on the left,
                              // the two resource counters on the right. The whole
                              // row scales as one unit on narrow phones so every
                              // chip keeps the same text size and baseline.
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 14,
                                  right: 14,
                                  top: 10,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    // Identity group
                                    Flexible(
                                      flex: 4,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: GlassProfileStarsChip(
                                          photoUrl: photoUrl,
                                          frameType: frameType,
                                          badgeType: badgeType,
                                          totalStars: totalStars,
                                          onTap:
                                              controller.onLeaderboardPressed,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    // Resource group — scaled as one unit so the
                                    // streak and coin chips always match.
                                    Flexible(
                                      flex: 7,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            GlassStreakPill(
                                              streak: streak,
                                              isBroken: isStreakBroken,
                                              freezeCount: freezeCount,
                                              onTap: controller
                                                  .onDailyRewardPressed,
                                            ),
                                            const SizedBox(width: 8),
                                            GlassCoinsPill(
                                              formattedCoins: formattedCoins,
                                              onTap: () {
                                                AudioService.to
                                                    .playButtonClick();
                                                Get.dialog(
                                                  const FreeCoinsDialog(),
                                                  barrierDismissible: true,
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Open middle canvas showcasing animated title & pouring bottles
                              const Spacer(),

                              // Level marker reads as the CTA's caption instead
                              // of floating as an unattached pill.
                              HomeLevelMarker(level: unlockedLevel),

                              const SizedBox(height: 10),

                              // Main Play CTA Button (high-contrast Amber-Gold)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 42,
                                ),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 276,
                                  ),
                                  child: GlassPlayNowButton(
                                    onTap: controller.onPlayPressed,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 18),

                              // Bottom dock: Levels, Shop, Daily, Ranks, Settings
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: GlassHomeDockCard(
                                        label: 'Levels',
                                        icon: Icons.grid_view_rounded,
                                        accentColor: const Color(0xFF00E5FF),
                                        onTap: controller.onLevelSelectPressed,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: GlassHomeDockCard(
                                        label: 'Shop',
                                        icon: Icons.storefront_rounded,
                                        accentColor: const Color(0xFFFFD54F),
                                        onTap: controller.onShopPressed,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: GlassHomeDockCard(
                                        label: 'Daily',
                                        icon: Icons.calendar_month_rounded,
                                        accentColor: const Color(0xFF00E676),
                                        hasBadge: dailyClaimable,
                                        onTap: controller.onDailyRewardPressed,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: GlassHomeDockCard(
                                        label: 'Ranks',
                                        icon: Icons.emoji_events_rounded,
                                        accentColor: const Color(0xFFFFD700),
                                        onTap: controller.onLeaderboardPressed,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: GlassHomeDockCard(
                                        label: 'Settings',
                                        icon: Icons.settings_rounded,
                                        accentColor: const Color(0xFF90CAF9),
                                        onTap: controller.onSettingsPressed,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 14),

                              // AdMob Banner at bottom of home screen
                              controller.ads.getHomeBannerWidget(),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              ),
            ],
          );
        }),
      ),
    );
  }

  /// Show exit confirmation dialog on back press
  Future<void> _showExitDialog() async {
    AudioService.to.playButtonClick();
    HapticFeedbackHelper.selectionClick();

    final shouldExit = await Get.dialog<bool>(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF0E223D),
                Color(0xFF071324),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.55),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.2),
                blurRadius: 24,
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
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFF5252).withValues(alpha: 0.15),
                    border: Border.all(
                      color: const Color(0xFFFF5252),
                      width: 1.8,
                    ),
                  ),
                  child: const Icon(
                    Icons.exit_to_app_rounded,
                    color: Color(0xFFFF8A8A),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 16),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Exit Game?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Are you sure you want to quit Water Sort Puzzle?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.78),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          AudioService.to.playButtonClick();
                          Get.back(result: false);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF00E5FF), Color(0xFF0088FF)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Stay',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF001E3C),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          AudioService.to.playButtonClick();
                          Get.back(result: true);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF5252).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFFF5252).withValues(alpha: 0.7),
                            ),
                          ),
                          child: const Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Exit',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFFF8A8A),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ).animate().scale(duration: 240.ms, curve: Curves.easeOutBack).fadeIn(duration: 180.ms),
      ),
      barrierDismissible: true,
    );

    if (shouldExit == true) {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await SystemNavigator.pop();
      }
    }
  }
}
