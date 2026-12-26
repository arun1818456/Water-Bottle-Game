import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/ads_service.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/review_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/haptic_feedback_helper.dart';
import '../../../core/widgets/internet_required_dialog.dart';
import '../logic/level_manager.dart';
import '../logic/procedural_level_generator.dart';
import '../logic/water_sort_solver.dart';
import '../models/bottle.dart';
import '../models/game_move.dart';
import '../widgets/bottle_widget.dart';
import '../widgets/defeat_dialog.dart';
import '../widgets/leaderboard_rank_up_dialog.dart';
import '../widgets/pause_dialog.dart';
import '../widgets/power_up_choice_dialog.dart';
import '../widgets/victory_dialog.dart';
import '../../leaderboard/leaderboard_controller.dart';

/// GameController drives liquid sort mechanics, animations, solver hints, and win/loss states
class GameController extends GetxController with GetTickerProviderStateMixin {
  final int initialLevelId;
  final bool isTutorial;
  final bool fromLevels;

  GameController({
    this.initialLevelId = 1,
    this.isTutorial = false,
    this.fromLevels = false,
  });

  // Reactive Game State
  final RxInt levelId = 1.obs;
  final RxString difficulty = 'Easy'.obs;
  final RxList<Bottle> bottles = <Bottle>[].obs;
  final RxnInt selectedBottleIndex = RxnInt();

  // Pour Animation States
  final RxBool isPouring = false.obs;
  final RxInt pouringSourceIndex = (-1).obs;
  final RxInt pouringTargetIndex = (-1).obs;
  final RxDouble pourTiltAngle = 0.0.obs;
  final Rx<Offset> pourTiltOffset = Offset.zero.obs;

  final Rx<Offset> streamStart = Offset.zero.obs;
  final Rx<Offset> streamEnd = Offset.zero.obs;
  final RxInt streamColor = 1.obs;
  final RxDouble streamProgress = 0.0.obs;
  final RxInt pouringAmount = 0.obs;

  // History & Metrics
  final List<GameMove> moveHistory = [];
  final RxInt moveCount = 0.obs;
  final RxInt undoUsedCount = 0.obs;
  final RxInt hintUsedCount = 0.obs;
  final RxInt extraBottlesAdded = 0.obs;
  bool get extraBottleDisabled => extraBottlesAdded.value >= AppConstants.maxExtraBottles;
  bool get addedExtraBottle => extraBottleDisabled;

  // Hints & Overlays
  final RxnInt hintSourceIndex = RxnInt();
  final RxnInt hintTargetIndex = RxnInt();
  final RxBool isGameWon = false.obs;
  final RxBool showCelebration = false.obs;
  final RxBool showDifficultySplash = false.obs;
  final RxBool isColorblindMode = false.obs;
  final RxBool allHiddenLayersRevealed = false.obs;

  bool get hasHiddenLayers => bottles.any((b) => b.hiddenIndices.isNotEmpty);

  void toggleColorblindMode() {
    isColorblindMode.value = !isColorblindMode.value;
    AdsService.to.ensureGameBannerLoaded();
  }

  // 0 = choose the filled bottle, 1 = choose the empty bottle.
  final RxInt tutorialStep = 0.obs;

  // Key for stack overlay box to compute pixel-perfect relative pour coordinates
  final GlobalKey gameStackKey = GlobalKey();

  // Keys for bottle render boxes to calculate precise pour coordinates
  final Map<int, GlobalKey> bottleKeys = {};

  Offset _pourTargetOffset = Offset.zero;
  double _targetMouthX = 0.0;
  double _targetMouthY = 0.0;
  double _targetBottleScale = BottleWidget.displayScale;
  double _targetDesignHeight = BottleWidget.designHeight;
  double _targetBodyTop = BottleWidget.designHeight * 0.18;

  late LevelData _originalLevelData;
  late final AnimationController _pourAnimationController;
  Timer? _difficultySplashTimer;
  int _pourSession = 0;

  @override
  void onInit() {
    super.onInit();
    levelId.value = initialLevelId;

    _pourAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      animationBehavior: AnimationBehavior.preserve,
    );

