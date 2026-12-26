import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/ads_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/widgets/app_screen_background.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/haptic_feedback_helper.dart';
import 'controllers/game_controller.dart';
import 'models/bottle.dart';
import 'widgets/bottle_widget.dart';
import 'widgets/candy_land_scene_backdrop.dart';
import 'widgets/celebration_overlay.dart';
import 'widgets/cozy_studio_scene_backdrop.dart';
import 'widgets/ice_ocean_scene_backdrop.dart';
import 'widgets/pour_stream_overlay.dart';
import 'widgets/sakura_night_scene_backdrop.dart';
import 'widgets/underwater_scene_backdrop.dart';
import 'widgets/waterfall_valley_scene_backdrop.dart';

class GameView extends StatefulWidget {
  final int? levelId;
  final bool isTutorial;
  final bool fromLevels;

  const GameView({
    super.key,
    this.levelId,
    this.isTutorial = false,
    this.fromLevels = false,
  });

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  late final GameController controller;
  bool _isExitDialogOpen = false;

  // Two-finger pinch-to-zoom state
  final TransformationController _zoomController = TransformationController();
  final Set<int> _activePointers = <int>{};
  Matrix4 _lastValidZoomMatrix = Matrix4.identity();
  double _currentZoomScale = 1.0;
  bool _suppressTapAfterPinch = false;

  // First-time two-finger zoom hint state (persisted locally in StorageService)
  bool _showZoomHint = false;
  Timer? _zoomHintTimer;
  Worker? _levelChangeWorker;

