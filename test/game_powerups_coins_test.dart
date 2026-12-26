import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/constants/app_constants.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/features/game/controllers/game_controller.dart';
import 'package:water_bottle_ais/features/game/game_view.dart';
import 'package:water_bottle_ais/features/game/models/bottle.dart';
import 'package:water_bottle_ais/features/game/widgets/defeat_dialog.dart';
import 'package:water_bottle_ais/features/game/widgets/pause_dialog.dart';
import 'package:water_bottle_ais/features/game/widgets/power_up_choice_dialog.dart';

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
      'asm_coins': 1000,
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

  testWidgets('Extra bottle can be added using 150 coins', (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(home: GameView(levelId: 1)),
    );
    await tester.pump(const Duration(milliseconds: 150));

    final controller = Get.find<GameController>();
    final initialBottles = controller.bottles.length;
    final initialCoins = StorageService.to.coins.value;

    final added = await controller.addExtraEmptyBottleWithCoins();
    expect(added, isTrue);
    expect(controller.bottles.length, equals(initialBottles + 1));
    expect(
      StorageService.to.coins.value,
      equals(initialCoins - AppConstants.extraBottleCoinCost),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('Hint uses 2 free hints then offers 50 coins or Watch Ad choice',
      (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(home: GameView(levelId: 1)),
    );
    await tester.pump(const Duration(milliseconds: 150));

    final controller = Get.find<GameController>();
    final initialCoins = StorageService.to.coins.value;

    // 2 free hints
    await controller.requestHint();
    await controller.requestHint();
    expect(controller.hintUsedCount.value, equals(2));
    expect(StorageService.to.coins.value, equals(initialCoins));

    // 3rd hint shows choice dialog
    await controller.requestHint();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('GET A HINT'), findsOneWidget);
    expect(find.text('USE ${AppConstants.hintCoinCost} COINS'), findsOneWidget);
    expect(find.text('WATCH AD (FREE)'), findsOneWidget);

    await tester.tap(find.text('USE ${AppConstants.hintCoinCost} COINS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(controller.hintUsedCount.value, equals(3));
    expect(
      StorageService.to.coins.value,
      equals(initialCoins - AppConstants.hintCoinCost),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('Reveal hidden ? layers costs 100 coins and stays revealed after undo',
      (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(home: GameView(levelId: 1)),
    );
    await tester.pump(const Duration(milliseconds: 150));

    final controller = Get.find<GameController>();
    controller.bottles.assignAll([
      Bottle(layers: [1, 2, 1, 2], hiddenIndices: {0, 1}),
      Bottle(layers: [2, 1, 2, 1], hiddenIndices: {0}),
      Bottle(),
    ]);
    controller.bottles.refresh();
    await tester.pump();

    expect(controller.hasHiddenLayers, isTrue);

    // Make a pour move first so undo history is non-empty
    controller.onBottleTapped(0);
    await tester.pump();
    controller.onBottleTapped(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(controller.isPouring.value, isFalse);

    final coinsBefore = StorageService.to.coins.value;
    final revealed = await controller.revealHiddenLayersWithCoins();
    expect(revealed, isTrue);
    expect(controller.hasHiddenLayers, isFalse);
    expect(
      StorageService.to.coins.value,
      equals(coinsBefore - AppConstants.revealHiddenLayersCoinCost),
    );

    // Undo must NOT re-hide previously revealed layers
    controller.undoMove();
    await tester.pump();
    expect(controller.hasHiddenLayers, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('Skip level spends 400 coins, unlocks next level, and advances',
      (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(home: GameView(levelId: 1)),
    );
    await tester.pump(const Duration(milliseconds: 150));

    final controller = Get.find<GameController>();
    final coinsBefore = StorageService.to.coins.value;

    final skipped = await controller.skipLevelWithCoins();
    await tester.pump(const Duration(milliseconds: 150));

    expect(skipped, isTrue);
    expect(controller.levelId.value, equals(2));
    expect(StorageService.to.unlockedLevel.value, greaterThanOrEqualTo(2));
    expect(
      StorageService.to.coins.value,
      equals(coinsBefore - AppConstants.skipLevelCoinCost),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('Power-ups return false and do not spend coins when balance is insufficient',
      (tester) async {
    StorageService.to.coins.value = 10;

    await tester.pumpWidget(
      const GetMaterialApp(home: GameView(levelId: 1)),
    );
    await tester.pump(const Duration(milliseconds: 150));

    final controller = Get.find<GameController>();
    controller.bottles.assignAll([
      Bottle(layers: [1, 2, 1, 2], hiddenIndices: {0}),
      Bottle(layers: [2, 1, 2, 1]),
      Bottle(),
    ]);
    controller.bottles.refresh();
    await tester.pump();

    final initialBottles = controller.bottles.length;
    expect(await controller.addExtraEmptyBottleWithCoins(), isFalse);
    expect(controller.bottles.length, equals(initialBottles));
    expect(await controller.revealHiddenLayersWithCoins(), isFalse);
    expect(controller.hasHiddenLayers, isTrue);
    expect(await controller.skipLevelWithCoins(), isFalse);
    expect(controller.levelId.value, equals(1));
    expect(StorageService.to.coins.value, equals(10));

    await tester.pump(const Duration(milliseconds: 100));
    Get.closeAllSnackbars();
    for (int i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('GameView with hidden layers (7 top-bar buttons) has zero overflow at 320x568',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details);

    try {
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.35),
            ),
            child: child!,
          ),
          home: const GameView(levelId: 1),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final controller = Get.find<GameController>();
      controller.bottles.assignAll([
        Bottle(layers: [1, 2, 1, 2], hiddenIndices: {0}),
        Bottle(layers: [2, 1, 2, 1]),
        Bottle(),
      ]);
      controller.bottles.refresh();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors.map((e) => e.toString()).toList(), isEmpty);
  });

  testWidgets('PowerUpChoiceDialog, DefeatDialog, and PauseDialog have zero overflow at 320x568',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details);

    try {
      final widgets = <Widget>[
        PowerUpChoiceDialog(
          title: 'EXTRA BOTTLE',
          description: 'Add 1 extra empty bottle to unlock more sorting space.',
          icon: Icons.add_circle_outline_rounded,
          accentColor: const Color(0xFF00E5FF),
          coinCost: AppConstants.extraBottleCoinCost,
          onUseCoins: () {},
          onWatchAd: () {},
        ),
        DefeatDialog(
          onUndo: () {},
          onRestart: () {},
          onAddBottle: () {},
          onAddBottleWithCoins: () {},
          onSkipLevel: () {},
          currentCoins: 500,
        ),
        PauseDialog(
          onResume: () {},
          onRestart: () {},
          onHome: () {},
          onSkipLevel: () {},
        ),
      ];

      for (final w in widgets) {
        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.35),
              ),
              child: child!,
            ),
            home: Scaffold(body: Center(child: w)),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      }
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors.map((e) => e.toString()).toList(), isEmpty);
  });

  testWidgets('undoMove is disabled after game is won (victory flow)', (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(
        home: GameView(levelId: 1),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));

    final controller = Get.find<GameController>();

    // Load a 1-move winning board: [1], [1, 1, 1]
    controller.bottles.assignAll([
      Bottle(layers: [1]),
      Bottle(layers: [1, 1, 1]),
    ]);
    await tester.pump();

    // Complete the level in one pour (900ms animation)
    controller.onBottleTapped(0);
    await tester.pump();
    controller.onBottleTapped(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    // Verify win state during the 900ms celebration window before VictoryDialog
    expect(controller.isPouring.value, isFalse);
    expect(controller.isGameWon.value, isTrue);
    expect(controller.bottles[1].isCompleted, isTrue);
    expect(controller.moveHistory.length, equals(1));

    // Both UI tap and direct controller.undoMove() must be blocked after victory
    await tester.tap(find.byIcon(Icons.undo_rounded));
    await tester.pump();
    controller.undoMove();
    await tester.pump();

    expect(controller.moveHistory.length, equals(1));
    expect(controller.undoUsedCount.value, equals(0));
    expect(controller.bottles[0].layers, isEmpty);
    expect(controller.bottles[1].layers, equals([1, 1, 1, 1]));

    // Allow victory timer/dialog to settle cleanly before teardown
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });
}
