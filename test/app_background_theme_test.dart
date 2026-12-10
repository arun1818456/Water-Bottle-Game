import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/constants/app_constants.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/core/widgets/app_screen_background.dart';
import 'package:water_bottle_ais/features/home/home_view.dart';
import 'package:water_bottle_ais/features/home/widgets/home_animated_background.dart';
import 'package:water_bottle_ais/features/settings/settings_view.dart';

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
        'buildNumber': '11',
      },
    );

    SharedPreferences.setMockInitialValues({
      'asm_google_promo_shown': true,
      'asm_tutorial_completed': true,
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

  test('StorageService persists appBackgroundTheme and falls back safely', () async {
    expect(
      StorageService.to.activeAppBackgroundTheme,
      equals(AppBackgroundThemeType.deepOcean),
    );

    await StorageService.to.setAppBackgroundTheme(
      AppBackgroundThemeType.royalNebula,
    );
    expect(
      StorageService.to.activeAppBackgroundTheme,
      equals(AppBackgroundThemeType.royalNebula),
    );

    // Re-init reads persisted theme
    Get.delete<StorageService>(force: true);
    await Get.putAsync(() => StorageService().init());
    expect(
      StorageService.to.activeAppBackgroundTheme,
      equals(AppBackgroundThemeType.royalNebula),
    );

    // Invalid value falls back to deepOcean
    SharedPreferences.setMockInitialValues({
      'asm_app_background_theme': 'non_existent_theme',
    });
    Get.delete<StorageService>(force: true);
    await Get.putAsync(() => StorageService().init());
    expect(
      StorageService.to.activeAppBackgroundTheme,
      equals(AppBackgroundThemeType.deepOcean),
    );
  });

  testWidgets('AppScreenBackground renders all 6 procedural themes with zero Image assets',
      (tester) async {
    for (final theme in AppBackgroundThemeType.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppScreenBackground(themeOverride: theme),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(Image), findsNothing);
    }
  });

  testWidgets('SettingsView updates App Background Theme while HomeView stays dynamic',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const GetMaterialApp(home: SettingsView()));
    await tester.pump(const Duration(milliseconds: 250));

    await tester.scrollUntilVisible(
      find.text('App Background Theme'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('App Background Theme'), findsOneWidget);
    // Collapsed by default
    expect(find.text('Emerald Lagoon'), findsNothing);

    // Open dropdown
    await tester.ensureVisible(find.text('App Background Theme'));
    await tester.pump();
    await tester.tap(find.text('App Background Theme'));
    await tester.pumpAndSettle();

    final emeraldTile = find.text('Emerald Lagoon');
    await tester.scrollUntilVisible(
      emeraldTile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(emeraldTile);
    await tester.pump();
    await tester.tap(emeraldTile);
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      StorageService.to.activeAppBackgroundTheme,
      equals(AppBackgroundThemeType.emeraldLagoon),
    );

    // Collapse dropdown again
    await tester.ensureVisible(find.text('App Background Theme'));
    await tester.pump();
    await tester.tap(find.text('App Background Theme'));
    await tester.pumpAndSettle();
    expect(find.text('Emerald Lagoon'), findsNothing);

    // Home screen keeps its own dynamic time-of-day backdrop
    await tester.pumpWidget(const GetMaterialApp(home: HomeView()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(HomeAnimatedBackground), findsOneWidget);
    expect(find.byType(AppScreenBackground), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('SettingsView App Background Theme card has zero overflow at 320x568 @ 1.35x',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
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
          home: const SettingsView(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.scrollUntilVisible(
        find.text('App Background Theme'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('App Background Theme'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Obsidian Gold'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 200));
    } finally {
      FlutterError.onError = prevOnError;
    }

    expect(errors, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
