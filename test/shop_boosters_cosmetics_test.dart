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
import 'package:water_bottle_ais/features/game/widgets/bottle_completion_effects.dart';
import 'package:water_bottle_ais/features/game/widgets/bottle_painter.dart';
import 'package:water_bottle_ais/features/game/widgets/candy_land_scene_backdrop.dart';
import 'package:water_bottle_ais/features/game/widgets/cozy_studio_scene_backdrop.dart';
import 'package:water_bottle_ais/features/game/widgets/defeat_dialog.dart';
import 'package:water_bottle_ais/features/game/widgets/pour_stream_overlay.dart';
import 'package:water_bottle_ais/features/game/widgets/power_up_choice_dialog.dart';
import 'package:water_bottle_ais/features/game/widgets/sakura_night_scene_backdrop.dart';
import 'package:water_bottle_ais/features/game/widgets/waterfall_valley_scene_backdrop.dart';
import 'package:water_bottle_ais/features/shop/shop_controller.dart';
import 'package:water_bottle_ais/features/shop/shop_view.dart';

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
      'asm_coins': 20000,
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

  test('High-tier skins, themes (1,200-5,000 coins), and effects exist and unlock/equip cleanly',
      () async {
    final storage = StorageService.to;

    expect(
      BottleSkinType.values.where((s) => s.price >= 1000 && s.price <= 5000).length,
      greaterThanOrEqualTo(4),
    );
    expect(BackgroundThemeType.values.length, equals(7));
    expect(BackgroundThemeType.classic.price, equals(0));
    expect(BackgroundThemeType.coralReef.price, greaterThan(0));
    expect(BackgroundThemeType.cozyStudio.price, greaterThan(0));
    expect(BackgroundThemeType.waterfallValley.price, greaterThan(0));
    expect(BackgroundThemeType.candyLand.price, greaterThan(0));
    expect(BackgroundThemeType.iceOcean.price, greaterThan(0));
    expect(BackgroundThemeType.sakuraNight.price, greaterThan(0));
    expect(EffectStyleType.values.length, greaterThanOrEqualTo(5));

    expect(await storage.buyAndUnlockBottleSkin(BottleSkinType.cyber), isTrue);
    expect(storage.equippedBottleSkin.value, equals('cyber'));
    expect(storage.unlockedBottleSkins, contains('cyber'));

    expect(await storage.buyAndUnlockBackground(BackgroundThemeType.coralReef), isTrue);
    expect(storage.equippedBackground.value, equals('coralReef'));
    expect(storage.unlockedBackgrounds, contains('coralReef'));

    expect(await storage.buyAndUnlockBackground(BackgroundThemeType.iceOcean), isTrue);
    expect(storage.equippedBackground.value, equals('iceOcean'));
    expect(storage.unlockedBackgrounds, contains('iceOcean'));

    expect(await storage.buyAndUnlockEffectStyle(EffectStyleType.confetti), isTrue);
    expect(storage.equippedEffectStyle.value, equals('confetti'));
    expect(storage.unlockedEffectStyles, contains('confetti'));

    expect(
      storage.coins.value,
      equals(
        20000 -
            5000 -
            BackgroundThemeType.coralReef.price -
            BackgroundThemeType.iceOcean.price -
            3500,
      ),
    );
  });

  test('Booster packs purchase and cloud merge preserve inventory and effects', () async {
    final storage = StorageService.to;

    expect(await storage.buyBoosterPack(BoosterPackType.hintsPack), isTrue);
    expect(storage.hintPackCount.value, equals(5));

    expect(await storage.buyBoosterPack(BoosterPackType.extraBottlesPack), isTrue);
    expect(storage.extraBottlePackCount.value, equals(3));

    expect(await storage.buyBoosterPack(BoosterPackType.revealsPack), isTrue);
    expect(storage.revealPackCount.value, equals(3));

    expect(await storage.buyBoosterPack(BoosterPackType.megaBundle), isTrue);
    expect(storage.hintPackCount.value, equals(10));
    expect(storage.extraBottlePackCount.value, equals(6));
    expect(storage.revealPackCount.value, equals(6));

    // Cloud merge retains max booster counts and union of unlocked effects
    await storage.mergeAndRestoreFromCloudMap({
      'hintPackCount': 14,
      'extraBottlePackCount': 2,
      'revealPackCount': 8,
      'unlockedEffectStyles': ['classic', 'plasma'],
      'equippedEffectStyle': 'plasma',
    });

    expect(storage.hintPackCount.value, equals(14));
    expect(storage.extraBottlePackCount.value, equals(6));
    expect(storage.revealPackCount.value, equals(8));
    expect(storage.unlockedEffectStyles, contains('plasma'));
  });

  testWidgets('Booster inventory packs work inside GameController and ChoiceDialog without spending coins',
      (tester) async {
    final storage = StorageService.to;
    await storage.buyBoosterPack(BoosterPackType.hintsPack);
    await storage.buyBoosterPack(BoosterPackType.extraBottlesPack);
    await storage.buyBoosterPack(BoosterPackType.revealsPack);

    await tester.pumpWidget(const GetMaterialApp(home: GameView(levelId: 1)));
    await tester.pump(const Duration(milliseconds: 150));

    final controller = Get.find<GameController>();
    controller.bottles.assignAll([
      Bottle(layers: [1, 2, 1, 2], hiddenIndices: {0}),
      Bottle(layers: [2, 1, 2, 1]),
      Bottle(),
    ]);
    controller.bottles.refresh();
    await tester.pump();

    final coinsAfterPacks = storage.coins.value;
    final bottlesBefore = controller.bottles.length;

    // 1. Extra Bottle from Pack via dialog
    controller.requestExtraEmptyBottle();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('USE PACK (3 LEFT)'), findsOneWidget);
    await tester.tap(find.text('USE PACK (3 LEFT)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(controller.bottles.length, equals(bottlesBefore + 1));
    expect(storage.extraBottlePackCount.value, equals(2));
    expect(storage.coins.value, equals(coinsAfterPacks));

    // 2. Hint from Pack after 2 free hints
    await controller.requestHint();
    await controller.requestHint();
    await controller.requestHint();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('USE PACK (5 LEFT)'), findsOneWidget);
    await tester.tap(find.text('USE PACK (5 LEFT)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(controller.hintUsedCount.value, equals(3));
    expect(storage.hintPackCount.value, equals(4));
    expect(storage.coins.value, equals(coinsAfterPacks));

    // 3. Reveal ? layers from Pack
    controller.requestRevealHiddenLayers();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('USE PACK (3 LEFT)'), findsOneWidget);
    await tester.tap(find.text('USE PACK (3 LEFT)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(controller.hasHiddenLayers, isFalse);
    expect(storage.revealPackCount.value, equals(2));
    expect(storage.coins.value, equals(coinsAfterPacks));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('ShopView all 4 tabs and high-tier skins/effects render cleanly with zero overflow at 320x568',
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
          home: const ShopView(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Bottle Skins'), findsOneWidget);
      expect(find.text('Bottle Shapes'), findsOneWidget);
      expect(find.text('Themes & BG'), findsOneWidget);
      expect(find.text('Boosters'), findsOneWidget);
      expect(find.text('Effects'), findsOneWidget);

      await tester.tap(find.text('Bottle Shapes'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Potion Bulb'), findsOneWidget);

      await tester.tap(find.text('Themes & BG'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Boosters'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('5 Hints Pack'), findsOneWidget);

      await tester.tap(find.text('Effects'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Classic Splash'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      // Verify PowerUpChoiceDialog & DefeatDialog with packs have zero overflow at 320x568
      for (final w in [
        PowerUpChoiceDialog(
          title: 'EXTRA BOTTLE',
          description: 'Add 1 extra empty bottle.',
          icon: Icons.add_circle_outline_rounded,
          accentColor: const Color(0xFF00E5FF),
          coinCost: AppConstants.extraBottleCoinCost,
          packCount: 3,
          onUsePack: () {},
          onUseCoins: () {},
          onWatchAd: () {},
        ),
        DefeatDialog(
          onUndo: () {},
          onRestart: () {},
          onAddBottle: () {},
          onAddBottleWithCoins: () {},
          onAddBottleFromPack: () {},
          onSkipLevel: () {},
          extraBottlePackCount: 3,
          currentCoins: 500,
        ),
      ]) {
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

      // Render high-tier bottle skins, bottle shapes, completion effects, and pour stream effects
      for (final skin in BottleSkinType.values) {
        for (final shape in BottleShapeType.values) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 58,
                    height: 150,
                    child: CustomPaint(
                      painter: BottlePainter(
                        bottle: Bottle(layers: [1, 1, 1, 1]),
                        skinType: skin.name,
                        shapeType: shape.name,
                      ),
                      foregroundPainter: BottleCompletionPainter(
                        skinType: skin.name,
                        shapeType: shape.name,
                        effectStyle: EffectStyleType.golden.name,
                        capProgress: 1.0,
                        burstProgress: 0.4,
                        ambientPhase: 1.0,
                        burstParticles: BottleSparklesHelper.generateBurstParticles(
                          1,
                          const Size(58, 150),
                          effectStyle: EffectStyleType.golden.name,
                        ),
                        liquidColorId: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
        }
      }

      for (final effect in EffectStyleType.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Center(
                    child: SizedBox(
                      width: 58,
                      height: 150,
                      child: CustomPaint(
                        painter: BottlePainter(
                          bottle: Bottle(layers: [1, 1, 1, 1]),
                          skinType: BottleSkinType.aurora.name,
                          shapeType: BottleShapeType.potion.name,
                        ),
                        foregroundPainter: BottleCompletionPainter(
                          skinType: BottleSkinType.aurora.name,
                          shapeType: BottleShapeType.potion.name,
                          effectStyle: effect.name,
                          capProgress: 1.0,
                          burstProgress: 0.4,
                          ambientPhase: 1.0,
                          burstParticles: BottleSparklesHelper.generateBurstParticles(
                            1,
                            const Size(58, 150),
                            effectStyle: effect.name,
                          ),
                          liquidColorId: 1,
                        ),
                      ),
                    ),
                  ),
                  PourStreamOverlay(
                    startPoint: const Offset(40, 60),
                    endPoint: const Offset(180, 220),
                    colorId: 1,
                    streamProgress: 0.6,
                    effectStyle: effect.name,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors.map((e) => e.toString()).toList(), isEmpty);
  });

  testWidgets('Shop items show prices, remain locked until bought, and spend coins on purchase',
      (tester) async {
    final storage = StorageService.to;
    await storage.spendCoins(storage.coins.value);
    expect(storage.coins.value, equals(0));

    await tester.pumpWidget(const GetMaterialApp(home: ShopView()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('UNLOCK MORE'), findsOneWidget);
    expect(find.text('EQUIP'), findsNothing);
    expect(find.text('Active'), findsOneWidget);

    final shopController = Get.find<ShopController>();

    // Cannot buy without coins
    await shopController.onBottleAction(BottleSkinType.cyber);
    await tester.pump(const Duration(seconds: 3));
    expect(storage.equippedBottleSkin.value, equals('glass'));
    expect(storage.unlockedBottleSkins, isNot(contains('cyber')));

    // Add 50,000 debug starting coins (even from 0/100) and verify one-time seed
    await storage.ensureDebugStartingCoins();
    expect(storage.coins.value, equals(50000));

    // Purchasing items spends coins properly
    await shopController.onBottleAction(BottleSkinType.cyber);
    await tester.pump(const Duration(seconds: 3));
    expect(storage.equippedBottleSkin.value, equals('cyber'));
    expect(storage.unlockedBottleSkins, contains('cyber'));
    expect(storage.coins.value, equals(50000 - BottleSkinType.cyber.price));

    // Bottle shape purchase & equip
    await tester.tap(find.text('Bottle Shapes'));
    await tester.pump(const Duration(milliseconds: 300));
    await shopController.onBottleShapeAction(BottleShapeType.potion);
    await tester.pump(const Duration(seconds: 3));
    expect(storage.equippedBottleShape.value, equals('potion'));
    expect(storage.unlockedBottleShapes, contains('potion'));

    // Switching back to a previously unlocked shape keeps it equipped without charging again
    final coinsAfterPotion = storage.coins.value;
    await shopController.onBottleShapeAction(BottleShapeType.classic);
    await tester.pump(const Duration(seconds: 3));
    expect(storage.equippedBottleShape.value, equals('classic'));
    expect(storage.coins.value, equals(coinsAfterPotion));

    await shopController.onBottleShapeAction(BottleShapeType.potion);
    await tester.pump(const Duration(seconds: 3));
    expect(storage.equippedBottleShape.value, equals('potion'));
    expect(storage.coins.value, equals(coinsAfterPotion));

    await shopController.onBackgroundAction(BackgroundThemeType.candyLand);
    await tester.pump(const Duration(seconds: 3));
    expect(storage.equippedBackground.value, equals('candyLand'));
    expect(storage.unlockedBackgrounds, contains('candyLand'));

    await shopController.onEffectStyleAction(EffectStyleType.confetti);
    await tester.pump(const Duration(seconds: 3));
    expect(storage.equippedEffectStyle.value, equals('confetti'));
    expect(storage.unlockedEffectStyles, contains('confetti'));

    await tester.tap(find.text('Boosters'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ADD'), findsNothing);

    final coinsBeforeBundle = storage.coins.value;
    await shopController.onBoosterPackAction(BoosterPackType.megaBundle);
    await tester.pump(const Duration(seconds: 3));
    expect(storage.hintPackCount.value, equals(5));
    expect(storage.extraBottlePackCount.value, equals(3));
    expect(storage.revealPackCount.value, equals(3));
    expect(
      storage.coins.value,
      equals(coinsBeforeBundle - BoosterPackType.megaBundle.price),
    );

    // Calling ensureDebugStartingCoins again does not reset spent balance
    await storage.ensureDebugStartingCoins();
    expect(
      storage.coins.value,
      equals(coinsBeforeBundle - BoosterPackType.megaBundle.price),
    );

    Get.closeAllSnackbars();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('All new coded background themes render in GameView and ShopView without errors',
      (tester) async {
    final storage = StorageService.to;
    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;

    try {
      for (final (bg, expectedType) in [
        (BackgroundThemeType.cozyStudio, CozyStudioSceneBackdrop),
        (BackgroundThemeType.waterfallValley, WaterfallValleySceneBackdrop),
        (BackgroundThemeType.candyLand, CandyLandSceneBackdrop),
        (BackgroundThemeType.sakuraNight, SakuraNightSceneBackdrop),
      ]) {
        expect(await storage.buyAndUnlockBackground(bg), isTrue);
        await tester.pumpWidget(const GetMaterialApp(home: GameView(levelId: 1)));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(expectedType), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors.map((e) => e.toString()).toList(), isEmpty);
  });

  testWidgets('Removed shop items from older builds safely fall back to defaults',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'asm_tutorial_completed': true,
      'asm_zoom_hint_shown': true,
      'asm_unlocked_bottle_skins': ['glass', 'legacy_removed_skin', 'gold'],
      'asm_equipped_bottle': 'legacy_removed_skin',
      'asm_unlocked_bottle_shapes': ['classic', 'legacy_removed_shape'],
      'asm_equipped_bottle_shape': 'legacy_removed_shape',
      'asm_unlocked_backgrounds': ['classic', 'sunset', 'forest', 'coralReef'],
      'asm_equipped_background': 'sunset',
      'asm_unlocked_effects': ['classic', 'legacy_removed_effect'],
      'asm_equipped_effect': 'legacy_removed_effect',
      'asm_unlocked_lb_frames': ['classic', 'legacy_removed_frame'],
      'asm_equipped_lb_frame': 'legacy_removed_frame',
      'asm_unlocked_lb_badges': ['none', 'legacy_removed_badge'],
      'asm_equipped_lb_badge': 'legacy_removed_badge',
    });

    Get.delete<StorageService>(force: true);
    await Get.putAsync(() => StorageService().init());

    final storage = StorageService.to;

    expect(storage.unlockedBottleSkins, containsAll(['glass', 'gold']));
    expect(storage.unlockedBottleSkins, isNot(contains('legacy_removed_skin')));
    expect(storage.equippedBottleSkin.value, equals('glass'));

    expect(storage.unlockedBottleShapes, equals(['classic']));
    expect(storage.equippedBottleShape.value, equals('classic'));

    expect(storage.unlockedBackgrounds, containsAll(['classic', 'coralReef']));
    expect(storage.unlockedBackgrounds, isNot(contains('sunset')));
    expect(storage.unlockedBackgrounds, isNot(contains('forest')));
    expect(storage.equippedBackground.value, equals('classic'));

    expect(storage.unlockedEffectStyles, equals(['classic']));
    expect(storage.equippedEffectStyle.value, equals('classic'));

    expect(storage.unlockedLeaderboardFrames, equals(['classic']));
    expect(storage.equippedLeaderboardFrame.value, equals('classic'));

    expect(storage.unlockedLeaderboardBadges, equals(['none']));
    expect(storage.equippedLeaderboardBadge.value, equals('none'));

    // Cloud restore with stale removed items also ignores dead IDs
    await storage.mergeAndRestoreFromCloudMap({
      'unlockedBottleSkins': ['legacy_removed_skin', 'neon'],
      'equippedBottleSkin': 'legacy_removed_skin',
      'unlockedBottleShapes': ['legacy_removed_shape'],
      'equippedBottleShape': 'legacy_removed_shape',
      'unlockedBackgrounds': ['sunset'],
      'equippedBackground': 'sunset',
      'unlockedEffectStyles': ['legacy_removed_effect'],
      'equippedEffectStyle': 'legacy_removed_effect',
      'unlockedLeaderboardFrames': ['legacy_removed_frame'],
      'equippedLeaderboardFrame': 'legacy_removed_frame',
      'unlockedLeaderboardBadges': ['legacy_removed_badge'],
      'equippedLeaderboardBadge': 'legacy_removed_badge',
    });

    expect(storage.unlockedBottleSkins, isNot(contains('legacy_removed_skin')));
    expect(storage.unlockedBottleSkins, contains('neon'));
    expect(storage.equippedBottleSkin.value, equals('glass'));
    expect(storage.equippedBottleShape.value, equals('classic'));
    expect(storage.equippedBackground.value, equals('classic'));
    expect(storage.equippedEffectStyle.value, equals('classic'));
    expect(storage.equippedLeaderboardFrame.value, equals('classic'));
    expect(storage.equippedLeaderboardBadge.value, equals('none'));

    await tester.pumpWidget(const GetMaterialApp(home: ShopView()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Active'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