  @override
  void initState() {
    super.initState();
    final effectiveLevelId = widget.levelId ?? StorageService.to.currentLevel.value;
    if (Get.isRegistered<GameController>()) {
      Get.delete<GameController>();
    }
    controller = Get.put(GameController(
      initialLevelId: effectiveLevelId,
      isTutorial: widget.isTutorial,
      fromLevels: widget.fromLevels,
    ));

    _levelChangeWorker = ever(controller.levelId, (_) => _resetZoom());

    if (!widget.isTutorial && !StorageService.to.hasZoomHintBeenShown()) {
      _showZoomHint = true;
      StorageService.to.setZoomHintShown();
      _zoomHintTimer = Timer(const Duration(seconds: 7), () {
        if (mounted && _showZoomHint) {
          setState(() {
            _showZoomHint = false;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _zoomHintTimer?.cancel();
    _levelChangeWorker?.dispose();
    _zoomController.dispose();
    if (Get.isRegistered<GameController>() &&
        identical(Get.find<GameController>(), controller)) {
      Get.delete<GameController>();
    }
    super.dispose();
  }

  void _resetZoom() {
    _zoomController.value = Matrix4.identity();
    _lastValidZoomMatrix = Matrix4.identity();
    if (_currentZoomScale != 1.0 && mounted) {
      setState(() {
        _currentZoomScale = 1.0;
      });
    } else {
      _currentZoomScale = 1.0;
    }
  }

  void _dismissZoomHint() {
    _zoomHintTimer?.cancel();
    if (_showZoomHint && mounted) {
      setState(() {
        _showZoomHint = false;
      });
    }
  }

  Future<void> _handleBackPress() async {
    if (_isExitDialogOpen ||
        (Get.isDialogOpen ?? false) ||
        controller.isPouring.value ||
        controller.isGameWon.value) {
      return;
    }

    AudioService.to.playButtonClick();
    HapticFeedbackHelper.selectionClick();
    _isExitDialogOpen = true;

    try {
      final shouldExit = await Get.dialog<bool>(
        _ExitGameDialog(
          isTutorial: widget.isTutorial,
          levelId: controller.levelId.value,
        ),
        barrierDismissible: true,
      );

      if (shouldExit == true && mounted) {
        if (widget.isTutorial) {
          Get.offAllNamed('/home');
        } else {
          Get.back();
        }
      }
    } finally {
      _isExitDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService.to;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
      body: Obx(() {
        final currentSkin = storage.equippedBottleSkin.value;
        final currentShape = storage.equippedBottleShape.value;
        final currentBg = storage.equippedBackground.value;
        final appTheme = storage.activeAppBackgroundTheme;
        final appPalette = AppScreenBackground.paletteFor(appTheme);
        final currentEffect = storage.equippedEffectStyle.value;
        final difficultyText = controller.difficulty.value;
        final moveHistoryCount = controller.moveHistory.length;
        final isGameWon = controller.isGameWon.value;
        final extraBottleDisabled = controller.extraBottleDisabled;
        final hintCount = controller.hintUsedCount.value;
        final hasHiddenLayers = controller.hasHiddenLayers;
        final hintPackCount = storage.hintPackCount.value;
        final bottlePackCount = storage.extraBottlePackCount.value;
        final revealPackCount = storage.revealPackCount.value;

        final isCoralReef = currentBg == BackgroundThemeType.coralReef.name;
        final isIceOcean = currentBg == BackgroundThemeType.iceOcean.name;
        final isCozyStudio = currentBg == BackgroundThemeType.cozyStudio.name;
        final isWaterfallValley =
            currentBg == BackgroundThemeType.waterfallValley.name;
        final isCandyLand = currentBg == BackgroundThemeType.candyLand.name;
        final isSakuraNight = currentBg == BackgroundThemeType.sakuraNight.name;
        final isCustomScene = isCoralReef ||
            isIceOcean ||
            isCozyStudio ||
            isWaterfallValley ||
            isCandyLand ||
            isSakuraNight;

        return Container(
          decoration: _buildBackgroundDecoration(currentBg, appPalette),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Animated underwater coral reef scene when Coral Reef theme is equipped
              if (isCoralReef) const UnderwaterSceneBackdrop(),

              // Animated arctic crystal cavern scene when Ice Ocean theme is equipped
              if (isIceOcean) const IceOceanSceneBackdrop(),

              if (isCozyStudio) const CozyStudioSceneBackdrop(),

              if (isWaterfallValley) const WaterfallValleySceneBackdrop(),

              if (isCandyLand) const CandyLandSceneBackdrop(),

              if (isSakuraNight) const SakuraNightSceneBackdrop(),

              SafeArea(
                child: Stack(
                  key: controller.gameStackKey,
                  children: [
                    // Animated floating particles for the default Classic Deep theme
                    if (!isCustomScene)
                      _FloatingParticlesBackground(accentColor: appPalette.accentColor),

                    // Vignette overlay for depth
                    _buildVignetteOverlay(isUnderwater: isCustomScene),

                    // Ambient stage light aura behind bottles
                    if (!isCustomScene) _buildAmbientStageLighting(appPalette),

                Column(
                  children: [
                    // Top App Bar with all Circular Action & Navigation Buttons
                    _buildTopBar(
                      context,
                      controller,
                      moveHistoryCount: moveHistoryCount,
                      isGameWon: isGameWon,
                      extraBottleDisabled: extraBottleDisabled,
                      hintCount: hintCount,
                      hasHiddenLayers: hasHiddenLayers,
                      hintPackCount: hintPackCount,
                      bottlePackCount: bottlePackCount,
                      revealPackCount: revealPackCount,
                    ),

                    const SizedBox(height: 4),

                    // Level label with 0.5 opacity
                    _buildLevelInfoPill(
                      levelId: controller.levelId.value,
                    ),

                    const SizedBox(height: 4),

                    // Middle Bottles Board with 2-finger pinch zoom & floating glass stage platform
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return Listener(
                            behavior: HitTestBehavior.translucent,
                            onPointerDown: (event) {
                              _activePointers.add(event.pointer);
                              if (_activePointers.length >= 2) {
                                _suppressTapAfterPinch = true;
                                if (_showZoomHint) {
                                  _dismissZoomHint();
                                }
                              }
                              if (mounted) setState(() {});
                            },
                            onPointerUp: (event) {
                              _activePointers.remove(event.pointer);
                              if (_activePointers.isEmpty && _suppressTapAfterPinch) {
                                WidgetsBinding.instance.addPostFrameCallback((_) {
                                  _suppressTapAfterPinch = false;
                                });
                              }
                              if (mounted) setState(() {});
                            },
                            onPointerCancel: (event) {
                              _activePointers.remove(event.pointer);
                              if (_activePointers.isEmpty && _suppressTapAfterPinch) {
                                WidgetsBinding.instance.addPostFrameCallback((_) {
                                  _suppressTapAfterPinch = false;
                                });
                              }
                              if (mounted) setState(() {});
                            },
                            child: InteractiveViewer(
                              transformationController: _zoomController,
                              clipBehavior: Clip.hardEdge,
                              minScale: 0.5,
                              maxScale: 2.5,
                              trackpadScrollCausesScale: false,
                              panEnabled: _activePointers.length >= 2 ||
                                  (_currentZoomScale - 1.0).abs() > 0.01,
                              scaleEnabled: !controller.isPouring.value &&
                                  !controller.isGameWon.value,
                              boundaryMargin: EdgeInsets.symmetric(
                                horizontal: constraints.maxWidth * 0.5,
                                vertical: constraints.maxHeight * 0.5,
                              ),
                              onInteractionStart: (_) {
                                _lastValidZoomMatrix = Matrix4.copy(_zoomController.value);
                              },
                              onInteractionUpdate: (details) {
                                final pointerCount =
                                    _activePointers.length > details.pointerCount
                                        ? _activePointers.length
                                        : details.pointerCount;
                                if (pointerCount < 2) {
                                  final currentScale =
                                      _zoomController.value.getMaxScaleOnAxis();
                                  final lastScale =
                                      _lastValidZoomMatrix.getMaxScaleOnAxis();
                                  if ((currentScale - lastScale).abs() > 0.001) {
                                    _zoomController.value =
                                        Matrix4.copy(_lastValidZoomMatrix);
                                    return;
                                  }
                                } else if (_showZoomHint) {
                                  _dismissZoomHint();
                                }

                                _lastValidZoomMatrix =
                                    Matrix4.copy(_zoomController.value);
                                final newScale =
                                    _zoomController.value.getMaxScaleOnAxis();
                                if ((newScale - _currentZoomScale).abs() > 0.01) {
                                  setState(() {
                                    _currentZoomScale = newScale;
                                  });
                                }
                              },
                              onInteractionEnd: (_) {
                                final scale =
                                    _zoomController.value.getMaxScaleOnAxis();
                                if ((scale - 1.0).abs() <= 0.03) {
                                  _resetZoom();
                                } else {
                                  _lastValidZoomMatrix =
                                      Matrix4.copy(_zoomController.value);
                                  if ((scale - _currentZoomScale).abs() > 0.01 &&
                                      mounted) {
                                    setState(() {
                                      _currentZoomScale = scale;
                                    });
                                  }
                                }
                              },
                              child: SizedBox(
                                width: constraints.maxWidth,
                                height: constraints.maxHeight,
                                child: Align(
                                  alignment: const Alignment(0.0, -0.35),
                                  child: SingleChildScrollView(
                                    physics: (_activePointers.length >= 2 ||
                                            (_currentZoomScale - 1.0).abs() > 0.01)
                                        ? const NeverScrollableScrollPhysics()
                                        : const BouncingScrollPhysics(),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 4),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.topCenter,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            // Glowing frosted glass pedestal platform beneath the bottles
                                            _buildBoardPedestal(currentBg, appPalette),

                                            // Bottles Grid
                                            Padding(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 16, vertical: 20),
                                              child: _buildBottlesGrid(
                                                controller,
                                                currentSkin,
                                                currentShape,
                                                currentEffect,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Banner Ad at absolute bottom for all levels
                    _buildBannerAdContainer(),
                  ],
                ),

                // Active Pour Stream Layer (isolated Obx so only stream repaints per frame)
                Obx(() => PourStreamOverlay(
                      startPoint: controller.streamStart.value,
                      endPoint: controller.streamEnd.value,
                      colorId: controller.streamColor.value,
                      streamProgress: controller.streamProgress.value,
                      effectStyle: currentEffect,
                    )),

                // Active Pouring Bottle Overlay (isolated Obx, ALWAYS ON TOP OF ALL BOTTLES)
                Obx(() {
                  if (!controller.isPouring.value ||
                      controller.pouringSourceIndex.value < 0) {
                    return const SizedBox.shrink();
                  }
                  return _buildPouringBottleOverlay(
                    controller,
                    currentSkin,
                    currentShape,
                    currentEffect,
                  );
                }),

                // Victory Confetti Layer
                if (controller.showCelebration.value)
                  const CelebrationOverlay(),

                // Difficulty Splash Animation Layer
                if (controller.showDifficultySplash.value)
                  _buildDifficultySplash(difficultyText),

                if (widget.isTutorial)
                  _buildTutorialGuide(controller),

                if (_showZoomHint &&
                    !widget.isTutorial &&
                    !controller.showDifficultySplash.value)
                  _TwoFingerZoomHintOverlay(
                    onDismiss: _dismissZoomHint,
                  ),
              ],
            ),
          ),
            ],
          ),
        );
      }),
      ),
    );
  }

  /// Ambient stage lighting aura centered on the game board
  Widget _buildAmbientStageLighting(AppScreenThemePalette appPalette) {
    final glowColor = appPalette.accentColor;

    return Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: Container(
            width: 340,
            height: 380,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  glowColor.withValues(alpha: 0.14),
                  glowColor.withValues(alpha: 0.05),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Dark vignette around edges for cinematic game depth
  Widget _buildVignetteOverlay({bool isUnderwater = false}) {
    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.15,
              colors: isUnderwater
                  ? [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.08),
                      Colors.black.withValues(alpha: 0.22),
                    ]
                  : [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.65),
                    ],
              stops: const [0.0, 0.55, 0.85, 1.0],
            ),
          ),
        ),
      ),
    );
  }

  /// Glowing frosted glass pedestal platform under bottles (Classic theme)
  Widget _buildBoardPedestal(String bgType, AppScreenThemePalette appPalette) {
    if (bgType != BackgroundThemeType.classic.name) {
      return const SizedBox.shrink();
    }
    final rimColor = appPalette.accentColor;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: appPalette.pedestalFill.withValues(alpha: 0.50),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: rimColor.withValues(alpha: 0.24),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: rimColor.withValues(alpha: 0.12),
            blurRadius: 24,
            spreadRadius: 2,
          ),
          const BoxShadow(
            color: Colors.black45,
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
    );
  }

  /// Builds ambient multi-layered clean atmospheric background
  BoxDecoration _buildBackgroundDecoration(
    String bgType,
    AppScreenThemePalette appPalette,
  ) {
    if (bgType == BackgroundThemeType.coralReef.name) {
      return const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF28B5E8),
            Color(0xFF10609B),
            Color(0xFF082E54),
          ],
          stops: [0.0, 0.55, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      );
    }

    if (bgType == BackgroundThemeType.iceOcean.name) {
      return const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF8CF5FF),
            Color(0xFF237AC4),
            Color(0xFF071D44),
          ],
          stops: [0.0, 0.50, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      );
    }

    if (bgType == BackgroundThemeType.cozyStudio.name) {
      return const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF479DE8), Color(0xFF7FCCFA), Color(0xFF9F5212)],
          stops: [0.0, 0.78, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      );
    }

    if (bgType == BackgroundThemeType.waterfallValley.name) {
      return const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1F9CF2), Color(0xFF63D0FF), Color(0xFF9F5212)],
          stops: [0.0, 0.65, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      );
    }

    if (bgType == BackgroundThemeType.candyLand.name) {
      return const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF28123D), Color(0xFFC85B79), Color(0xFF1B0920)],
          stops: [0.0, 0.72, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      );
    }

    if (bgType == BackgroundThemeType.sakuraNight.name) {
      return const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A1042), Color(0xFF2D3388), Color(0xFF1A255E)],
          stops: [0.0, 0.60, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      );
    }

    return BoxDecoration(
      gradient: LinearGradient(
        colors: appPalette.gradientColors,
        stops: const [0.0, 0.35, 0.72, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
  }

  /// Modern Top Header Bar containing all Circular Action & Navigation Buttons
  Widget _buildTopBar(
    BuildContext context,
    GameController controller, {
    required int moveHistoryCount,
    required bool isGameWon,
    required bool extraBottleDisabled,
    required int hintCount,
    required bool hasHiddenLayers,
    required int hintPackCount,
    required int bottlePackCount,
    required int revealPackCount,
  }) {
    final btnSize = hasHiddenLayers ? 36.0 : 40.0;
    final btnIconSize = hasHiddenLayers ? 18.0 : 20.0;

    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 10, top: 16, bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Pause Menu Button (Left side)
          if (widget.isTutorial)
            SizedBox(width: btnSize)
          else
            _buildCircularIconButton(
              icon: Icons.pause_rounded,
              iconColor: Colors.white,
              size: btnSize,
              iconSize: btnIconSize,
              onTap: () {
                AudioService.to.playButtonClick();
                HapticFeedbackHelper.selectionClick();
                controller.openPauseMenu();
              },
            ),

          // Action Circular Buttons (+ Bottle, Restart, Undo, Hint, [Reveal ?])
          if (!widget.isTutorial)
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Extra Bottle (+ Bottle: Pack, Coins or Ad)
                    _buildCircularIconButton(
                      icon: Icons.add_circle_outline_rounded,
                      iconColor: const Color(0xFF00E5FF),
                      badge: extraBottleDisabled
                          ? null
                          : (bottlePackCount > 0
                              ? 'x$bottlePackCount'
                              : '${AppConstants.extraBottleCoinCost}/Ad'),
                      badgeColor: bottlePackCount > 0
                          ? const Color(0xFFCE93D8)
                          : const Color(0xFF00E5FF),
                      disabled: extraBottleDisabled,
                      size: btnSize,
                      iconSize: btnIconSize,
                      onTap: () {
                        AudioService.to.playButtonClick();
                        HapticFeedbackHelper.selectionClick();
                        controller.requestExtraEmptyBottle();
                      },
                    ),

                    // Restart
                    _buildCircularIconButton(
                      icon: Icons.refresh_rounded,
                      iconColor: const Color(0xFFFFB300),
                      size: btnSize,
                      iconSize: btnIconSize,
                      onTap: () {
                        AudioService.to.playButtonClick();
                        HapticFeedbackHelper.selectionClick();
                        controller.restartLevel();
                      },
                    ),

                    // Undo
                    _buildCircularIconButton(
                      icon: Icons.undo_rounded,
                      iconColor: const Color(0xFF7C4DFF),
                      badge: moveHistoryCount > 0 ? '$moveHistoryCount' : null,
                      badgeColor: const Color(0xFF7C4DFF),
                      disabled: moveHistoryCount == 0 || isGameWon,
                      size: btnSize,
                      iconSize: btnIconSize,
                      onTap: () {
                        AudioService.to.playButtonClick();
                        HapticFeedbackHelper.selectionClick();
                        controller.undoMove();
                      },
                    ),

                    // Hint (2 Free, then Pack, Coins or Ad)
                    _buildCircularIconButton(
                      icon: Icons.lightbulb_outline_rounded,
                      iconColor: const Color(0xFF00E676),
                      badge: hintCount < AppConstants.freeHintsPerLevel
                          ? 'Free'
                          : (hintPackCount > 0
                              ? 'x$hintPackCount'
                              : '${AppConstants.hintCoinCost}/Ad'),
                      badgeColor: hintCount < AppConstants.freeHintsPerLevel
                          ? const Color(0xFF00E676)
                          : (hintPackCount > 0
                              ? const Color(0xFFCE93D8)
                              : const Color(0xFFFFB300)),
                      size: btnSize,
                      iconSize: btnIconSize,
                      onTap: () {
                        AudioService.to.playButtonClick();
                        HapticFeedbackHelper.selectionClick();
                        controller.requestHint();
                      },
                    ),

                    // Reveal Hidden ? Layers Booster (shown only on levels with ? layers)
                    if (hasHiddenLayers)
                      _buildCircularIconButton(
                        icon: Icons.auto_awesome_rounded,
                        iconColor: const Color(0xFFFFD54F),
                        badge: revealPackCount > 0
                            ? 'x$revealPackCount'
                            : '${AppConstants.revealHiddenLayersCoinCost}',
                        badgeColor: revealPackCount > 0
                            ? const Color(0xFFCE93D8)
                            : const Color(0xFFFFD54F),
                        size: btnSize,
                        iconSize: btnIconSize,
                        onTap: () {
                          AudioService.to.playButtonClick();
                          HapticFeedbackHelper.selectionClick();
                          controller.requestRevealHiddenLayers();
                        },
                      ),
                  ],
                ),
              ),
            ),

          // Right side: Eyes Toggle Button
          if (widget.isTutorial)
            SizedBox(width: btnSize)
          else
            _buildCircularIconButton(
              icon: controller.isColorblindMode.value
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              iconColor: controller.isColorblindMode.value
                  ? const Color(0xFF00E5FF)
                  : Colors.white70,
              isActive: controller.isColorblindMode.value,
              size: btnSize,
              iconSize: btnIconSize,
              onTap: () {
                AudioService.to.playButtonClick();
                HapticFeedbackHelper.selectionClick();
                controller.toggleColorblindMode();
              },
            ),
        ],
      ),
    );
  }

  /// Compact level indicator under top bar with 0.5 opacity
  Widget _buildLevelInfoPill({
    required int levelId,
  }) {
    return Opacity(
      opacity: 0.5,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF0B2244).withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Text(
          widget.isTutorial ? 'TUTORIAL' : 'LEVEL $levelId',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  /// Universal Circular Glass Icon Button with optional badge (softer & faded style)
  Widget _buildCircularIconButton({
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
    String? badge,
    Color badgeColor = const Color(0xFF00E5FF),
    bool disabled = false,
    bool isActive = false,
    double size = 40,
    double iconSize = 20,
  }) {
    return PressableScale(
      onTap: disabled ? null : onTap,
      pressedScale: 0.88,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: disabled
                  ? Colors.white.withValues(alpha: 0.05)
                  : isActive
                      ? iconColor.withValues(alpha: 0.28)
                      : const Color(0xFF0E2A52).withValues(alpha: 0.68),
              shape: BoxShape.circle,
              border: Border.all(
                color: disabled
                    ? Colors.white12
                    : isActive
                        ? iconColor.withValues(alpha: 0.85)
                        : iconColor.withValues(alpha: 0.42),
                width: 1.3,
              ),
              boxShadow: !disabled
                  ? [
                      BoxShadow(
                        color: iconColor.withValues(alpha: isActive ? 0.25 : 0.12),
                        blurRadius: 7,
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              color: disabled ? Colors.white.withValues(alpha: 0.22) : iconColor,
              size: iconSize,
            ),
          ),
          if (badge != null && !disabled)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: badgeColor.withValues(alpha: 0.5),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Text(
                  badge,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF001830),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Banner Ad container shown at absolute bottom for all levels
  Widget _buildBannerAdContainer() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 6),
      color: Colors.transparent,
      child: Center(
        child: AdsService.to.getGameBannerWidget(),
      ),
    );
  }

  List<int> _getRowLayout(int count) {
    if (count <= 0) return [];
    switch (count) {
      case 1: return [1];
      case 2: return [2];
      case 3: return [3];
      case 4: return [2, 2];
      case 5: return [2, 3];
      case 6: return [3, 3];
      case 7: return [3, 4];
      case 8: return [4, 4];
      case 9: return [3, 3, 3];
      case 10: return [3, 4, 3];
      case 11: return [4, 3, 4];
      case 12: return [4, 4, 4];
      case 13: return [4, 3, 3, 3];
      case 14: return [4, 4, 3, 3];
      case 15: return [4, 4, 4, 3];
      case 16: return [4, 4, 4, 4];
      default:
        int rows = (count / 4).ceil();
        if (rows <= 0) return [];
        int base = count ~/ rows;
        int remainder = count % rows;
        return List.generate(rows, (i) => base + (i < remainder ? 1 : 0));
    }
  }

  /// Responsive Bottle Grid based on custom counts
  Widget _buildBottlesGrid(
    GameController controller,
    String skinType,
    String shapeType,
    String effectStyle,
  ) {
    final bottleCount = controller.bottles.length;

    if (widget.isTutorial) {
      return Wrap(
        alignment: WrapAlignment.center,
        spacing: 48,
        children: List.generate(
          bottleCount,
          (index) => _buildBottleItem(
            controller,
            index,
            skinType,
            shapeType,
            effectStyle,
          ),
        ),
      );
    }

    final normalIndices = <int>[];
    final tallIndices = <int>[];
    for (int i = 0; i < bottleCount; i++) {
      if (controller.bottles[i].isTallMulticolor) {
        tallIndices.add(i);
      } else {
        normalIndices.add(i);
      }
    }

    final rowSizes = _getRowLayout(normalIndices.length);
    int cursor = 0;
    final rowWidgets = <Widget>[];

    for (int i = 0; i < rowSizes.length; i++) {
      final size = rowSizes[i];

      rowWidgets.add(
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 20,
          children: List.generate(size, (idx) {
            final bottleIndex = normalIndices[cursor + idx];
            return _buildBottleItem(
              controller,
              bottleIndex,
              skinType,
              shapeType,
              effectStyle,
            );
          }),
        ),
      );

      cursor += size;

      // Add spacing between rows, except for the last row
      if (i < rowSizes.length - 1) {
        rowWidgets.add(const SizedBox(height: 28));
      }
    }

    final leftGrid = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: rowWidgets,
    );

    if (tallIndices.isEmpty) {
      return leftGrid;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        leftGrid,
        const SizedBox(width: 24),
        for (final tallIdx in tallIndices)
          _buildBottleItem(
            controller,
            tallIdx,
            skinType,
            shapeType,
            effectStyle,
          ),
      ],
    );
  }

  /// Bottle Item with isolated Obx so only active bottles rebuild during pour
  Widget _buildBottleItem(
    GameController controller,
    int index,
    String skinType,
    String shapeType,
    String effectStyle,
  ) {
    return Obx(() {
      if (index >= controller.bottles.length) {
        return const SizedBox.shrink();
      }
      final bottle = controller.bottles[index];
      final tallPendingColors = Bottle.tallPendingColorsForBoard(controller.bottles);
      final suppressCap = !bottle.isTallMulticolor &&
          bottle.topColor != null &&
          tallPendingColors.contains(bottle.topColor);
      final isSelected = controller.selectedBottleIndex.value == index;
      final isHintSource = controller.hintSourceIndex.value == index;
      final isHintTarget = controller.hintTargetIndex.value == index;
      final isPouringSource = controller.pouringSourceIndex.value == index;
      final isPouringTarget = controller.pouringTargetIndex.value == index;
      final isColorblind = controller.isColorblindMode.value;

      if (isPouringSource) {
        // Hide source bottle in grid during pour because it is painted
        // in front via _buildPouringBottleOverlay to guarantee Z-index!
        return Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: BottleWidget(
            key: controller.getBottleKey(index),
            bottle: bottle,
            index: index,
            isSelected: false,
            skinType: skinType,
            shapeType: shapeType,
            effectStyle: effectStyle,
            isColorblindMode: isColorblind,
            suppressCompletionCap: suppressCap,
            onTap: () {},
          ),
        );
      }

      final fillAmount = isPouringTarget
          ? controller.streamProgress.value * controller.pouringAmount.value
          : 0.0;
      final fillColor = isPouringTarget ? controller.streamColor.value : null;

      return BottleWidget(
        key: controller.getBottleKey(index),
        bottle: bottle,
        index: index,
        isSelected: isSelected,
        isHintSource: isHintSource,
        isHintTarget: isHintTarget,
        skinType: skinType,
        shapeType: shapeType,
        effectStyle: effectStyle,
        fillAmount: fillAmount,
        fillColor: fillColor,
        isColorblindMode: isColorblind,
        suppressCompletionCap: suppressCap,
        onTap: () {
          if (_activePointers.length >= 2 || _suppressTapAfterPinch) return;
          controller.onBottleTapped(index);
        },
      );
    });
  }

  /// Renders the pouring bottle in a top-level Stack overlay to guarantee
  /// it is always drawn in front of the target bottle and all other grid bottles.
  Widget _buildPouringBottleOverlay(
    GameController controller,
    String skinType,
    String shapeType,
    String effectStyle,
  ) {
    final fromIdx = controller.pouringSourceIndex.value;
    if (fromIdx < 0 || fromIdx >= controller.bottles.length) {
      return const SizedBox.shrink();
    }

    final bottleKey = controller.getBottleKey(fromIdx);
    final context = bottleKey.currentContext;
    final stackContext = controller.gameStackKey.currentContext;
    if (context == null || stackContext == null) return const SizedBox.shrink();

    final renderBox = context.findRenderObject() as RenderBox?;
    final stackBox = stackContext.findRenderObject() as RenderBox?;
    if (renderBox == null ||
        stackBox == null ||
        !renderBox.attached ||
        !stackBox.attached ||
        !renderBox.hasSize) {
      return const SizedBox.shrink();
    }

    final globalPos = renderBox.localToGlobal(Offset.zero);
    final localPos = stackBox.globalToLocal(globalPos);
    final localRight = stackBox.globalToLocal(
      renderBox.localToGlobal(Offset(renderBox.size.width, 0)),
    );
    final fittedScale = renderBox.size.width > 0
        ? (localRight.dx - localPos.dx).abs() / renderBox.size.width
        : 1.0;
    final adjustedTiltOffset = fittedScale > 0
        ? controller.pourTiltOffset.value / fittedScale
        : controller.pourTiltOffset.value;

    final bottle = controller.bottles[fromIdx];
    final drainAmount = controller.streamProgress.value * controller.pouringAmount.value;

    return Positioned(
      left: localPos.dx,
      top: localPos.dy,
      width: renderBox.size.width,
      height: renderBox.size.height,
      child: IgnorePointer(
        child: Transform.scale(
          scale: fittedScale,
          alignment: Alignment.topLeft,
          child: BottleWidget(
            bottle: bottle,
            index: fromIdx,
            isSelected: false,
            skinType: skinType,
            shapeType: shapeType,
            effectStyle: effectStyle,
            tiltAngle: controller.pourTiltAngle.value,
            tiltOffset: adjustedTiltOffset,
            drainAmount: drainAmount,
            isColorblindMode: controller.isColorblindMode.value,
            suppressCompletionCap: true,
            onTap: () {},
          ),
        ),
      ),
    );
  }



  /// Tutorial Guidance View
  Widget _buildTutorialGuide(GameController controller) {
    return Obx(() {
      // Hide hand finger icon and guidance overlay during pour animation
      if (controller.isPouring.value) {
        return const SizedBox.shrink();
      }

      final chooseTarget = controller.tutorialStep.value == 1;
      final message = chooseTarget
          ? 'Great! Now tap the bottle with matching color.'
          : 'Tap the bottle with water to select and pour.';

      return IgnorePointer(
        child: Stack(
          children: [
            Positioned(
              left: 24,
              right: 24,
              top: 90,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF133662), Color(0xFF0A2240)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.7),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.25),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.95, 0.95)),
            ),
            _TutorialFinger(
              key: ValueKey('tutorial-finger-${controller.tutorialStep.value}'),
              bottleKey: controller.getBottleKey(chooseTarget ? 1 : 0),
            ),
          ],
        ),
      );
    });
  }
}

