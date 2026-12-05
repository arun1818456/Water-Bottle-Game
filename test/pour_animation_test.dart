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
import 'package:water_bottle_ais/features/game/widgets/bottle_widget.dart';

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
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
    Get.reset();
  });

  testWidgets(
      'Pour animation plays full 900ms even when OS disableAnimations is true (MIUI/Redmi Battery Saver)',
      (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);

    await tester.pumpWidget(
      const GetMaterialApp(
        home: GameView(levelId: 1),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final controller = Get.find<GameController>();
    expect(controller.bottles.length, greaterThanOrEqualTo(2));

    // Find a valid move (source -> target)
    int? srcIdx;
    int? dstIdx;
    for (int i = 0; i < controller.bottles.length; i++) {
      for (int j = 0; j < controller.bottles.length; j++) {
        if (i != j && controller.bottles[i].canPourInto(controller.bottles[j])) {
          srcIdx = i;
          dstIdx = j;
          break;
        }
      }
      if (srcIdx != null) break;
    }
    expect(srcIdx, isNotNull);
    expect(dstIdx, isNotNull);

    final initialDstLen = controller.bottles[dstIdx!].layers.length;

    // Tap source then target bottle
    await tester.tap(find.byType(BottleWidget).at(srcIdx!));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byType(BottleWidget).at(dstIdx));
    await tester.pump();

    // Advance 350ms: animation MUST still be actively pouring (not finished in 45ms)
    await tester.pump(const Duration(milliseconds: 350));
    expect(controller.isPouring.value, isTrue);
    expect(controller.pourTiltAngle.value.abs(), greaterThan(0.5));
    expect(controller.streamProgress.value, greaterThan(0.1));
    expect(controller.bottles[dstIdx].layers.length, equals(initialDstLen));

    // Finish the remaining ~600ms
    await tester.pump(const Duration(milliseconds: 650));
    expect(controller.isPouring.value, isFalse);
    expect(controller.bottles[dstIdx].layers.length, greaterThan(initialDstLen));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
