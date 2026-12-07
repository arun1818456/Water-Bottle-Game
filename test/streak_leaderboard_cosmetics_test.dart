import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/constants/app_constants.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/daily_reward/daily_reward_view.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_controller.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_view.dart';
import 'package:water_bottle_ais/features/leaderboard/widgets/leaderboard_style_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String twoDaysAgoString() {
    final dt = DateTime.now().subtract(const Duration(days: 2));
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (MethodCall methodCall) async => <String, dynamic>{
        'appName': 'AIS Water Bottle',
        'packageName': 'com.aruninnovationstudio.water_bottle_ais',
        'version': '1.7.0',
        'buildNumber': '10',
      },
    );

    SharedPreferences.setMockInitialValues({
      'asm_coins': 5000,
      'asm_daily_streak': 5,
      'asm_daily_last_claim': twoDaysAgoString(),
    });

    Get.reset();
    Get.testMode = true;
    await Get.putAsync(() => StorageService().init());
    await Get.putAsync(() => AudioService().init());
    await Get.putAsync(() => AdsService().init());
  });

  tearDown(() async {
    Get.reset();
  });

  test('Daily streak repair with coins and free/ad restore preserves streak', () async {
    final storage = StorageService.to;
    expect(storage.isStreakBroken(), isTrue);
    expect(storage.dailyStreak.value, 5);

    // Coins restore spends 150 coins & heals streak so next claim becomes Day 6
    final restored = await storage.restoreBrokenStreakWithCoins();
    expect(restored, isTrue);
    expect(storage.coins.value, 5000 - AppConstants.streakRepairCoinCost);
    expect(storage.isStreakBroken(), isFalse);
    expect(storage.isDailyRewardClaimable(), isTrue);

    final reward = await storage.claimDailyReward();
    expect(reward, AppConstants.dailyRewards[5]); // 6th day (index 5)
    expect(storage.dailyStreak.value, 6);
  });

  test('Streak Freeze auto-protects a broken streak on daily claim', () async {
    final storage = StorageService.to;
    expect(storage.isStreakBroken(), isTrue);

    final bought = await storage.buyStreakFreeze();
    expect(bought, isTrue);
    expect(storage.streakFreezeCount.value, 1);
    expect(storage.coins.value, 5000 - AppConstants.streakRepairCoinCost);

    // Claiming while broken should auto-consume 1 freeze & continue streak 5 -> 6
    final reward = await storage.claimDailyReward();
    expect(reward, AppConstants.dailyRewards[5]);
    expect(storage.dailyStreak.value, 6);
    expect(storage.streakFreezeCount.value, 0);
  });

  test('Insufficient coins prevents streak repair or freeze purchase', () async {
    final storage = StorageService.to;
    await storage.spendCoins(4950); // 50 remaining
    expect(storage.coins.value, 50);

    expect(await storage.buyStreakFreeze(), isFalse);
    expect(await storage.restoreBrokenStreakWithCoins(), isFalse);
    expect(storage.coins.value, 50);

    // Free/ad restore works even with 50 coins
    expect(await storage.restoreBrokenStreakFree(), isTrue);
    expect(storage.isStreakBroken(), isFalse);
  });

  test('Leaderboard Frames & Badges unlock, equip, cache, and merge cleanly', () async {
    final storage = StorageService.to;

    // Frame purchase & equip
    expect(
      await storage.buyAndUnlockLeaderboardFrame(LeaderboardFrameType.cyan),
      isTrue,
    );
    expect(storage.coins.value, 5000 - 300);
    expect(storage.equippedLeaderboardFrame.value, LeaderboardFrameType.cyan.name);
    expect(
      storage.unlockedLeaderboardFrames,
      containsAll(['classic', 'cyan']),
    );

    // Badge purchase & equip
    expect(
      await storage.buyAndUnlockLeaderboardBadge(LeaderboardBadgeType.grandChamp),
      isTrue,
    );
    expect(storage.coins.value, 5000 - 300 - 1500);
    expect(
      storage.equippedLeaderboardBadge.value,
      LeaderboardBadgeType.grandChamp.name,
    );

    // Cached leaderboard round-trips other users' frameType & badgeType and current user's live style
    await storage.saveCachedLeaderboard([
      LeaderboardUser(
        rank: 1,
        name: 'CloudLeader',
        countryFlag: '🇺🇸',
        stars: 999,
        level: 300,
        frameType: LeaderboardFrameType.diamond.name,
        badgeType: LeaderboardBadgeType.aquaMaster.name,
      ),
      LeaderboardUser(
        rank: 2,
        name: 'Player (You)',
        countryFlag: '🇮🇳',
        stars: 100,
        level: 20,
        isCurrentUser: true,
      ),
    ]);

    final cached = storage.getCachedLeaderboard();
    expect(cached.length, 2);
    expect(cached[0].frameType, LeaderboardFrameType.diamond.name);
    expect(cached[0].badgeType, LeaderboardBadgeType.aquaMaster.name);
    expect(cached[1].isCurrentUser, isTrue);
    expect(cached[1].frameType, LeaderboardFrameType.cyan.name);
    expect(cached[1].badgeType, LeaderboardBadgeType.grandChamp.name);

    // Cloud merge takes max streakFreezeCount & union of frames/badges
    await storage.mergeAndRestoreFromCloudMap({
      'streakFreezeCount': 3,
      'unlockedLeaderboardFrames': ['classic', 'gold'],
      'unlockedLeaderboardBadges': ['none', 'starAce'],
    });
    expect(storage.streakFreezeCount.value, 3);
    expect(storage.unlockedLeaderboardFrames, containsAll(['classic', 'cyan', 'gold']));
    expect(
      storage.unlockedLeaderboardBadges,
      containsAll(['none', 'starAce', 'grandChamp']),
    );
  });

  testWidgets('DailyRewardView broken streak dialog & UI have zero overflows at 320x568 & 1.35x',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;

    try {
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.35),
            ),
            child: widget!,
          ),
          home: const DailyRewardView(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      // Post-frame check opens _StreakBrokenDialog with Coins & Watch Ad options
      expect(find.text('STREAK AT RISK!'), findsOneWidget);
      expect(
        find.text('RESTORE STREAK (${AppConstants.streakRepairCoinCost} COINS)'),
        findsOneWidget,
      );
      expect(find.text('RESTORE FREE (WATCH AD)'), findsOneWidget);

      // Tap Coins restore button inside dialog
      await tester.tap(
        find.text('RESTORE STREAK (${AppConstants.streakRepairCoinCost} COINS)'),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      expect(StorageService.to.isStreakBroken(), isFalse);
      expect(StorageService.to.coins.value, 5000 - AppConstants.streakRepairCoinCost);
      expect(find.text('STREAK AT RISK!'), findsNothing);
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors.map((e) => e.toString()).toList(), isEmpty);

    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('LeaderboardView & LeaderboardStyleDialog customize frames and badges with zero overflows',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;

    try {
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.35),
            ),
            child: widget!,
          ),
          home: const LeaderboardView(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      final lbController = Get.find<LeaderboardController>();
      lbController.isLoading.value = false;
      lbController.isUserLoggedIn.value = true;
      lbController.currentUserRank.value = 1;
      lbController.userTotalStars.value = 345;
      lbController.userLevel.value = 120;
      lbController.leaderboardUsers.assignAll([
        LeaderboardUser(
          rank: 1,
          name: 'HeroPlayer (You)',
          countryFlag: '🇮🇳',
          stars: 345,
          level: 120,
          isCurrentUser: true,
        ),
      ]);
      await tester.pump(const Duration(milliseconds: 300));

      // Open Profile Style customization dialog
      await tester.tap(find.byTooltip('Customize Frame & Badge'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('PROFILE STYLE'), findsOneWidget);

      // Buy & equip Royal Gold frame (650 coins)
      await tester.tap(find.text('Royal Gold'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        StorageService.to.equippedLeaderboardFrame.value,
        LeaderboardFrameType.gold.name,
      );
      expect(StorageService.to.coins.value, 5000 - 650);

      // Switch to Name Badges tab & buy Star Ace (350 coins)
      await tester.tap(find.text('Name Badges'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Star Ace'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        StorageService.to.equippedLeaderboardBadge.value,
        LeaderboardBadgeType.starAce.name,
      );
      expect(StorageService.to.coins.value, 5000 - 650 - 350);

      // Close dialog cleanly
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('PROFILE STYLE'), findsNothing);
      expect(find.byType(LeaderboardBadgeChip), findsWidgets);
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors.map((e) => e.toString()).toList(), isEmpty);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