class _ExitGameDialog extends StatelessWidget {
  final bool isTutorial;
  final int levelId;

  const _ExitGameDialog({
    required this.isTutorial,
    required this.levelId,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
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
                color: const Color(0xFFFFB300).withValues(alpha: 0.15),
                border: Border.all(
                  color: const Color(0xFFFFB300),
                  width: 1.8,
                ),
              ),
              child: const Icon(
                Icons.exit_to_app_rounded,
                color: Color(0xFFFFD54F),
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                isTutorial ? 'Exit Tutorial?' : 'Exit Level?',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isTutorial
                  ? 'Are you sure you want to leave the tutorial and go to the home screen?'
                  : 'Are you sure you want to leave Level $levelId? Your current board progress will be lost.',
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
                            'Continue',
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
      ),
    ).animate().scale(duration: 240.ms, curve: Curves.easeOutBack).fadeIn(duration: 180.ms);
  }
}

/// Keeps the tutorial hand centered on its target bottle, even on differently
/// sized devices. It also glides and pulses to make the next interaction clear.
class _TutorialFinger extends StatefulWidget {
  final GlobalKey bottleKey;

  const _TutorialFinger({super.key, required this.bottleKey});

  @override
  State<_TutorialFinger> createState() => _TutorialFingerState();
}

