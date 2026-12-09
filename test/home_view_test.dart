import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/home/home_view.dart';
import 'package:water_bottle_ais/features/home/widgets/home_animated_background.dart';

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
      'asm_coins': 250,
      'asm_daily_streak': 12,
      'asm_unlocked_level': 7,
    });
    Get.testMode = true;
    await Get.putAsync(() => StorageService().init());
    await Get.putAsync(() => AudioService().init());
    await Get.putAsync(() => AdsService().init());
  });

  tearDown(() {
    Get.reset();
  });

  Future<void> pumpAtSize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const GetMaterialApp(
        home: HomeView(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('HomeView renders all mockup elements on 360x740 without overflow',
      (WidgetTester tester) async {
    await pumpAtSize(tester, const Size(360, 740));

    expect(find.text('12'), findsOneWidget);
    expect(find.text('250'), findsOneWidget);
    expect(find.text('Ranks'), findsOneWidget);
    expect(find.text('PLAY NOW'), findsOneWidget);
    expect(find.text('LEVEL 7'), findsOneWidget);
    expect(find.text('Levels'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    expect(find.byType(HomeAnimatedBackground), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('HomeView fits cleanly on compact 320x640 and tall 412x915 screens',
      (WidgetTester tester) async {
    await pumpAtSize(tester, const Size(320, 640));
    expect(find.text('PLAY NOW'), findsOneWidget);
    expect(find.text('Ranks'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpAtSize(tester, const Size(412, 915));
    expect(find.text('PLAY NOW'), findsOneWidget);
    expect(find.text('Ranks'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('HomeAnimatedBackground.phaseForDateTime maps full 24h cycle accurately', () {
    // Morning: 05:00 - 10:59
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 5, 0)),
      HomeTimeOfDayPhase.morning,
    );
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 8, 30)),
      HomeTimeOfDayPhase.morning,
    );
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 10, 59)),
      HomeTimeOfDayPhase.morning,
    );

    // Afternoon: 11:00 - 16:29
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 11, 0)),
      HomeTimeOfDayPhase.afternoon,
    );
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 14, 0)),
      HomeTimeOfDayPhase.afternoon,
    );
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 16, 29)),
      HomeTimeOfDayPhase.afternoon,
    );

    // Evening: 16:30 - 19:29
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 16, 30)),
      HomeTimeOfDayPhase.evening,
    );
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 18, 15)),
      HomeTimeOfDayPhase.evening,
    );
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 19, 29)),
      HomeTimeOfDayPhase.evening,
    );

    // Night: 19:30 - 04:59
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 19, 30)),
      HomeTimeOfDayPhase.night,
    );
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 23, 55)),
      HomeTimeOfDayPhase.night,
    );
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 0, 0)),
      HomeTimeOfDayPhase.night,
    );
    expect(
      HomeAnimatedBackground.phaseForDateTime(DateTime(2026, 6, 15, 4, 59)),
      HomeTimeOfDayPhase.night,
    );
  });

  testWidgets('HomeAnimatedBackground renders all 4 time-of-day phases cleanly',
      (WidgetTester tester) async {
    final testTimes = [
      DateTime(2026, 6, 15, 7, 30),  // morning
      DateTime(2026, 6, 15, 13, 30), // afternoon
      DateTime(2026, 6, 15, 18, 0),  // evening
      DateTime(2026, 6, 15, 22, 30), // night
    ];

    for (final size in const [Size(360, 740), Size(320, 568)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final dt in testTimes) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox.expand(
                child: HomeAnimatedBackground(overrideTime: dt),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