    loadLevel(levelId.value);
  }

  @override
  void onClose() {
    _pourSession++;
    _difficultySplashTimer?.cancel();
    _pourAnimationController.stop();
    _pourAnimationController.dispose();
    super.onClose();
  }

  GlobalKey getBottleKey(int index) {
    if (!bottleKeys.containsKey(index)) {
      bottleKeys[index] = GlobalKey();
    }
    return bottleKeys[index]!;
  }

  Future<void> loadLevel(int id) async {
    _pourSession++;
    if (_pourAnimationController.isAnimating) {
      _pourAnimationController.stop();
    }
    _pourAnimationController.reset();

    levelId.value = id;
    selectedBottleIndex.value = null;
    isPouring.value = false;
    pouringSourceIndex.value = -1;
    pouringTargetIndex.value = -1;
    pourTiltAngle.value = 0.0;
    pourTiltOffset.value = Offset.zero;
    streamProgress.value = 0.0;
    pouringAmount.value = 0;
    isGameWon.value = false;
    showCelebration.value = false;
    showDifficultySplash.value = false;
    hintSourceIndex.value = null;
    hintTargetIndex.value = null;
    moveHistory.clear();
    moveCount.value = 0;
    undoUsedCount.value = 0;
    hintUsedCount.value = 0;
    extraBottlesAdded.value = 0;
    allHiddenLayersRevealed.value = false;
    tutorialStep.value = 0;

    AdsService.to.preloadRewardedAd();
    AdsService.to.preloadInterstitialAd();
    AdsService.to.ensureGameBannerLoaded();

    if (isTutorial) {
      difficulty.value = 'Tutorial';
      // This is a self-contained demonstration, not the real first level:
      // move the single top layer into the bottle that already has three.
      bottles.assignAll([
        Bottle(layers: [1]),
        Bottle(layers: [1, 1, 1]),
      ]);
      return;
    }

    // Load handcrafted or procedural level
    _originalLevelData = await LevelManager.loadLevel(id);
    difficulty.value = _originalLevelData.difficulty;

    _difficultySplashTimer?.cancel();
    if (difficulty.value == 'Hard' ||
        difficulty.value == 'Expert' ||
        difficulty.value == 'Very Hard' ||
        difficulty.value == 'Mega Bottle' ||
        difficulty.value == 'Crystal Bottle') {
      showDifficultySplash.value = true;
      _difficultySplashTimer = Timer(const Duration(milliseconds: 1800), () {
        if (!isClosed) {
          showDifficultySplash.value = false;
        }
      });
    }

    // Convert to bottle models
    final loadedBottles = <Bottle>[];
    for (var i = 0; i < _originalLevelData.bottles.length; i++) {
      final layers = _originalLevelData.bottles[i];
      final hidden = (_originalLevelData.hiddenLayers != null && i < _originalLevelData.hiddenLayers!.length)
          ? Set<int>.from(_originalLevelData.hiddenLayers![i])
          : <int>{};
      final bottle = Bottle(layers: List<int>.from(layers), hiddenIndices: hidden);
      bottle.checkAndRevealTop();
      loadedBottles.add(bottle);
    }

    if (_originalLevelData.hasTallBottle) {
      final targets = _originalLevelData.tallBottleTargetColors!;
      loadedBottles.add(
        Bottle(
          capacity: targets.length * AppConstants.maxBottleCapacity,
          isTallMulticolor: true,
          targetColors: targets,
        ),
      );
    }

    bottleKeys.removeWhere((k, _) => k >= loadedBottles.length);
    bottles.assignAll(loadedBottles);
    StorageService.to.setCurrentLevel(id);
  }

  void restartLevel() {
    AudioService.to.playButtonClick();
    loadLevel(levelId.value);
  }

  void onBottleTapped(int index) {
    AdsService.to.ensureGameBannerLoaded();
    if (isPouring.value || isGameWon.value) return;

    // Clear active hint indicators on user action
    hintSourceIndex.value = null;
    hintTargetIndex.value = null;

    final tappedBottle = bottles[index];
    final tallPendingColors = Bottle.tallPendingColorsForBoard(bottles);
    bool isLockedComplete(Bottle b) =>
        !b.isTallMulticolor &&
        b.isCompleted &&
        b.isFull &&
        (b.topColor == null || !tallPendingColors.contains(b.topColor));

    // Case 1: No bottle currently selected
    if (selectedBottleIndex.value == null) {
      if (tappedBottle.isEmpty || tappedBottle.isTallMulticolor) {
        HapticFeedbackHelper.selectionClick();
        return;
      }
      // If bottle is already full and completed (and not needed by tall bottle), lock it
      if (!isTutorial && isLockedComplete(tappedBottle)) {
        HapticFeedbackHelper.selectionClick();
        return;
      }

      selectedBottleIndex.value = index;
      if (isTutorial && index == 0) {
        tutorialStep.value = 1;
      }
      AudioService.to.playBottleTapSound();
      HapticFeedbackHelper.lightImpact();
      return;
    }

    // Case 2: A bottle was already selected
    final selectedIdx = selectedBottleIndex.value!;

    if (selectedIdx == index) {
      // Tap same bottle again to deselect
      selectedBottleIndex.value = null;
      AudioService.to.playBottleTapSound();
      HapticFeedbackHelper.selectionClick();
      return;
    }

    final sourceBottle = bottles[selectedIdx];
    final targetBottle = bottles[index];

    // Check if pour is valid
    if (sourceBottle.canPourInto(targetBottle)) {
      _executePour(selectedIdx, index);
    } else {
      // If tapped bottle is non-empty, not locked-complete, and not a tall collector bottle, switch selection to it
      if (!targetBottle.isTallMulticolor &&
          targetBottle.isNotEmpty &&
          !isLockedComplete(targetBottle)) {
        selectedBottleIndex.value = index;
        AudioService.to.playBottleTapSound();
        HapticFeedbackHelper.lightImpact();
      } else {
        // Invalid destination
        selectedBottleIndex.value = null;
        HapticFeedbackHelper.mediumImpact();
      }
    }
  }

  Future<void> _executePour(int fromIdx, int toIdx) async {
    final session = _pourSession;
    isPouring.value = true;
    pouringSourceIndex.value = fromIdx;
    pouringTargetIndex.value = toIdx;

    final source = bottles[fromIdx];
    final target = bottles[toIdx];
    final colorToPour = source.topColor!;
    final amountToPour = source.calculatePourAmount(target);

    final sourceHiddenBefore = Set<int>.from(source.hiddenIndices);
    final targetHiddenBefore = Set<int>.from(target.hiddenIndices);

    // Calculate source and target coordinates for stream and pour direction
    final isTargetLeft = _calculateStreamCoordinates(fromIdx, toIdx);
    streamColor.value = colorToPour;
    pouringAmount.value = amountToPour;

    // Determine tilt direction based on physical position of target relative to source
    final tiltDirection = isTargetLeft ? -1.0 : 1.0;
    final targetAngle = tiltDirection * 1.1; // ~63 degrees tilt

    AudioService.to.playPourSound();
    HapticFeedbackHelper.mediumImpact();

    // Animate pour stream
    _pourAnimationController.reset();

    void animationListener() {
      if (isClosed || session != _pourSession) return;
      final t = _pourAnimationController.value;

      // Sequence:
      // 0.0 - 0.2: Move and tilt
      // 0.2 - 0.8: Pour (hold position)
      // 0.8 - 1.0: Move back and untilt
      double phase = 0.0;
      if (t <= 0.2) {
        phase = t / 0.2;
      } else if (t <= 0.8) {
        phase = 1.0;
      } else {
        phase = 1.0 - ((t - 0.8) / 0.2);
      }

      final curvedPhase = Curves.easeInOut.transform(phase);

      pourTiltAngle.value = targetAngle * curvedPhase;
      pourTiltOffset.value = _pourTargetOffset * curvedPhase;

      // Stream runs from 0.2 to 0.8
      final progress = ((t - 0.2) / 0.6).clamp(0.0, 1.0);
      streamProgress.value = progress;

      // Update streamEnd dynamically so liquid stream flows deep into bottle to current surface level
      final capacity = target.capacity > 0 ? target.capacity : 4;
      final usableHeight = _targetDesignHeight - _targetBodyTop - 6.0;
      final segmentHeight = usableHeight / capacity;
      final currentVol = target.layers.length.toDouble() + (progress * amountToPour);
      final bottomY = _targetDesignHeight - 3.0;
      final liquidYLocal = (bottomY - (currentVol * segmentHeight))
              .clamp(_targetBodyTop + 6.0, _targetDesignHeight - 10.0) *
          _targetBottleScale;

      streamEnd.value = Offset(_targetMouthX, _targetMouthY + liquidYLocal);
    }

    _pourAnimationController.addListener(animationListener);

    bool completedMove = false;
    try {
      await _pourAnimationController.forward();
      if (isClosed || session != _pourSession) return;

      // Commit liquid transfer to bottle models
      source.pourInto(target);
      final sourceRevealed = source.checkAndRevealTop();
      final targetRevealed = target.checkAndRevealTop();
      if (sourceRevealed || targetRevealed) {
        AudioService.to.playBottleTapSound();
        HapticFeedbackHelper.mediumImpact();
      }

      bottles.refresh();

      // Record move in history
      moveHistory.add(GameMove(
        fromIndex: fromIdx,
        toIndex: toIdx,
        color: colorToPour,
        amount: amountToPour,
        sourceHiddenBefore: sourceHiddenBefore,
        targetHiddenBefore: targetHiddenBefore,
      ));
      moveCount.value++;
      completedMove = true;
    } catch (_) {
      // Ticker canceled / interrupted by level reload or screen exit
    } finally {
      if (!isClosed) {
        _pourAnimationController.removeListener(animationListener);
        if (session == _pourSession) {
          isPouring.value = false;
          selectedBottleIndex.value = null;
          pouringSourceIndex.value = -1;
          pouringTargetIndex.value = -1;
          pouringAmount.value = 0;
          pourTiltAngle.value = 0.0;
          pourTiltOffset.value = Offset.zero;
          streamProgress.value = 0.0;
        }
      }
    }

    if (completedMove && !isClosed && session == _pourSession) {
      // Check Victory or Defeat
      _checkGameStateAfterMove();
    }
  }

  bool _calculateStreamCoordinates(int fromIdx, int toIdx) {
    try {
      final stackContext = gameStackKey.currentContext;
      final fromContext = bottleKeys[fromIdx]?.currentContext;
      final toContext = bottleKeys[toIdx]?.currentContext;

      if (stackContext != null && fromContext != null && toContext != null) {
        final stackBox = stackContext.findRenderObject() as RenderBox?;
        final fromBox = fromContext.findRenderObject() as RenderBox?;
        final toBox = toContext.findRenderObject() as RenderBox?;

        if (stackBox != null && fromBox != null && toBox != null) {
          final sourceBottle = bottles[fromIdx];
          final targetBottle = bottles[toIdx];

          final fromPos = stackBox.globalToLocal(fromBox.localToGlobal(Offset.zero));
          final fromTopRight = stackBox.globalToLocal(
            fromBox.localToGlobal(Offset(fromBox.size.width, 0)),
          );
          final fromWidth = (fromTopRight.dx - fromPos.dx).abs();

          final toPos = stackBox.globalToLocal(toBox.localToGlobal(Offset.zero));
          final toTopRight = stackBox.globalToLocal(
            toBox.localToGlobal(Offset(toBox.size.width, 0)),
          );
          final toWidth = (toTopRight.dx - toPos.dx).abs();

          final fromScale = fromWidth / BottleWidget.designWidthFor(sourceBottle);
          final toScale = toWidth / BottleWidget.designWidthFor(targetBottle);
          _targetBottleScale = toScale;
          _targetDesignHeight = BottleWidget.designHeightFor(targetBottle);
          _targetBodyTop = BottleWidget.bodyTopFor(targetBottle);

          // Determine if target bottle is physically to the left of source bottle on screen
          final isTargetLeft = toPos.dx < fromPos.dx;

          // Target mouth top-center coordinate
          _targetMouthX = toPos.dx + toWidth / 2;
          _targetMouthY = toPos.dy;

          // Spout target position: pouring bottle hovers HIGHER UP in the air above target bottle (28px above rim)
          final spoutTargetX = _targetMouthX + (isTargetLeft ? 14.0 : -14.0) * fromScale;
          final spoutTargetY = _targetMouthY - 28.0 * fromScale;

          // Source bottle pivot (top center before translation)
          final sourcePivotX = fromPos.dx + fromWidth / 2;
          final sourcePivotY = fromPos.dy;

          // When tilted by ~57 deg (1.0 rad), pouring lip offsets relative to pivot:
          final lipOffsetDx = (isTargetLeft ? -6.5 : 6.5) * fromScale;
          final lipOffsetDy = 12.5 * fromScale;

          final offsetDx = spoutTargetX - sourcePivotX - lipOffsetDx;
          final offsetDy = spoutTargetY - sourcePivotY - lipOffsetDy;

          _pourTargetOffset = Offset(offsetDx, offsetDy);

          // Stream starts directly at the higher pouring lip (spout) of tilted bottle
          streamStart.value = Offset(spoutTargetX, spoutTargetY);

          // Calculate initial streamEnd landing at current liquid surface inside target bottle body
          final capacity = targetBottle.capacity > 0 ? targetBottle.capacity : 4;
          final usableHeight = _targetDesignHeight - _targetBodyTop - 6.0;
          final segmentHeight = usableHeight / capacity;
          final initialVol = targetBottle.layers.length.toDouble();
          final bottomY = _targetDesignHeight - 3.0;
          final liquidYLocal = (bottomY - (initialVol * segmentHeight))
                  .clamp(_targetBodyTop + 6.0, _targetDesignHeight - 10.0) *
              toScale;

          streamEnd.value = Offset(_targetMouthX, _targetMouthY + liquidYLocal);
          return isTargetLeft;
        }
      }
    } catch (_) {}

    final isTargetLeft = toIdx < fromIdx;
    _pourTargetOffset = Offset(isTargetLeft ? -40.0 : 40.0, -28.0);
    _targetMouthX = 150.0;
    _targetMouthY = 200.0;
    _targetBottleScale = BottleWidget.displayScale;
    _targetDesignHeight = BottleWidget.designHeight;
    _targetBodyTop = BottleWidget.designHeight * 0.18;
    streamStart.value = const Offset(150, 172);
    streamEnd.value = const Offset(150, 280);
    return isTargetLeft;
  }

  void _checkGameStateAfterMove() {
    if (WaterSortSolver.isSolved(bottles)) {
      _handleVictory();
    } else if (!WaterSortSolver.hasAnyValidMove(bottles)) {
      _handleDefeat();
    }
  }

  Future<void> _handleVictory() async {
    isGameWon.value = true;
    showCelebration.value = true;
    AudioService.to.playWinSound();
    HapticFeedbackHelper.winVibration();

    // Star calculation:
    // 3 Stars: 0 undos and 0 hints used
    // 2 Stars: <= 2 undos or 1 hint
    // 1 Star: 3+ assists
    int stars = 3;
    if (undoUsedCount.value > 2 || hintUsedCount.value > 1) {
      stars = 1;
    } else if (undoUsedCount.value > 0 || hintUsedCount.value > 0) {
      stars = 2;
    }

    final starBonus = (stars == 3)
        ? AppConstants.coinsFor3Stars
        : (stars == 2 ? AppConstants.coinsFor2Stars : AppConstants.coinsFor1Star);

    final totalEarned = AppConstants.coinsPerLevelClear + starBonus;

    int actualCoinsEarned = 0;

    int oldRank = 0;
    int newRank = 0;
    int oldStars = 0;
    int newStars = 0;
    List<LeaderboardUser>? oldBoard;
    List<LeaderboardUser>? newBoard;

    if (isTutorial) {
      await StorageService.to.completeTutorial();
    } else {
      final existingStars = StorageService.to.getStarsForLevel(levelId.value);
      final isFirstCompletion = existingStars == 0;

      if (isFirstCompletion) {
        // First completion: full rewards (base clear coins + star bonus)
        actualCoinsEarned = totalEarned;
      } else if (stars > existingStars) {
        // Replayed level with improved star score: award star upgrade difference
        final oldStarBonus = (existingStars == 2)
            ? AppConstants.coinsFor2Stars
            : (existingStars == 1 ? AppConstants.coinsFor1Star : 0);
        actualCoinsEarned = max(0, starBonus - oldStarBonus);
      } else {
        // Replayed already completed level with no star improvement: 0 coins
        actualCoinsEarned = 0;
      }

      final firebaseService =
          Get.isRegistered<FirebaseService>() ? FirebaseService.to : null;
      final isSignedIn =
          (firebaseService != null && firebaseService.isInitialized)
              ? firebaseService.isUserLoggedIn
              : StorageService.to.userEmail.value.isNotEmpty;

      oldStars = StorageService.to.totalStarsCollected;
      if (isSignedIn) {
        oldBoard = StorageService.to.getCachedLeaderboard(overrideUserStars: oldStars);
        if (oldBoard.length > 1) {
          oldRank = oldBoard.firstWhere((u) => u.isCurrentUser).rank;
        }
      }

      await StorageService.to.completeLevel(levelId.value, stars);

      newStars = StorageService.to.totalStarsCollected;
      if (isSignedIn && newStars > oldStars && oldRank > 0) {
        newBoard = StorageService.to.getCachedLeaderboard(overrideUserStars: newStars);
        if (newBoard.length > 1) {
          newRank = newBoard.firstWhere((u) => u.isCurrentUser).rank;
          await StorageService.to.saveCachedLeaderboard(newBoard);
          if (newRank < oldRank) {
            await StorageService.to.setLastLeaderboardRank(newRank);
          }
        }
      }
    }

    // Show Interstitial ad if eligible (every AppConstants.interstitialLevelInterval levels)
    await Future.delayed(const Duration(milliseconds: 900));
    if (isClosed) return;

    AdsService.to.showInterstitialIfEligible(
      isTutorial: isTutorial,
      onComplete: () async {
        if (isClosed) return;
        if (!isTutorial &&
            oldBoard != null &&
            newBoard != null &&
            newRank > 0 &&
            newRank < oldRank) {
          await Get.dialog(
            LeaderboardRankUpDialog(
              oldBoard: oldBoard,
              newBoard: newBoard,
              oldRank: oldRank,
              newRank: newRank,
              oldStars: oldStars,
              newStars: newStars,
            ),
            barrierDismissible: false,
          );
          if (isClosed) return;
        }

        Get.dialog(
          VictoryDialog(
            levelId: levelId.value,
            stars: stars,
            baseCoins: actualCoinsEarned,
            onNextLevel: () => nextLevel(),
            onRestart: () => restartLevel(),
            onHome: () => goToLevelsFromVictory(),
            showNextLevel: !isTutorial,
            showReplay: !isTutorial,
            isTutorial: isTutorial,
            showCoins: !isTutorial,
            homeLabel: isTutorial ? 'Home' : 'Levels',
            title: isTutorial ? 'WELL DONE!' : 'VICTORY!',
            subtitle: isTutorial ? 'Tutorial Complete' : 'Level ${levelId.value} Cleared',
          ),
          barrierDismissible: false,
        );

        // Prompt native Google Play in-app review after the 3-star victory
        // animations settle while VictoryDialog is still visible.
        if (!isTutorial && stars == 3 && Get.isRegistered<ReviewService>()) {
          final wonLevelId = levelId.value;
          Future.delayed(const Duration(milliseconds: 1100), () {
            if (isClosed || !(Get.isDialogOpen ?? false)) return;
            ReviewService.to.maybeRequestReviewOnVictory(
              levelId: wonLevelId,
              stars: stars,
              isTutorial: isTutorial,
            );
          });
        }
      },
    );
  }

  void _handleDefeat() {
    Future.delayed(const Duration(milliseconds: 450), () {
      if (isClosed) return;
      Get.dialog(
        DefeatDialog(
          onUndo: () => undoMove(),
          onRestart: () => restartLevel(),
          onAddBottle: () => addExtraEmptyBottleWithAd(),
          onAddBottleWithCoins: () => addExtraEmptyBottleWithCoins(),
          onAddBottleFromPack: () => useExtraBottleFromPack(),
          onSkipLevel: isTutorial ? null : () => skipLevelWithCoins(),
          extraBottleDisabled: extraBottleDisabled,
          extraBottlePackCount: StorageService.to.extraBottlePackCount.value,
        ),
        barrierDismissible: false,
      );
    });
  }

  void undoMove() {
    AdsService.to.ensureGameBannerLoaded();
    if (isPouring.value || isGameWon.value || moveHistory.isEmpty) return;

    AudioService.to.playButtonClick();
    HapticFeedbackHelper.lightImpact();

    final lastMove = moveHistory.removeLast();
    lastMove.undo(bottles);
    if (allHiddenLayersRevealed.value) {
      for (final b in bottles) {
        b.hiddenIndices.clear();
      }
    }
    bottles.refresh();

    undoUsedCount.value++;
    selectedBottleIndex.value = null;
    hintSourceIndex.value = null;
    hintTargetIndex.value = null;
  }

  Future<void> requestHint() async {
    AdsService.to.ensureGameBannerLoaded();
    if (isPouring.value || isGameWon.value) return;

    if (hintUsedCount.value < AppConstants.freeHintsPerLevel) {
      // Free hint
      _provideHint();
      return;
    }

    final hint = WaterSortSolver.findNextHint(bottles);
    if (hint == null) {
      Get.snackbar(
        'No Solution Found',
        'Consider using Undo, Extra Bottle, or Restart.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return;
    }

    AudioService.to.playButtonClick();
    Get.dialog(
      PowerUpChoiceDialog(
        title: 'GET A HINT',
        description: 'Highlight the next best move to solve this puzzle.',
        icon: Icons.lightbulb_outline_rounded,
        accentColor: const Color(0xFF00E676),
        coinCost: AppConstants.hintCoinCost,
        packCount: StorageService.to.hintPackCount.value,
        onUsePack: () => useHintFromPack(),
        onUseCoins: () async {
          final paid = await StorageService.to.spendCoins(AppConstants.hintCoinCost);
          if (paid && !isClosed) {
            _provideHint();
          }
        },
        onWatchAd: () async {
          final hasInternet = await AdsService.to.checkInternetConnection();
          if (!hasInternet) {
            InternetRequiredDialog.show(
              title: 'Internet Required',
              message:
                  'An internet connection is required to watch the ad and get a hint. Please connect to the internet and try again.',
            );
            return;
          }
          AdsService.to.showRewardedAd(
            customOfflineMessage:
                'An internet connection is required to watch the ad and get a hint. Please connect to the internet and try again.',
            onUserEarnedReward: (reward) {
              if (!isClosed) _provideHint();
            },
          );
        },
      ),
    );
  }

  Future<bool> useHintFromPack() async {
    AdsService.to.ensureGameBannerLoaded();
    if (isPouring.value || isGameWon.value) return false;

    final hint = WaterSortSolver.findNextHint(bottles);
    if (hint == null) {
      Get.snackbar(
        'No Solution Found',
        'Consider using Undo, Extra Bottle, or Restart.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return false;
    }

    final consumed = await StorageService.to.consumeHintPack();
    if (!consumed) return false;
    if (!isClosed) {
      _provideHint();
    }
    return true;
  }

  void _provideHint() {
    AudioService.to.playButtonClick();
    HapticFeedbackHelper.lightImpact();

    final hint = WaterSortSolver.findNextHint(bottles);
    if (hint != null) {
      hintSourceIndex.value = hint.fromIndex;
      hintTargetIndex.value = hint.toIndex;
      hintUsedCount.value++;
      selectedBottleIndex.value = hint.fromIndex;
    } else {
      Get.snackbar(
        'No Solution Found',
        'Consider using Undo or Restart.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    }
  }

  /// Opens choice dialog to add an extra bottle using Pack, Coins, or by watching an Ad.
  void requestExtraEmptyBottle() {
    AdsService.to.ensureGameBannerLoaded();
    if (isPouring.value || isGameWon.value || extraBottleDisabled) return;

    AudioService.to.playButtonClick();
    Get.dialog(
      PowerUpChoiceDialog(
        title: 'EXTRA BOTTLE',
        description: 'Add 1 extra empty bottle to unlock more sorting space.',
        icon: Icons.add_circle_outline_rounded,
        accentColor: const Color(0xFF00E5FF),
        coinCost: AppConstants.extraBottleCoinCost,
        packCount: StorageService.to.extraBottlePackCount.value,
        onUsePack: () => useExtraBottleFromPack(),
        onUseCoins: () => addExtraEmptyBottleWithCoins(),
        onWatchAd: () => addExtraEmptyBottleWithAd(),
      ),
    );
  }

  Future<bool> useExtraBottleFromPack() async {
    AdsService.to.ensureGameBannerLoaded();
    if (isPouring.value || isGameWon.value || extraBottleDisabled) return false;
    final consumed = await StorageService.to.consumeExtraBottlePack();
    if (!consumed) return false;
    addExtraEmptyBottle();
    return true;
  }

  Future<bool> addExtraEmptyBottleWithCoins() async {
    AdsService.to.ensureGameBannerLoaded();
    if (isPouring.value || isGameWon.value || extraBottleDisabled) return false;

    final paid = await StorageService.to.spendCoins(AppConstants.extraBottleCoinCost);
    if (!paid) {
      Get.snackbar(
        'Not Enough Coins',
        'You need ${AppConstants.extraBottleCoinCost} coins to add an extra bottle.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF143767),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return false;
    }

    addExtraEmptyBottle();
    return true;
  }

  Future<void> addExtraEmptyBottleWithAd() async {
    AdsService.to.ensureGameBannerLoaded();
    if (isPouring.value || isGameWon.value || extraBottleDisabled) return;

    final hasInternet = await AdsService.to.checkInternetConnection();
    if (!hasInternet) {
      InternetRequiredDialog.show(
        title: 'Internet Required',
        message: 'An internet connection is required to watch the ad and add an extra bottle. Please connect to the internet and try again.',
      );
      return;
    }

    AdsService.to.showRewardedAd(
      customOfflineMessage: 'An internet connection is required to watch the ad and add an extra bottle. Please connect to the internet and try again.',
      onUserEarnedReward: (reward) {
        addExtraEmptyBottle();
      },
    );
  }

  void addExtraEmptyBottle() {
    if (extraBottleDisabled) return;

    extraBottlesAdded.value++;
    bottles.add(Bottle());
    bottles.refresh();
    AudioService.to.playButtonClick();
    HapticFeedbackHelper.mediumImpact();
  }

  /// Opens choice dialog to reveal all ? mystery layers using Pack, Coins, or Watch Ad.
  void requestRevealHiddenLayers() {
    AdsService.to.ensureGameBannerLoaded();
    if (isTutorial || isPouring.value || isGameWon.value || !hasHiddenLayers) return;

    AudioService.to.playButtonClick();
    Get.dialog(
      PowerUpChoiceDialog(
        title: 'REVEAL ? LAYERS',
        description: 'Reveal all hidden mystery colors on the board for this level.',
        icon: Icons.auto_awesome_rounded,
        accentColor: const Color(0xFFFFD54F),
        coinCost: AppConstants.revealHiddenLayersCoinCost,
        packCount: StorageService.to.revealPackCount.value,
        onUsePack: () => useRevealFromPack(),
        onUseCoins: () => revealHiddenLayersWithCoins(),
        onWatchAd: () => revealHiddenLayersWithAd(),
      ),
    );
  }

  Future<bool> useRevealFromPack() async {
    AdsService.to.ensureGameBannerLoaded();
    if (isTutorial || isPouring.value || isGameWon.value || !hasHiddenLayers) {
      return false;
    }
    final consumed = await StorageService.to.consumeRevealPack();
    if (!consumed) return false;
    revealAllHiddenLayers();
    return true;
  }

  Future<bool> revealHiddenLayersWithCoins() async {
    AdsService.to.ensureGameBannerLoaded();
    if (isTutorial || isPouring.value || isGameWon.value || !hasHiddenLayers) {
      return false;
    }

    final paid = await StorageService.to.spendCoins(AppConstants.revealHiddenLayersCoinCost);
    if (!paid) {
      Get.snackbar(
        'Not Enough Coins',
        'You need ${AppConstants.revealHiddenLayersCoinCost} coins to reveal hidden layers.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF143767),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return false;
    }

    revealAllHiddenLayers();
    return true;
  }

  Future<void> revealHiddenLayersWithAd() async {
    AdsService.to.ensureGameBannerLoaded();
    if (isTutorial || isPouring.value || isGameWon.value || !hasHiddenLayers) {
      return;
    }

    final hasInternet = await AdsService.to.checkInternetConnection();
    if (!hasInternet) {
      InternetRequiredDialog.show(
        title: 'Internet Required',
        message: 'An internet connection is required to watch the ad and reveal hidden layers. Please connect to the internet and try again.',
      );
      return;
    }

    AdsService.to.showRewardedAd(
      customOfflineMessage: 'An internet connection is required to watch the ad and reveal hidden layers. Please connect to the internet and try again.',
      onUserEarnedReward: (reward) {
        if (!isClosed) revealAllHiddenLayers();
      },
    );
  }

  void revealAllHiddenLayers() {
    allHiddenLayersRevealed.value = true;
    for (final b in bottles) {
      b.hiddenIndices.clear();
    }
    bottles.refresh();
    AudioService.to.playBottleTapSound();
    HapticFeedbackHelper.mediumImpact();
  }

  /// Skips the current stuck level by spending [AppConstants.skipLevelCoinCost] coins.
  Future<bool> skipLevelWithCoins() async {
    AdsService.to.ensureGameBannerLoaded();
    if (isTutorial || isPouring.value || isGameWon.value) return false;

    final paid = await StorageService.to.spendCoins(AppConstants.skipLevelCoinCost);
    if (!paid) {
      Get.snackbar(
        'Not Enough Coins',
        'You need ${AppConstants.skipLevelCoinCost} coins to skip Level ${levelId.value}.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF143767),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return false;
    }

    await StorageService.to.unlockNextLevelAfterSkip(levelId.value);
    if (isClosed) return true;

    AudioService.to.playButtonClick();
    HapticFeedbackHelper.mediumImpact();
    nextLevel();
    return true;
  }

  void nextLevel() {
    loadLevel(levelId.value + 1);
  }

  void goToLevelsFromVictory() {
    if (Get.isSnackbarOpen) {
      Get.closeAllSnackbars();
    }
    if (isTutorial) {
      Get.offAllNamed('/home');
    } else if (fromLevels) {
      Get.back();
    } else {
      Get.offNamed('/levels');
    }
  }

  void openPauseMenu() {
    AdsService.to.ensureGameBannerLoaded();
    if (isPouring.value || isGameWon.value) return;
    AudioService.to.playButtonClick();
    Get.dialog(
      PauseDialog(
        onResume: () {},
        onRestart: () => restartLevel(),
        onHome: () {
          if (Get.isSnackbarOpen) {
            Get.closeAllSnackbars();
          }
          if (isTutorial) {
            Get.offAllNamed('/home');
          } else {
            Get.back();
          }
        },
        onSkipLevel: isTutorial ? null : () => skipLevelWithCoins(),
      ),
    );
  }
}