class _TutorialFingerState extends State<_TutorialFinger> {
  Offset? _bottleCenter;

  @override
  void initState() {
    super.initState();
    _measureBottleCenter();
  }

  void _measureBottleCenter() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final overlayBox = context.findRenderObject() as RenderBox?;
      final bottleBox = widget.bottleKey.currentContext?.findRenderObject() as RenderBox?;
      if (overlayBox == null || bottleBox == null) return;

      final bottleCenterOnScreen = bottleBox.localToGlobal(
        bottleBox.size.center(Offset.zero),
      );
      setState(() {
        _bottleCenter = overlayBox.globalToLocal(bottleCenterOnScreen);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final center = _bottleCenter;
    if (center == null) return const SizedBox.shrink();

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
      left: center.dx - 28,
      top: center.dy - 28,
      child: SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryCyan.withValues(alpha: 0.75),
                  width: 2,
                ),
              ),
            )
                .animate(onPlay: (controller) => controller.repeat())
                .scale(begin: const Offset(0.7, 0.7), end: const Offset(1.35, 1.35), duration: 900.ms)
                .fadeOut(begin: 0.85),
            const Icon(
              Icons.touch_app_rounded,
              size: 46,
              color: AppColors.primaryCyan,
            )
                .animate(onPlay: (controller) => controller.repeat(reverse: true))
                .moveY(begin: -7, end: 7, duration: 550.ms, curve: Curves.easeInOut)
                .scale(begin: const Offset(0.92, 0.92), end: const Offset(1.08, 1.08), duration: 550.ms),
          ],
        ),
      ),
    );
  }
}

