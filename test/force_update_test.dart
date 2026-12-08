import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/force_update_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/force_update/force_update_view.dart';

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
    Get.testMode = false;
    await Get.putAsync(() => StorageService().init());
    await Get.putAsync(() => AudioService().init());
  });

  tearDown(() {
    Get.reset();
  });

  group('ForceUpdateService (Remote Config + Case 2 Strict Offline Lock)', () {
    test('locks app and persists config when Remote Config requires higher build', () async {
      final service = await Get.putAsync(
        () => ForceUpdateService(
          currentBuildNumberOverride: () async => 11,
          fetchConfigOverride: () async => const RemoteUpdateConfig(
            minBuildNumber: 12,
            forceUpdateEnabled: true,
            updateMessage: 'Please update to v1.8.0 to continue.',
            storeUrl: 'https://play.google.com/store/apps/details?id=com.aruninnovationstudio.water_bottle_ais',
            fetchedFromServer: true,
          ),
        ).init(),
      );

      final locked = await service.checkForUpdate();

      expect(locked, isTrue);
      expect(service.isUpdateRequired.value, isTrue);
      expect(service.minBuildNumber.value, 12);
      expect(service.currentBuildNumber.value, 11);
      expect(service.updateMessage.value, 'Please update to v1.8.0 to continue.');

      // Persisted for Case 2 offline enforcement
      expect(StorageService.to.forceUpdateEnabled, isTrue);
      expect(StorageService.to.forceUpdateMinBuild, 12);
      expect(
        StorageService.to.forceUpdateMessage,
        'Please update to v1.8.0 to continue.',
      );
    });

    test('remains locked offline when fetch fails after prior server lock (Case 2)', () async {
      // Simulate prior online session having persisted minBuild = 12
      await StorageService.to.saveForceUpdateConfig(
        minBuildNumber: 12,
        enabled: true,
        message: 'Mandatory update required.',
        storeUrl: ForceUpdateService.defaultStoreUrl,
      );

      final offlineService = await Get.putAsync(
        () => ForceUpdateService(
          currentBuildNumberOverride: () async => 11,
          fetchConfigOverride: () async => null, // Offline / fetch failed
        ).init(),
      );

      final locked = await offlineService.checkForUpdate();

      expect(locked, isTrue);
      expect(offlineService.isUpdateRequired.value, isTrue);
      expect(offlineService.minBuildNumber.value, 12);
      expect(offlineService.updateMessage.value, 'Mandatory update required.');
    });

    test('unlocks automatically once installed build reaches minBuildNumber even offline', () async {
      await StorageService.to.saveForceUpdateConfig(
        minBuildNumber: 12,
        enabled: true,
        message: 'Mandatory update required.',
        storeUrl: ForceUpdateService.defaultStoreUrl,
      );

      final updatedOfflineService = await Get.putAsync(
        () => ForceUpdateService(
          currentBuildNumberOverride: () async => 12,
          fetchConfigOverride: () async => null,
        ).init(),
      );

      final locked = await updatedOfflineService.checkForUpdate();

      expect(locked, isFalse);
      expect(updatedOfflineService.isUpdateRequired.value, isFalse);
    });

    test('unlocks when online Remote Config disables force update or lowers min build', () async {
      await StorageService.to.saveForceUpdateConfig(
        minBuildNumber: 12,
        enabled: true,
        message: 'Mandatory update required.',
        storeUrl: ForceUpdateService.defaultStoreUrl,
      );

      final service = await Get.putAsync(
        () => ForceUpdateService(
          currentBuildNumberOverride: () async => 11,
          fetchConfigOverride: () async => const RemoteUpdateConfig(
            minBuildNumber: 11,
            forceUpdateEnabled: false,
            updateMessage: '',
            storeUrl: '',
            fetchedFromServer: true,
          ),
        ).init(),
      );

      final locked = await service.checkForUpdate();

      expect(locked, isFalse);
      expect(service.isUpdateRequired.value, isFalse);
      expect(StorageService.to.forceUpdateEnabled, isFalse);
      expect(StorageService.to.forceUpdateMinBuild, 11);
    });
  });

  group('ForceUpdateView UI', () {
    testWidgets('blocks back button, hides skip actions, and opens store on tap', (tester) async {
      String? launchedUrl;
      final service = await Get.putAsync(
        () => ForceUpdateService(
          currentBuildNumberOverride: () async => 11,
          fetchConfigOverride: () async => const RemoteUpdateConfig(
            minBuildNumber: 13,
            forceUpdateEnabled: true,
            updateMessage: 'Update now to unlock new levels!',
            storeUrl: 'https://play.google.com/store/apps/details?id=com.aruninnovationstudio.water_bottle_ais',
            fetchedFromServer: true,
          ),
          openStoreOverride: (url) async {
            launchedUrl = url;
            return true;
          },
        ).init(),
      );
      await service.checkForUpdate();

      await tester.pumpWidget(
        const GetMaterialApp(
          home: ForceUpdateView(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('UPDATE REQUIRED'), findsOneWidget);
      expect(find.text('Update now to unlock new levels!'), findsOneWidget);
      expect(find.text('UPDATE NOW'), findsOneWidget);
      expect(find.text('Later'), findsNothing);
      expect(find.text('Skip'), findsNothing);

      final popScope = tester.widget<PopScope>(find.byType(PopScope));
      expect(popScope.canPop, isFalse);

      await tester.tap(find.text('UPDATE NOW'));
      await tester.pumpAndSettle();

      expect(
        launchedUrl,
        'https://play.google.com/store/apps/details?id=com.aruninnovationstudio.water_bottle_ais',
      );
    });
  });
}
