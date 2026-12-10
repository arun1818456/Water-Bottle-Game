import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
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

  testWidgets(
      'SettingsView shows Reset Progress for guest and only Delete Account & Data (with confirmation dialog) when signed in',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const GetMaterialApp(home: SettingsView()));
    await tester.pumpAndSettle();

    // Scroll to GAME DATA section
    await tester.scrollUntilVisible(
      find.text('GAME DATA'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.scrollUntilVisible(
      find.text('Reset Progress'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    // Guest state: only Reset Progress
    expect(find.text('Reset Progress'), findsOneWidget);
    expect(find.text('Delete Account & Data'), findsNothing);

    // Signed-in state: only Delete Account & Data (not Reset Progress)
    StorageService.to.userEmail.value = 'player@gmail.com';
    await tester.pumpAndSettle();

    expect(find.text('Reset Progress'), findsNothing);
    expect(find.text('Delete Account & Data'), findsOneWidget);

    await tester.ensureVisible(find.text('Delete Account & Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Account & Data'));
    await tester.pumpAndSettle();

    // Confirmation dialog appears
    expect(find.text('Delete Account & Data?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Delete Forever'), findsOneWidget);

    // Dismiss dialog cleanly
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Account & Data?'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