/// Big center-screen animated splash overlay for Hard/Expert levels
Widget _buildDifficultySplash(String difficultyText) {
  final isCrystalBottle = difficultyText == 'Crystal Bottle';
  final isMegaBottle = difficultyText == 'Mega Bottle';
  final isTallSpecial = isCrystalBottle || isMegaBottle;
  final Color glowColor = isTallSpecial
      ? AppColors.primaryCyan
      : (difficultyText == 'Expert' || difficultyText == 'Very Hard'
          ? Colors.redAccent
          : Colors.orangeAccent);

  return Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: glowColor.withValues(alpha: 0.6),
              blurRadius: 30,
              spreadRadius: 10,
            ),
          ],
          border: Border.all(color: glowColor, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isCrystalBottle
                  ? Icons.water_drop_rounded
                  : (isMegaBottle
                      ? Icons.auto_awesome_rounded
                      : Icons.warning_rounded),
              color: glowColor,
              size: 48,
            )
                .animate(onPlay: (controller) => controller.repeat(reverse: true))
                .scale(begin: const Offset(1, 1), end: const Offset(1.2, 1.2), duration: 400.ms),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                difficultyText.toUpperCase(),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 2,
                  shadows: [
                    Shadow(color: glowColor, blurRadius: 10),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isCrystalBottle
                  ? 'Fill the Tall Bottle with Crystal Water!'
                  : (isMegaBottle
                      ? 'Fill the Tall Multicolor Bottle!'
                      : 'Be Careful!'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white70,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      )
          .animate()
          .scale(
            begin: const Offset(0.5, 0.5),
            end: const Offset(1, 1),
            duration: 500.ms,
            curve: Curves.easeOutBack,
          )
          .fadeIn(duration: 400.ms)
          .then(delay: 800.ms) // Holds for a moment
          .fadeOut(duration: 500.ms)
          .scale(begin: const Offset(1, 1), end: const Offset(1.5, 1.5), duration: 500.ms),
    ),
  );
}

