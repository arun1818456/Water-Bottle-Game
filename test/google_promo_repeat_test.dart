import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/constants/app_constants.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/home/home_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void mockAudioChannels() {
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
  }

  setUp(() {
    mockAudioChannels();
    Get.reset();
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('StorageService local 2-day Google Cloud promo scheduling', () {
    test('shows on fresh install when logged out, repeats every 2 days, and stops when signed in', () async {
      SharedPreferences.setMockInitialValues({});
      await Get.putAsync(() => StorageService().init());

      final storage = StorageService.to;
      final day0 = DateTime(2026, 12, 1, 10, 0);

      expect(storage.shouldShowGooglePromo(isLoggedIn: true, now: day0), isFalse);
      expect(storage.shouldShowGooglePromo(isLoggedIn: false, now: day0), isTrue);

      var cloudNotified = false;
      storage.onDataChanged = () => cloudNotified = true;

      await storage.setGooglePromoShown(now: day0);

      // Strictly local-only: must not notify cloud sync
      expect(cloudNotified, isFalse);

      // Before 2 days -> suppressed
      expect(
        storage.shouldShowGooglePromo(
          isLoggedIn: false,
          now: day0.add(const Duration(days: AppConstants.googlePromoRepeatDays) - const Duration(minutes: 1)),
        ),
        isFalse,
      );

      // Exactly 2 days later -> shows again while logged out
      final day2 = day0.add(const Duration(days: AppConstants.googlePromoRepeatDays));
      expect(storage.shouldShowGooglePromo(isLoggedIn: false, now: day2), isTrue);

      // Marking shown on day 2 schedules the next reminder for day 4
      await storage.setGooglePromoShown(now: day2);
      expect(
        storage.shouldShowGooglePromo(
          isLoggedIn: false,
          now: day2.add(const Duration(days: 1)),
        ),
        isFalse,
      );
      expect(
        storage.shouldShowGooglePromo(
          isLoggedIn: false,
          now: day2.add(const Duration(days: 2)),
        ),
        isTrue,
      );

      // Never shows if already signed in with Google
      expect(
        storage.shouldShowGooglePromo(
          isLoggedIn: true,
          now: day2.add(const Duration(days: 10)),
        ),
        isFalse,
      );
    });

    test('migrates legacy asm_google_promo_shown flag to local timestamp', () async {
      SharedPreferences.setMockInitialValues({
        'asm_google_promo_shown': true,
      });
      await Get.putAsync(() => StorageService().init());

      final storage = StorageService.to;
      expect(storage.getGooglePromoLastShownMs(), greaterThan(0));
      expect(storage.shouldShowGooglePromo(isLoggedIn: false), isFalse);
      expect(
        storage.shouldShowGooglePromo(
          isLoggedIn: false,
          now: DateTime.now().add(const Duration(days: 2, minutes: 1)),
        ),
        isTrue,
      );
    });
  });

  group('HomeView GoogleFeaturesDialog 2-day repeat behavior', () {
    Future<void> initServices(
      WidgetTester tester,
      Map<String, Object> prefs,
    ) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues(prefs);
        await Get.putAsync(() => StorageService().init());
        await Get.putAsync(() => AudioService().init());
        await Get.putAsync(() => AdsService().init());
      });
    }

    testWidgets('shows enhanced Cloud dialog on HomeView when 2 days have elapsed and user is logged out', (tester) async {
      final twoDaysAgo = DateTime.now()
          .subtract(const Duration(days: 2, minutes: 5))
          .millisecondsSinceEpoch;

      await initServices(tester, {
        'asm_google_promo_shown': true,
        'asm_google_promo_last_shown_ms': twoDaysAgo,
        'asm_unlocked_level': 9,
        'asm_coins': 420,
      });

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const GetMaterialApp(home: HomeView()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('SAVE YOUR PROGRESS'), findsOneWidget);
      expect(find.text('CONTINUE WITH GOOGLE'), findsOneWidget);
      expect(find.text('Lvl 9'), findsOneWidget);
      expect(StorageService.to.getGooglePromoLastShownMs(), greaterThan(twoDaysAgo));

      await tester.tap(find.text('Maybe Later'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('does not show Cloud dialog when user is already signed in with Google', (tester) async {
      final tenDaysAgo = DateTime.now()
          .subtract(const Duration(days: 10))
          .millisecondsSinceEpoch;

      await initServices(tester, {
        'asm_google_promo_shown': true,
        'asm_google_promo_last_shown_ms': tenDaysAgo,
        'asm_user_email': 'player@gmail.com',
      });

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const GetMaterialApp(home: HomeView()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('SAVE YOUR PROGRESS'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
