import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/constants/app_colors.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/game/controllers/game_controller.dart';
import 'package:water_bottle_ais/features/game/game_view.dart';
import 'package:water_bottle_ais/features/game/logic/level_manager.dart';
import 'package:water_bottle_ais/features/game/logic/procedural_level_generator.dart';
import 'package:water_bottle_ais/features/game/logic/water_sort_solver.dart';
import 'package:water_bottle_ais/features/game/models/bottle.dart';
import 'package:water_bottle_ais/features/game/widgets/bottle_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Tall Multicolor & Crystal Bottle Mechanics', () {
    test('Tall multicolor bottle accepts expected bands in order and completes at full capacity', () {
      final tall = Bottle(
        capacity: 12,
        isTallMulticolor: true,
        targetColors: const [14, 1, 3],
      );
      final src14 = Bottle(layers: [14, 14, 14, 14]);
      final src1 = Bottle(layers: [1, 1, 1, 1]);
      final src3 = Bottle(layers: [3, 3, 3, 3]);

      expect(tall.isCompleted, isFalse);
      expect(tall.nextExpectedTargetColor, equals(14));

      // Mismatched color cannot pour into band 0
      expect(src1.canPourInto(tall), isFalse);
      expect(src14.canPourInto(tall), isTrue);

      // Pour band 0 (color 14)
      expect(src14.pourInto(tall), equals(4));
      expect(tall.layers, equals([14, 14, 14, 14]));
      expect(tall.nextExpectedTargetColor, equals(1));
      expect(tall.isCompleted, isFalse);

      // Cannot pour out of tall bottle
      expect(tall.canPourInto(Bottle()), isFalse);

      // Pour band 1 (color 1)
      expect(src1.canPourInto(tall), isTrue);
      expect(src1.pourInto(tall), equals(4));
      expect(tall.nextExpectedTargetColor, equals(3));
      expect(tall.isCompleted, isFalse);

      // Pour band 2 (color 3)
      expect(src3.canPourInto(tall), isTrue);
      expect(src3.pourInto(tall), equals(4));
      expect(tall.isFull, isTrue);
      expect(tall.isCompleted, isTrue);
    });

    test('Crystal tall bottle pours transparent water smoothly across bands', () {
      final tall = Bottle(
        capacity: 12,
        isTallMulticolor: true,
        targetColors: const [
          AppColors.transparentWaterColorId,
          AppColors.transparentWaterColorId,
          AppColors.transparentWaterColorId,
        ],
      );
      final b1 = Bottle(layers: [AppColors.transparentWaterColorId, AppColors.transparentWaterColorId]);
      final b2 = Bottle(layers: [
        AppColors.transparentWaterColorId,
        AppColors.transparentWaterColorId,
        AppColors.transparentWaterColorId,
      ]);

      expect(tall.isUniformTallWater, isTrue);
      expect(b1.pourInto(tall), equals(2));
      // Crossing the 4-layer boundary (2 -> 5) works smoothly in one pour
      expect(b2.pourInto(tall), equals(3));
      expect(tall.layers.length, equals(5));
      expect(WaterSortSolver.isSolved([b1, b2, tall]), isFalse);
    });

    test('Full pure small bottle needed by tall bottle is NOT locked, keeps valid move & hint, and level stays unsolved until tall is full', () {
      final full14 = Bottle(layers: [14, 14, 14, 14]);
      final full1 = Bottle(layers: [1, 1, 1, 1]);
      final full3 = Bottle(layers: [3, 3, 3, 3]);
      final emptyNormal = Bottle();
      final tall = Bottle(
        capacity: 12,
        isTallMulticolor: true,
        targetColors: const [14, 1, 3],
      );

      final board = [full14, full1, full3, emptyNormal, tall];

      // Even though all small bottles are full & pure, tall bottle is not full -> NOT solved!
      expect(WaterSortSolver.isSolved(board), isFalse);

      // Pending colors include 14, 1, 3
      final pending = Bottle.tallPendingColorsForBoard(board);
      expect(pending, equals({14, 1, 3}));

      // Solver still sees valid move into the empty tall bottle and returns hint (full14 -> tall)
      expect(WaterSortSolver.hasAnyValidMove(board), isTrue);
      final hint = WaterSortSolver.findNextHint(board);
      expect(hint, isNotNull);
      expect(hint!.fromIndex, equals(0));
      expect(hint.toIndex, equals(4));

      // Execute all 3 pours into tall bottle -> now solved!
      full14.pourInto(tall);
      full1.pourInto(tall);
      full3.pourInto(tall);
      expect(tall.isFull, isTrue);
      expect(WaterSortSolver.isSolved(board), isTrue);
    });

    test('WaterSortSolver finds valid hint for all Crystal and Mega tall bottle levels (210-600)', () async {
      for (var levelId = 210; levelId <= 600; levelId += 15) {
        final levelData = await LevelManager.loadLevel(levelId);
        final expectCrystal = ProceduralLevelGenerator.isTransparentTallBottleLevel(levelId);

        expect(levelData.hasTallBottle, isTrue, reason: 'Level $levelId missing tallBottle');
        expect(
          levelData.difficulty,
          equals(expectCrystal ? 'Crystal Bottle' : 'Mega Bottle'),
          reason: 'Level $levelId wrong difficulty',
        );
        expect(levelData.tallBottleTargetColors?.length, equals(3));
        if (expectCrystal) {
          expect(
            levelData.tallBottleTargetColors,
            equals(List<int>.filled(3, AppColors.transparentWaterColorId)),
          );
        }

        final bottles = [
          for (var i = 0; i < levelData.bottles.length; i++)
            Bottle(
              layers: List<int>.from(levelData.bottles[i]),
              hiddenIndices: levelData.hiddenLayers != null
                  ? Set<int>.from(levelData.hiddenLayers![i])
                  : <int>{},
            ),
          Bottle(
            capacity: 12,
            isTallMulticolor: true,
            targetColors: levelData.tallBottleTargetColors!,
          ),
        ];

        expect(WaterSortSolver.isSolved(bottles), isFalse, reason: 'Level $levelId already solved');
        expect(WaterSortSolver.hasAnyValidMove(bottles), isTrue, reason: 'Level $levelId deadlocked');
        final hint = WaterSortSolver.findNextHint(bottles);
        expect(hint, isNotNull, reason: 'Level $levelId returned null hint');
        expect(
          bottles[hint!.fromIndex].canPourInto(bottles[hint.toIndex]),
          isTrue,
          reason: 'Level $levelId hint invalid',
        );
      }
    });

    test('Procedural tall levels alternate Crystal Bottle and Mega Bottle after 200', () {
      expect(ProceduralLevelGenerator.isTallBottleLevel(200), isFalse);
      expect(ProceduralLevelGenerator.isTallBottleLevel(210), isTrue);
      expect(ProceduralLevelGenerator.isTransparentTallBottleLevel(210), isTrue);
      expect(ProceduralLevelGenerator.isTransparentTallBottleLevel(225), isFalse);

      final lvl615 = ProceduralLevelGenerator.generateLevel(615);
      expect(lvl615.hasTallBottle, isTrue);
      expect(lvl615.difficulty, equals('Mega Bottle'));
      expect(lvl615.bottleCount, equals(9));
      expect(lvl615.tallBottleTargetColors?.length, equals(3));

      final lvl630 = ProceduralLevelGenerator.generateLevel(630);
      expect(lvl630.hasTallBottle, isTrue);
      expect(lvl630.difficulty, equals('Crystal Bottle'));
      expect(lvl630.bottleCount, equals(9));
      expect(
        lvl630.tallBottleTargetColors,
        equals(List<int>.filled(3, AppColors.transparentWaterColorId)),
      );
    });
  });

  group('Tall Bottle UI & Cap-Suppression Widget Tests', () {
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
        'asm_google_promo_shown': true,
      });
      Get.reset();
      Get.testMode = true;
      await Get.putAsync(() => StorageService().init());
      Get.put<AudioService>(AudioService());
      await Get.putAsync(() => AdsService().init());
    });

    tearDown(() {
      Get.reset();
    });

    testWidgets('GameView renders Crystal Bottle level 210 and allows selecting & pouring a full small bottle into tall bottle without cap', (tester) async {
      tester.view.physicalSize = const Size(824, 1830);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: GameView(levelId: 210),
        ),
      );

      await tester.runAsync(() async {
        await Future.delayed(const Duration(milliseconds: 250));
      });
      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('LEVEL 210'), findsOneWidget);
      expect(find.byType(BottleWidget), findsNWidgets(10));

      final controller = Get.find<GameController>();
      final tallIdx = controller.bottles.indexWhere((b) => b.isTallMulticolor);
      expect(tallIdx, equals(9));

      // Simulate filling bottle 0 completely with transparent water [17, 17, 17, 17]
      controller.bottles[0] = Bottle(
        layers: List<int>.filled(4, AppColors.transparentWaterColorId),
      );
      controller.bottles.refresh();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify cap is suppressed on bottle 0 because tall bottle still needs 17
      final bottle0Widget = tester.widgetList<BottleWidget>(find.byType(BottleWidget))
          .firstWhere((w) => w.index == 0);
      expect(bottle0Widget.suppressCompletionCap, isTrue);

      // Tapping full bottle 0 MUST select it and allow pouring into the tall bottle!
      controller.onBottleTapped(0);
      expect(controller.selectedBottleIndex.value, equals(0));
      controller.onBottleTapped(tallIdx);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));

      expect(controller.bottles[0].isEmpty, isTrue);
      expect(controller.bottles[tallIdx].layers.length, equals(4));
      expect(
        controller.bottles[tallIdx].layers,
        equals(List<int>.filled(4, AppColors.transparentWaterColorId)),
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('GameView Mega Bottle level 225 suppresses cap on tall-target colors but caps non-target colors', (tester) async {
      tester.view.physicalSize = const Size(824, 1830);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: GameView(levelId: 225),
        ),
      );

      await tester.runAsync(() async {
        await Future.delayed(const Duration(milliseconds: 250));
      });
      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pump(const Duration(milliseconds: 300));

      final controller = Get.find<GameController>();
      final tallIdx = controller.bottles.indexWhere((b) => b.isTallMulticolor);
      expect(tallIdx, equals(9));

      final targets = controller.bottles[tallIdx].targetColors;
      final firstTarget = targets.first;
      // Pick a regular color NOT in targets
      final nonTarget = List<int>.generate(16, (i) => i + 1)
          .firstWhere((c) => !targets.contains(c));

      // Bottle 0 gets 4 of firstTarget (needed by tall bottle -> NO cap, selectable!)
      // Bottle 1 gets 4 of nonTarget (NOT needed by tall bottle -> capped & locked!)
      controller.bottles[0] = Bottle(layers: List<int>.filled(4, firstTarget));
      controller.bottles[1] = Bottle(layers: List<int>.filled(4, nonTarget));
      controller.bottles.refresh();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final widgets = tester.widgetList<BottleWidget>(find.byType(BottleWidget)).toList();
      final b0 = widgets.firstWhere((w) => w.index == 0);
      final b1 = widgets.firstWhere((w) => w.index == 1);
      expect(b0.suppressCompletionCap, isTrue);
      expect(b1.suppressCompletionCap, isFalse);

      // Non-target full bottle 1 stays locked
      controller.onBottleTapped(1);
      expect(controller.selectedBottleIndex.value, isNull);

      // Target full bottle 0 can be selected and poured into tall bottle
      controller.onBottleTapped(0);
      expect(controller.selectedBottleIndex.value, equals(0));
      controller.onBottleTapped(tallIdx);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));

      expect(controller.bottles[0].isEmpty, isTrue);
      expect(controller.bottles[tallIdx].layers, equals(List<int>.filled(4, firstTarget)));

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
