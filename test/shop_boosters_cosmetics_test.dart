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
import 'package:water_bottle_ais/features/game/widgets/defeat_dialog.dart';
import 'package:water_bottle_ais/features/game/widgets/pour_stream_overlay.dart';
import 'package:water_bottle_ais/features/game/widgets/power_up_choice_dialog.dart';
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
    expect(BackgroundThemeType.values.length, equals(3));
    expect(BackgroundThemeType.classic.price, equals(0));
    expect(BackgroundThemeType.coralReef.price, greaterThan(0));
    expect(BackgroundThemeType.iceOcean.price, greaterThan(0));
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
      expect(find.text('Themes & BG'), findsOneWidget);
      expect(find.text('Boosters'), findsOneWidget);
      expect(find.text('Effects'), findsOneWidget);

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

      // Render high-tier bottle skins, completion effects, and pour stream effects
      for (final skin in BottleSkinType.values) {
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
                            skinType: skin.name,
                          ),
                          foregroundPainter: BottleCompletionPainter(
                            skinType: skin.name,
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
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors.map((e) => e.toString()).toList(), isEmpty);
  });
}
