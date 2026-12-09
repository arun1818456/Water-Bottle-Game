import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/constants/app_constants.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_controller.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_view.dart';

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

    SharedPreferences.setMockInitialValues({});
    Get.reset();
    Get.testMode = true;
    await Get.putAsync(() => StorageService().init());
    await Get.putAsync(() => AudioService().init());
  });

  tearDown(() {
    Get.reset();
  });

  group('Leaderboard Controller & Ranking Tests (Zero Dummy Data & Cached Cloud Architecture)', () {
    test('Guest user has zero static dummy data and prompts login', () {
      final controller = Get.put(LeaderboardController());

      // Guests must sign in with Google (no dummy data)
      expect(controller.isUserLoggedIn.value, isFalse);
      expect(controller.leaderboardUsers.isEmpty, isTrue);
      expect(controller.currentUserRank.value, equals(0));
    });

    test('Logged-in user with cached real Firebase users climbs rank offline when surpassing stars', () async {
      await StorageService.to.setUserEmail('player@gmail.com');
      // Cache real Firebase users in local storage
      await StorageService.to.saveCachedLeaderboard([
        LeaderboardUser(rank: 1, name: 'RealUser1', countryFlag: '🇮🇳', stars: 50, level: 18),
        LeaderboardUser(rank: 2, name: 'RealUser2', countryFlag: '🇺🇸', stars: 30, level: 11),
        LeaderboardUser(rank: 3, name: 'RealUser3', countryFlag: '🇮🇳', stars: 25, level: 9),
        LeaderboardUser(rank: 4, name: 'RealUser4', countryFlag: '🇬🇧', stars: 20, level: 7),
        LeaderboardUser(rank: 5, name: 'RealUser5', countryFlag: '🇮🇳', stars: 10, level: 4),
      ]);

      final controller = Get.put(LeaderboardController());
      await Future<void>.delayed(Duration.zero);

      expect(controller.isUserLoggedIn.value, isTrue);
      expect(controller.leaderboardUsers.length, equals(6));
      expect(controller.currentUserRank.value, equals(6));

      // Exact tie at 10 stars remains #6 (below 10-star user)
      final tieBoard = StorageService.to.getCachedLeaderboard(overrideUserStars: 10);
      expect(tieBoard.firstWhere((u) => u.isCurrentUser).rank, equals(6));

      // Earn 12 stars (> 10) -> overtakes RealUser5 (10 stars) and moves to #5
      for (var lvl = 1; lvl <= 4; lvl++) {
        await StorageService.to.completeLevel(lvl, 3);
      }
      await controller.refreshLeaderboard();

      expect(controller.userTotalStars.value, equals(12));
      expect(controller.currentUserRank.value, equals(5));
      expect(controller.hasRankClimbed.value, isTrue);
      expect(controller.previousUserRank.value, equals(6));
      expect(controller.leaderboardUsers[4].isCurrentUser, isTrue);
      expect(controller.leaderboardUsers[5].name, equals('RealUser5'));
    });

    test('Logged-in user without cached players falls back to single-user leaderboard', () async {
      await StorageService.to.setUserEmail('player@gmail.com');
      final starsMap = <int, int>{};
      for (var i = 1; i <= AppConstants.totalHandcraftedLevels; i++) {
        starsMap[i] = 3;
      }
      StorageService.to.levelStars.assignAll(starsMap);

      final controller = Get.put(LeaderboardController());
      await Future<void>.delayed(Duration.zero);

      expect(controller.isUserLoggedIn.value, isTrue);
      expect(controller.userTotalStars.value, equals(AppConstants.totalHandcraftedLevels * 3));
      expect(controller.leaderboardUsers.length, equals(1));
      expect(controller.currentUserRank.value, equals(1));
      expect(controller.leaderboardUsers.first.isCurrentUser, isTrue);
    });

    testWidgets('Top 3 podium cards display each player level alongside stars', (tester) async {
      await StorageService.to.setUserEmail('player@gmail.com');
      await StorageService.to.saveCachedLeaderboard([
        LeaderboardUser(rank: 1, name: 'ApexOne', countryFlag: '🇮🇳', stars: 260, level: 88),
        LeaderboardUser(rank: 2, name: 'SilverTwo', countryFlag: '🇺🇸', stars: 190, level: 64),
        LeaderboardUser(rank: 3, name: 'BronzeThree', countryFlag: '🇬🇧', stars: 140, level: 45),
        LeaderboardUser(rank: 4, name: 'FourthHero', countryFlag: '🇨🇦', stars: 90, level: 22),
      ]);

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const GetMaterialApp(home: LeaderboardView()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Lv 88'), findsOneWidget);
      expect(find.text('Lv 64'), findsOneWidget);
      expect(find.text('Lv 45'), findsOneWidget);
      expect(find.text('Lv 22'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    test('Completed-level star percentage calculates earned stars over completed levels * 3', () async {
      // Fresh player: 0 completed levels -> 0%
      expect(StorageService.to.completedLevelsCount, equals(0));
      expect(StorageService.to.starCompletionPercentage, equals(0));

      // Complete 4 levels with 9 total stars out of 12 (4 * 3) => 75%
      await StorageService.to.completeLevel(1, 3);
      await StorageService.to.completeLevel(2, 2);
      await StorageService.to.completeLevel(3, 2);
      await StorageService.to.completeLevel(4, 2);

      expect(StorageService.to.completedLevelsCount, equals(4));
      expect(StorageService.to.maxStarsForCompletedLevels, equals(12));
      expect(StorageService.to.totalStarsCollected, equals(9));
      expect(StorageService.to.starCompletionPercentage, equals(75));

      final user = LeaderboardUser(
        rank: 1,
        name: 'Tester',
        countryFlag: '🇮🇳',
        stars: 9,
        level: 5,
        completedLevels: 4,
      );
      expect(user.starCompletionPercentage, equals(75));
      expect(user.starCompletionProgress, closeTo(0.75, 0.001));
    });
  });
}
