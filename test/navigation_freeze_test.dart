import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/daily_reward/daily_reward_view.dart';
import 'package:water_bottle_ais/features/home/home_view.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_controller.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_view.dart';
import 'package:water_bottle_ais/features/levels/level_select_view.dart';
import 'package:water_bottle_ais/features/settings/settings_controller.dart';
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

    SharedPreferences.setMockInitialValues({
      'asm_google_promo_shown': true,
      'asm_tutorial_completed': true,
      'asm_zoom_hint_shown': true,
      'asm_coins': 250,
      'asm_daily_streak': 1,
      'asm_last_daily_claim': DateTime.now().toIso8601String(),
      'asm_unlocked_level': 7,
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

  Widget buildApp() {
    return GetMaterialApp(
      initialRoute: '/home',
      defaultTransition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
      getPages: [
        GetPage(
          name: '/home',
          page: () => const HomeView(),
          transition: Transition.fade,
        ),
        GetPage(
          name: '/leaderboard',
          page: () => const LeaderboardView(),
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/settings',
          page: () => const SettingsView(),
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/levels',
          page: () => const LevelSelectView(),
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/shop',
          page: () => const ShopView(),
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/daily-reward',
          page: () => const DailyRewardView(),
          transition: Transition.rightToLeft,
        ),
      ],
    );
  }

  void configureTestViewport(WidgetTester tester) {
    // Ahem test font glyphs are 1em squares (~2x wider than Roboto), so use a
    // wider logical viewport to avoid Ahem-only Row overflow assertions.
    tester.view.physicalSize = const Size(640, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 200));
  }

  Future<void> cleanupWidgetTree(WidgetTester tester) async {
    if (Get.isSnackbarOpen) {
      Get.closeAllSnackbars();
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets(
      'Leaderboard opens, closes cleanly even with active snackbar, and survives quick reopen',
      (WidgetTester tester) async {
    configureTestViewport(tester);

    await tester.pumpWidget(buildApp());
    await tester.pump(const Duration(milliseconds: 100));

    // Double-tap Leaderboard on Home: navigation guard ensures only one route opens
    await tester.tap(find.text('Leaderboard'));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Leaderboard'), warnIfMissed: false);
    await pumpTransition(tester);

    expect(find.byType(LeaderboardView), findsOneWidget);
    expect(Get.isRegistered<LeaderboardController>(), isTrue);

    // Simulate a sign-in / error snackbar open while user taps Back
    Get.snackbar(
      'Welcome!',
      'Signed in',
      duration: const Duration(seconds: 3),
    );
    await tester.pump(const Duration(milliseconds: 50));

    // Tap Back — must close LeaderboardView instead of only dismissing snackbar
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await pumpTransition(tester);

    expect(find.byType(LeaderboardView), findsNothing);
    expect(find.text('PLAY NOW'), findsOneWidget);
    expect(Get.isRegistered<LeaderboardController>(), isTrue);

    // Reopen Leaderboard immediately and close again
    await tester.tap(find.text('Leaderboard'));
    await pumpTransition(tester);
    expect(find.byType(LeaderboardView), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await pumpTransition(tester);
    expect(find.byType(LeaderboardView), findsNothing);
    expect(find.text('PLAY NOW'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cleanupWidgetTree(tester);
  });

  testWidgets(
      'Settings resists double-tap open and closes cleanly with active snackbar',
      (WidgetTester tester) async {
    configureTestViewport(tester);

    await tester.pumpWidget(buildApp());
    await tester.pump(const Duration(milliseconds: 100));

    // Rapid double-tap on Settings button from Home
    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Settings'), warnIfMissed: false);
    await pumpTransition(tester);

    expect(find.byType(SettingsView), findsOneWidget);
    expect(Get.isRegistered<SettingsController>(), isTrue);

    // Open snackbar while inside Settings
    Get.snackbar(
      'Progress Reset',
      'Reset completed',
      duration: const Duration(seconds: 3),
    );
    await tester.pump(const Duration(milliseconds: 50));

    // Single tap on Back pops cleanly back to Home (proving no duplicate route stacked)
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await pumpTransition(tester);

    expect(find.byType(SettingsView), findsNothing);
    expect(find.text('PLAY NOW'), findsOneWidget);
    expect(Get.isRegistered<SettingsController>(), isTrue);
    expect(tester.takeException(), isNull);

    await cleanupWidgetTree(tester);
  });

  testWidgets('Levels, Shop, and Daily Reward open and close cleanly',
      (WidgetTester tester) async {
    configureTestViewport(tester);

    await tester.pumpWidget(buildApp());
    await tester.pump(const Duration(milliseconds: 100));

    // Levels
    await tester.tap(find.text('Levels'));
    await pumpTransition(tester);
    expect(find.byType(LevelSelectView), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await pumpTransition(tester);
    expect(find.byType(LevelSelectView), findsNothing);
    expect(find.text('PLAY NOW'), findsOneWidget);

    // Shop (with snackbar open)
    await tester.tap(find.text('Shop'));
    await pumpTransition(tester);
    expect(find.byType(ShopView), findsOneWidget);
    Get.snackbar('Equipped!', 'Skin active', duration: const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await pumpTransition(tester);
    expect(find.byType(ShopView), findsNothing);
    expect(find.text('PLAY NOW'), findsOneWidget);

    // Daily Reward
    await tester.tap(find.text('Daily'));
    await pumpTransition(tester);
    expect(find.byType(DailyRewardView), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await pumpTransition(tester);
    expect(find.byType(DailyRewardView), findsNothing);
    expect(find.text('PLAY NOW'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cleanupWidgetTree(tester);
  });
}
