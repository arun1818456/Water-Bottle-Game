import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/game/controllers/game_controller.dart';
import 'package:water_bottle_ais/features/game/game_view.dart';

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
      'asm_tutorial_completed': true,
      'asm_zoom_hint_shown': true,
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

  testWidgets('GameView banner widget survives actions, lifecycle resume, and reopen',
      (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(
        home: GameView(levelId: 1),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));

    final controller = Get.find<GameController>();
    final ads = AdsService.to;

    // Trigger various game actions while on GameView
    controller.onBottleTapped(0);
    controller.toggleColorblindMode();
    await controller.requestHint();
    controller.undoMove();
    controller.openPauseMenu();
    await tester.pump(const Duration(milliseconds: 100));
    if (Get.isDialogOpen ?? false) {
      Get.back();
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Simulate app returning to foreground (e.g. after ad click or reconnect)
    ads.didChangeAppLifecycleState(AppLifecycleState.resumed);
    ads.ensureGameBannerLoaded(forceRefresh: true);
    await tester.pump();

    // Close GameView and reopen it cleanly
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    await tester.pumpWidget(
      const GetMaterialApp(
        home: GameView(levelId: 2),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('LEVEL 2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
