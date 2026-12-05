import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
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

  test('Zoom hint flag is stored locally in SharedPreferences and preserved on sign-out', () async {
    final storage = StorageService.to;
    expect(storage.hasZoomHintBeenShown(), isFalse);

    await storage.setZoomHintShown();
    expect(storage.hasZoomHintBeenShown(), isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('asm_zoom_hint_shown'), isTrue);

    await storage.resetGameProgressForSignOut();
    expect(storage.hasZoomHintBeenShown(), isTrue);
  });

  testWidgets('Shows 2-finger zoom hint only on first launch and supports 2-finger zoom only', (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(
        home: GameView(levelId: 1),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Hint appears on first visit
    expect(find.text('Pinch with 2 Fingers'), findsOneWidget);
    expect(StorageService.to.hasZoomHintBeenShown(), isTrue);

    // Single-finger drag must NOT zoom in
    final viewerFinder = find.byType(InteractiveViewer);
    expect(viewerFinder, findsOneWidget);
    InteractiveViewer viewer() => tester.widget<InteractiveViewer>(viewerFinder);

    final center = tester.getCenter(viewerFinder);
    await tester.dragFrom(center, const Offset(80, 0));
    await tester.pump();
    expect(viewer().transformationController!.value.getMaxScaleOnAxis(), closeTo(1.0, 0.01));

    // Two-finger pinch out MUST zoom in and dismiss hint
    final g1 = await tester.startGesture(center - const Offset(20, 0));
    final g2 = await tester.startGesture(center + const Offset(20, 0));
    await tester.pump();

    expect(find.text('Pinch with 2 Fingers'), findsNothing);

    await g1.moveBy(const Offset(-50, 0));
    await g2.moveBy(const Offset(50, 0));
    await tester.pump();

    final zoomedScale = viewer().transformationController!.value.getMaxScaleOnAxis();
    expect(zoomedScale, greaterThan(1.3));

    // Two-finger pinch in zooms back out (and below 1.0x as well)
    await g1.moveBy(const Offset(55, 0));
    await g2.moveBy(const Offset(-55, 0));
    await tester.pump();

    expect(
      viewer().transformationController!.value.getMaxScaleOnAxis(),
      lessThan(zoomedScale),
    );

    await g1.up();
    await g2.up();
    await tester.pump();

    // Separate two-finger pinch-in from wide apart zooms out below 1.0x and persists
    final g3 = await tester.startGesture(center - const Offset(120, 0));
    final g4 = await tester.startGesture(center + const Offset(120, 0));
    await tester.pump();

    await g3.moveBy(const Offset(80, 0));
    await g4.moveBy(const Offset(-80, 0));
    await tester.pump();

    final zoomedOutScale =
        viewer().transformationController!.value.getMaxScaleOnAxis();
    expect(zoomedOutScale, lessThan(0.8));

    await g3.up();
    await g4.up();
    await tester.pump();

    expect(
      viewer().transformationController!.value.getMaxScaleOnAxis(),
      lessThan(0.8),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // Re-opening GameView does NOT show the hint again
    await tester.pumpWidget(
      const GetMaterialApp(
        home: GameView(levelId: 1),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pinch with 2 Fingers'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
