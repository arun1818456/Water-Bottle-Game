import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/settings/settings_controller.dart';
import 'package:water_bottle_ais/features/settings/settings_view.dart';

class _FakeConsentInformation implements ConsentInformation {
  PrivacyOptionsRequirementStatus status =
      PrivacyOptionsRequirementStatus.notRequired;
  bool allowAds = true;

  @override
  Future<bool> canRequestAds() async => allowAds;

  @override
  Future<ConsentStatus> getConsentStatus() async => ConsentStatus.obtained;

  @override
  Future<PrivacyOptionsRequirementStatus>
      getPrivacyOptionsRequirementStatus() async => status;

  @override
  Future<bool> isConsentFormAvailable() async => true;

  @override
  void requestConsentInfoUpdate(
    ConsentRequestParameters params,
    OnConsentInfoUpdateSuccessListener successListener,
    OnConsentInfoUpdateFailureListener failureListener,
  ) {
    successListener();
  }

  @override
  Future<void> reset() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ConsentInformation originalConsentInstance;
  late _FakeConsentInformation fakeConsent;

  const umpChannel = MethodChannel('plugins.flutter.io/google_mobile_ads/ump');

  setUp(() async {
    originalConsentInstance = ConsentInformation.instance;
    fakeConsent = _FakeConsentInformation();
    ConsentInformation.instance = fakeConsent;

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
    ConsentInformation.instance = originalConsentInstance;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(umpChannel, null);
    Get.reset();
  });

  test('AdsService.refreshPrivacyOptionsStatus reflects UMP requirement status',
      () async {
    final ads = AdsService.to;

    fakeConsent.status = PrivacyOptionsRequirementStatus.notRequired;
    await ads.refreshPrivacyOptionsStatus();
    expect(ads.isPrivacyOptionsRequired.value, isFalse);

    fakeConsent.status = PrivacyOptionsRequirementStatus.required;
    await ads.refreshPrivacyOptionsStatus();
    expect(ads.isPrivacyOptionsRequired.value, isTrue);
  });

  test('AdsService.showPrivacyOptionsForm invokes UMP form and updates consent state',
      () async {
    var formShown = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(umpChannel, (MethodCall call) async {
      if (call.method == 'UserMessagingPlatform#showPrivacyOptionsForm') {
        formShown = true;
        fakeConsent.allowAds = true;
        fakeConsent.status = PrivacyOptionsRequirementStatus.required;
        return null;
      }
      return null;
    });

    final ads = AdsService.to;
    fakeConsent.allowAds = false;
    final error = await ads.showPrivacyOptionsForm();

    expect(formShown, isTrue);
    expect(error, isNull);
    expect(ads.canRequestAds, isTrue);
    expect(ads.isPrivacyOptionsRequired.value, isTrue);
  });

  testWidgets(
      'SettingsView shows Ad Privacy Options only when required and opens form without overflow',
      (tester) async {
    var formShown = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(umpChannel, (MethodCall call) async {
      if (call.method == 'UserMessagingPlatform#showPrivacyOptionsForm') {
        formShown = true;
        return null;
      }
      return null;
    });

    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    fakeConsent.status = PrivacyOptionsRequirementStatus.notRequired;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 568),
          textScaler: TextScaler.linear(1.35),
        ),
        child: const GetMaterialApp(home: SettingsView()),
      ),
    );
    await tester.pumpAndSettle();

    // Scroll to ABOUT & COMMUNITY section so ListView builds those rows.
    await tester.scrollUntilVisible(
      find.text('Privacy Policy'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Ad Privacy Options'), findsNothing);

    fakeConsent.status = PrivacyOptionsRequirementStatus.required;
    await AdsService.to.refreshPrivacyOptionsStatus();
    await tester.pumpAndSettle();

    final optionFinder = find.text('Ad Privacy Options');
    await tester.scrollUntilVisible(
      optionFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(optionFinder, findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(optionFinder);
    await tester.pumpAndSettle();

    expect(formShown, isTrue);
    expect(Get.isRegistered<SettingsController>(), isTrue);

    Get.closeAllSnackbars();
    await tester.pumpAndSettle(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
