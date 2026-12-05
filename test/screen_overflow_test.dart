import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/core/widgets/free_coins_dialog.dart';
import 'package:water_bottle_ais/core/widgets/google_features_dialog.dart';
import 'package:water_bottle_ais/core/widgets/internet_required_dialog.dart';
import 'package:water_bottle_ais/core/widgets/profile_auth_dialog.dart';
import 'package:water_bottle_ais/features/daily_reward/daily_reward_view.dart';
import 'package:water_bottle_ais/features/game/game_view.dart';
import 'package:water_bottle_ais/features/game/widgets/defeat_dialog.dart';
import 'package:water_bottle_ais/features/game/widgets/leaderboard_rank_up_dialog.dart';
import 'package:water_bottle_ais/features/game/widgets/pause_dialog.dart';
import 'package:water_bottle_ais/features/game/widgets/victory_dialog.dart';
import 'package:water_bottle_ais/features/home/home_view.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_controller.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_view.dart';
import 'package:water_bottle_ais/features/levels/level_select_view.dart';
import 'package:water_bottle_ais/features/settings/settings_view.dart';
import 'package:water_bottle_ais/features/shop/shop_view.dart';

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
      'asm_google_promo_shown': true,
      'asm_tutorial_completed': true,
      'asm_zoom_hint_shown': true,
      'asm_coins': 125000,
      'asm_daily_streak': 105,
      'asm_unlocked_level': 120,
    });

    Get.reset();
    Get.testMode = true;
    await Get.putAsync(() => StorageService().init());
    await Get.putAsync(() => AudioService().init());
    await Get.putAsync(() => AdsService().init());
  });

  tearDown(() {
    Get.reset();
  });

  Future<void> pumpCompactWithTextScale(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(320, 568),
    double textScale = 1.35,
    String? label,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
    };

    try {
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: widget!,
          ),
          home: child,
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(
      errors.map((e) => e.toString()).toList(),
      isEmpty,
      reason: 'Unexpected layout/overflow errors on ${label ?? child.runtimeType}',
    );
  }

  testWidgets('HomeView has zero overflows at 320x568 and 1.35x text scale',
      (tester) async {
    await pumpCompactWithTextScale(tester, const HomeView());
    expect(find.text('PLAY NOW'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('LevelSelectView has zero overflows at 320x568 and 1.35x text scale',
      (tester) async {
    await pumpCompactWithTextScale(tester, const LevelSelectView());
    expect(find.text('SELECT LEVEL'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ShopView tabs have zero overflows at 320x568 and 1.35x text scale',
      (tester) async {
    await pumpCompactWithTextScale(tester, const ShopView());
    expect(find.text('COSMETIC SHOP'), findsOneWidget);

    await tester.tap(find.text('Themes & BG'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('DailyRewardView claimable and claimed states have zero overflows',
      (tester) async {
    await pumpCompactWithTextScale(tester, const DailyRewardView());
    expect(find.text('DAILY REWARDS'), findsOneWidget);

    // Also verify claimed state banner
    await StorageService.to.claimDailyReward();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('SettingsView guest and signed-in cards have zero overflows',
      (tester) async {
    await pumpCompactWithTextScale(tester, const SettingsView());
    expect(find.text('SETTINGS'), findsOneWidget);

    StorageService.to.userEmail.value = 'verylongplayername@example.com';
    await StorageService.to.setUserName('Very Long Player Name Example', notifyCloud: false);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('LeaderboardView guest and populated podium/list have zero overflows',
      (tester) async {
    await pumpCompactWithTextScale(tester, const LeaderboardView());
    expect(find.text('LEADERBOARD'), findsOneWidget);

    final lbController = Get.find<LeaderboardController>();
    lbController.isLoading.value = false;
    lbController.isUserLoggedIn.value = true;
    lbController.currentUserRank.value = 4;
    lbController.previousUserRank.value = 8;
    lbController.hasRankClimbed.value = true;
    lbController.userTotalStars.value = 345;
    lbController.userLevel.value = 120;
    lbController.starsToNextRank.value = 15;
    lbController.leaderboardUsers.assignAll([
      LeaderboardUser(rank: 1, name: 'ChampionPlayerOne', countryFlag: '🇮🇳', stars: 1800, level: 600),
      LeaderboardUser(rank: 2, name: 'RunnerUpPlayerTwo', countryFlag: '🇺🇸', stars: 1500, level: 500),
      LeaderboardUser(rank: 3, name: 'ThirdPlaceLegend', countryFlag: '🇬🇧', stars: 1200, level: 400),
      LeaderboardUser(rank: 4, name: 'SuperLongCurrentUserName (You)', countryFlag: '🇮🇳', stars: 345, level: 120, isCurrentUser: true),
      LeaderboardUser(rank: 5, name: 'FifthPlayer', countryFlag: '🇨🇦', stars: 310, level: 110),
    ]);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('GameView has zero overflows at 320x568 and 1.35x text scale',
      (tester) async {
    await pumpCompactWithTextScale(tester, const GameView(levelId: 1));
    expect(find.text('LEVEL 1'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('All dialogs have zero overflows at 320x568 and 1.35x text scale',
      (tester) async {
    final dialogs = <Widget>[
      VictoryDialog(
        levelId: 120,
        stars: 3,
        baseCoins: 40,
        onNextLevel: () {},
        onRestart: () {},
        onHome: () {},
      ),
      DefeatDialog(
        onUndo: () {},
        onRestart: () {},
        onAddBottle: () {},
      ),
      PauseDialog(
        onResume: () {},
        onRestart: () {},
        onHome: () {},
      ),
      const FreeCoinsDialog(),
      const GoogleFeaturesDialog(),
      const ProfileAuthDialog(),
      const InternetRequiredDialog(
        title: 'Internet Required',
        message: 'Connect to internet to continue.',
      ),
      LeaderboardRankUpDialog(
        oldBoard: [
          LeaderboardUser(rank: 1, name: 'PlayerOne', countryFlag: '🇮🇳', stars: 500, level: 200),
          LeaderboardUser(rank: 2, name: 'You (You)', countryFlag: '🇮🇳', stars: 400, level: 120, isCurrentUser: true),
        ],
        newBoard: [
          LeaderboardUser(rank: 1, name: 'You (You)', countryFlag: '🇮🇳', stars: 520, level: 121, isCurrentUser: true),
          LeaderboardUser(rank: 2, name: 'PlayerOne', countryFlag: '🇮🇳', stars: 500, level: 200),
        ],
        oldRank: 2,
        newRank: 1,
        oldStars: 400,
        newStars: 520,
      ),
    ];

    for (final dialog in dialogs) {
      await pumpCompactWithTextScale(
        tester,
        Scaffold(body: Center(child: dialog)),
        label: dialog.runtimeType.toString(),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    }

    // Also test signed-in ProfileAuthDialog with long name & email
    StorageService.to.userEmail.value = 'verylongplayername@example.com';
    await StorageService.to.setUserName('Very Long Signed In Player', notifyCloud: false);
    await pumpCompactWithTextScale(
      tester,
      const Scaffold(body: Center(child: ProfileAuthDialog())),
      label: 'ProfileAuthDialog(SignedIn)',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });
}