/// Animated floating particles / bubbles that drift across the game background
/// to give it an immersive, lively feel.
class _FloatingParticlesBackground extends StatefulWidget {
  final Color accentColor;

  const _FloatingParticlesBackground({required this.accentColor});

  @override
  State<_FloatingParticlesBackground> createState() => _FloatingParticlesBackgroundState();
}

class _FloatingParticlesBackgroundState extends State<_FloatingParticlesBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final List<_Particle> _particles;
  final Random _random = Random(404);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _particles = List.generate(24, (_) => _Particle.random(_random));
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
    if (!Get.testMode) {
      _controller.repeat();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!Get.testMode && !_controller.isAnimating) {
        _controller.repeat();
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_controller.isAnimating) {
        _controller.stop(canceled: false);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _ParticlesPainter(
                  _particles,
                  _controller.value,
                  widget.accentColor,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Particle {
  /// Normalized positions [0..1]
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double opacity;
  final double drift; // horizontal sway amplitude
  final double phase; // offset for sin wave

  const _Particle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.opacity,
    required this.drift,
    required this.phase,
  });

  factory _Particle.random(Random r) {
    return _Particle(
      x: r.nextDouble(),
      y: r.nextDouble(),
      radius: 1.2 + r.nextDouble() * 2.8,
      speed: 1.0 + r.nextInt(3).toDouble(),
      opacity: 0.08 + r.nextDouble() * 0.22,
      drift: 0.002 + r.nextDouble() * 0.008,
      phase: r.nextDouble() * 2 * pi,
    );
  }
}

