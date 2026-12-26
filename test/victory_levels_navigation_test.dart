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
import 'package:water_bottle_ais/features/levels/level_controller.dart';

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
    Get.testMode = false;
    await Get.putAsync(() => StorageService().init());
    await Get.putAsync(() => AudioService().init());
    await Get.putAsync(() => AdsService().init());
  });

  tearDown(() {
    Get.reset();
  });

  Widget buildTestApp() {
    return GetMaterialApp(
      initialRoute: '/home',
      getPages: [
        GetPage(
          name: '/home',
          page: () => const Scaffold(body: Center(child: Text('HOME_SCREEN'))),
        ),
        GetPage(
          name: '/levels',
          page: () {
            if (!Get.isRegistered<LevelController>()) {
              Get.put(LevelController());
            }
            return const Scaffold(body: Center(child: Text('LEVELS_SCREEN')));
          },
        ),
        GetPage(
          name: '/game',
          page: () {
            final args = Get.arguments as Map<String, dynamic>?;
            final lvlId = args?['levelId'] as int?;
            final fromLevels = args?['fromLevels'] as bool? ?? false;
            return GameView(levelId: lvlId, fromLevels: fromLevels);
          },
        ),
      ],
    );
  }

  testWidgets('Victory Levels button goes to /levels when game started from Home',
      (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pump(const Duration(milliseconds: 200));

    Get.toNamed('/game', arguments: {'levelId': 1});
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    final controller = Get.find<GameController>();
    expect(controller.fromLevels, isFalse);

    controller.goToLevelsFromVictory();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('LEVELS_SCREEN'), findsOneWidget);
    expect(find.text('HOME_SCREEN'), findsNothing);

    // Back from /levels returns cleanly to /home
    Get.back();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('HOME_SCREEN'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('Victory Levels button returns to /levels when game started from Levels',
      (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pump(const Duration(milliseconds: 200));

    Get.toNamed('/levels');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('LEVELS_SCREEN'), findsOneWidget);

    Get.find<LevelController>().onLevelTapped(1);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    final controller = Get.find<GameController>();
    expect(controller.fromLevels, isTrue);

    controller.goToLevelsFromVictory();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('LEVELS_SCREEN'), findsOneWidget);

    // Back from /levels returns directly to /home (no duplicate /levels)
    Get.back();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('HOME_SCREEN'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('LevelController shows 600 handcrafted levels plus unlocked/completed levels beyond 600',
      () async {
    final controller = LevelController();
    expect(controller.filteredLevelIds.length, 600);
    expect(controller.filteredLevelIds.last, 600);

    await StorageService.to.completeLevel(600, 3);
    expect(StorageService.to.unlockedLevel.value, 601);
    expect(controller.filteredLevelIds.length, 601);
    expect(controller.filteredLevelIds.last, 601);
  });
}
