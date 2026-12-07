import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/constants/app_constants.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/review_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/game/controllers/game_controller.dart';
import 'package:water_bottle_ais/features/game/game_view.dart';
import 'package:water_bottle_ais/features/game/models/bottle.dart';
import 'package:water_bottle_ais/features/settings/settings_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (MethodCall methodCall) async => 1,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (MethodCall methodCall) async => 1,
    );

    SharedPreferences.setMockInitialValues({
      'asm_tutorial_completed': true,
      'asm_zoom_hint_shown': true,
    });
    Get.reset();
    Get.testMode = false;
    await Get.putAsync(() => StorageService().init());
    await Get.putAsync(() => AudioService().init());
    await Get.putAsync(() => AdsService().init());
  });

  tearDown(() {
    Get.reset();
  });

  group('StorageService In-App Review eligibility rules', () {
    test('allows only 3-star non-tutorial milestone levels', () {
      final storage = StorageService.to;
      final now = DateTime(2026, 12, 1);

      expect(
        storage.shouldRequestInAppReview(levelId: 5, stars: 3, isTutorial: true, now: now),
        isFalse,
      );
      expect(
        storage.shouldRequestInAppReview(levelId: 5, stars: 2, now: now),
        isFalse,
      );
      expect(
        storage.shouldRequestInAppReview(levelId: 5, stars: 1, now: now),
        isFalse,
      );
      expect(
        storage.shouldRequestInAppReview(levelId: 4, stars: 3, now: now),
        isFalse,
      );
      expect(
        storage.shouldRequestInAppReview(levelId: 5, stars: 3, now: now),
        isTrue,
      );
    });

    test('prevents duplicate prompts for the same milestone and enforces cooldown', () async {
      final storage = StorageService.to;
      final day0 = DateTime(2026, 12, 1);

      await storage.markInAppReviewRequested(5, now: day0);

      expect(storage.getReviewPromptCount(), 1);
      expect(storage.getReviewPromptedLevels(), [5]);

      // Same milestone cannot re-trigger even after cooldown
      expect(
        storage.shouldRequestInAppReview(
          levelId: 5,
          stars: 3,
          now: day0.add(const Duration(days: 60)),
        ),
        isFalse,
      );

      // Next milestone blocked before 21-day cooldown
      expect(
        storage.shouldRequestInAppReview(
          levelId: 15,
          stars: 3,
          now: day0.add(const Duration(days: AppConstants.reviewCooldownDays - 1)),
        ),
        isFalse,
      );

      // Next milestone allowed once cooldown elapses
      expect(
        storage.shouldRequestInAppReview(
          levelId: 15,
          stars: 3,
          now: day0.add(const Duration(days: AppConstants.reviewCooldownDays)),
        ),
        isTrue,
      );
    });
  });

  group('ReviewService behavior', () {
    test('does not mark requested when native review is unavailable', () async {
      var requestCalls = 0;
      final review = ReviewService(
        isAvailableOverride: () async => false,
        requestReviewOverride: () async {
          requestCalls++;
        },
      );
      await Get.putAsync(() => review.init());

      final triggered = await review.maybeRequestReviewOnVictory(
        levelId: 5,
        stars: 3,
      );

      expect(triggered, isFalse);
      expect(requestCalls, 0);
      expect(StorageService.to.getReviewPromptCount(), 0);
    });

    test('triggers once when available and blocks repeat on same milestone', () async {
      var requestCalls = 0;
      final review = ReviewService(
        isAvailableOverride: () async => true,
        requestReviewOverride: () async {
          requestCalls++;
        },
      );
      await Get.putAsync(() => review.init());

      final first = await review.maybeRequestReviewOnVictory(levelId: 5, stars: 3);
      final second = await review.maybeRequestReviewOnVictory(levelId: 5, stars: 3);

      expect(first, isTrue);
      expect(second, isFalse);
      expect(requestCalls, 1);
      expect(StorageService.to.getReviewPromptCount(), 1);
    });

    test('SettingsController.rateApp delegates to ReviewService.openStoreListing', () async {
      var openStoreCalls = 0;
      await Get.putAsync(
        () => ReviewService(
          openStoreListingOverride: () async {
            openStoreCalls++;
          },
        ).init(),
      );

      final settings = Get.put(SettingsController());
      await settings.rateApp();

      expect(openStoreCalls, 1);
    });
  });

  testWidgets('3-star win on Level 5 triggers ReviewService after VictoryDialog settles',
      (tester) async {
    var requestCalls = 0;
    await Get.putAsync(
      () => ReviewService(
        isAvailableOverride: () async => true,
        requestReviewOverride: () async {
          requestCalls++;
        },
      ).init(),
    );

    await tester.pumpWidget(
      const GetMaterialApp(home: GameView(levelId: 5)),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final controller = Get.find<GameController>();
    expect(controller.bottles, isNotEmpty);

    // Replace board with a 1-move-to-win state with 0 undos/hints (3 stars)
    controller.bottles.assignAll([
      Bottle(layers: [1, 1, 1], capacity: 4),
      Bottle(layers: [1], capacity: 4),
      Bottle(layers: [], capacity: 4),
    ]);
    controller.undoUsedCount.value = 0;
    controller.hintUsedCount.value = 0;
    await tester.pump();

    // Tap bottle 1 -> bottle 0 to complete the level
    controller.onBottleTapped(1);
    controller.onBottleTapped(0);

    // Advance pour animation (900ms) + flush async storage microtasks + win delay (900ms)
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('VICTORY!'), findsOneWidget);
    expect(requestCalls, 0);

    // Wait for 1100ms settle delay before ReviewService triggers
    await tester.pump(const Duration(milliseconds: 1200));
    expect(requestCalls, 1);
    expect(StorageService.to.getReviewPromptCount(), 1);
    expect(StorageService.to.getReviewPromptedLevels(), [5]);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