class _ParticlesPainter extends CustomPainter {
  final List<_Particle> particles;
  final double tick;
  final Color accentColor;

  _ParticlesPainter(this.particles, this.tick, this.accentColor);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final twoPi = 2 * pi;

    for (final p in particles) {
      final yNorm = (p.y - tick * p.speed) % 1.0;
      final dx = p.x * size.width +
          sin(tick * twoPi * 3.0 + p.phase) * p.drift * size.width;
      final dy = -0.05 * size.height + yNorm * (size.height * 1.1);

      paint.color = accentColor.withValues(alpha: p.opacity);
      canvas.drawCircle(Offset(dx, dy), p.radius, paint);

      // Subtle glow ring
      paint.color = accentColor.withValues(alpha: p.opacity * 0.3);
      canvas.drawCircle(Offset(dx, dy), p.radius * 2.5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlesPainter oldDelegate) =>
      oldDelegate.tick != tick || oldDelegate.accentColor != accentColor;
}

/// First-time two-finger pinch-to-zoom hint overlay displayed on the game screen.
/// Non-blocking so the player can immediately pinch with two fingers to test zoom.
class _TwoFingerZoomHintOverlay extends StatefulWidget {
  final VoidCallback onDismiss;

  const _TwoFingerZoomHintOverlay({required this.onDismiss});

  @override
  State<_TwoFingerZoomHintOverlay> createState() =>
      _TwoFingerZoomHintOverlayState();
}

class _TwoFingerZoomHintOverlayState extends State<_TwoFingerZoomHintOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pinchController;

  @override
  void initState() {
    super.initState();
    _pinchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (!Get.testMode) {
      _pinchController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pinchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 20,
      right: 20,
      bottom: 68,
      child: Center(
        child: GestureDetector(
          onTap: widget.onDismiss,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 340),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xF0102A4C), Color(0xF0071830)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primaryCyan.withValues(alpha: 0.75),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryCyan.withValues(alpha: 0.25),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
                const BoxShadow(
                  color: Colors.black54,
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                // Animated Two-Finger Pinch Graphic
                SizedBox(
                  width: 56,
                  height: 44,
                  child: AnimatedBuilder(
                    animation: _pinchController,
                    builder: (context, _) {
                      final t = Curves.easeInOut.transform(_pinchController.value);
                      final spread = 4.0 + (t * 14.0);
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 18 + (t * 24),
                            height: 18 + (t * 24),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primaryCyan
                                    .withValues(alpha: 0.55 - t * 0.25),
                                width: 1.5,
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(-spread, spread * 0.25),
                            child: Transform.rotate(
                              angle: -0.45,
                              child: const Icon(
                                Icons.touch_app_rounded,
                                size: 22,
                                color: AppColors.primaryCyan,
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(spread, -spread * 0.25),
                            child: Transform.rotate(
                              angle: 2.69,
                              child: const Icon(
                                Icons.touch_app_rounded,
                                size: 22,
                                color: AppColors.primaryCyan,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pinch with 2 Fingers',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Use 2 fingers on the board to zoom in & out on bottles.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 11.5,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryCyan.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primaryCyan.withValues(alpha: 0.65),
                    ),
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Got it',
                      style: TextStyle(
                        color: AppColors.primaryCyan,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
