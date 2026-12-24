import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_bottle_ais/core/constants/app_constants.dart';
import 'package:water_bottle_ais/core/services/ads_service.dart';
import 'package:water_bottle_ais/core/services/audio_service.dart';
import 'package:water_bottle_ais/core/services/storage_service.dart';
import 'package:water_bottle_ais/core/theme/app_theme.dart';
import 'package:water_bottle_ais/features/daily_reward/daily_reward_view.dart';
import 'package:water_bottle_ais/features/game/controllers/game_controller.dart';
import 'package:water_bottle_ais/features/game/game_view.dart';
import 'package:water_bottle_ais/features/game/models/bottle.dart';
import 'package:water_bottle_ais/features/game/widgets/victory_dialog.dart';
import 'package:water_bottle_ais/features/home/home_view.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_controller.dart';
import 'package:water_bottle_ais/features/leaderboard/leaderboard_view.dart';
import 'package:water_bottle_ais/features/shop/shop_view.dart';

const bool _kGenerateScreenshots = bool.fromEnvironment('GENERATE_SCREENSHOTS');
const String _kOutputDir = 'play_store_screenshots';
const double _kPosterWidth = 1080;
const double _kPosterHeight = 1920;

const List<String> _kExpectedFiles = [
  '01_home_screen.png',
  '02_gameplay_puzzle.png',
  '03_victory_rewards.png',
  '04_shop_cosmetics.png',
  '05_global_leaderboard.png',
  '06_daily_rewards_streak.png',
];

const List<int> _kPngSignature = [137, 80, 78, 71, 13, 10, 26, 10];

String _yesterdayIsoDate() {
  final y = DateTime.now().subtract(const Duration(days: 1));
  final mm = y.month.toString().padLeft(2, '0');
  final dd = y.day.toString().padLeft(2, '0');
  return '${y.year}-$mm-$dd';
}

Future<void> _loadRealFonts() async {
  // Resolve Flutter SDK material fonts directory cleanly.
  final candidates = <String>[
    r'C:\arunFlutter\flutter\bin\cache\artifacts\material_fonts',
    if (Platform.environment['FLUTTER_ROOT'] != null)
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts',
  ];

  String? fontDir;
  for (final dir in candidates) {
    if (Directory(dir).existsSync()) {
      fontDir = dir;
      break;
    }
  }

  if (fontDir != null) {
    final robotoLoader = FontLoader('Roboto');
    for (final name in [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
      'roboto-black.ttf',
    ]) {
      final file = File('$fontDir${Platform.pathSeparator}$name');
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        robotoLoader.addFont(
          Future.value(ByteData.sublistView(bytes)),
        );
      }
    }
    await robotoLoader.load();

    final iconsFile =
        File('$fontDir${Platform.pathSeparator}materialicons-regular.otf');
    if (iconsFile.existsSync()) {
      final iconLoader = FontLoader('MaterialIcons');
      final bytes = iconsFile.readAsBytesSync();
      iconLoader.addFont(Future.value(ByteData.sublistView(bytes)));
      await iconLoader.load();
    }
  }

  final emojiFile = File(r'C:\Windows\Fonts\seguiemj.ttf');
  if (emojiFile.existsSync()) {
    final emojiLoader = FontLoader('Segoe UI Emoji');
    final bytes = emojiFile.readAsBytesSync();
    emojiLoader.addFont(Future.value(ByteData.sublistView(bytes)));
    await emojiLoader.load();
  }
}

void _setupMockPlatformChannels() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers.global'),
    (MethodCall _) async => 1,
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers'),
    (MethodCall call) async {
      final args = call.arguments;
      if (args is Map && args['playerId'] is String) {
        final id = args['playerId'] as String;
        messenger.setMockMethodCallHandler(
          MethodChannel('xyz.luan/audioplayers/events/$id'),
          (MethodCall _) async => null,
        );
      }
      return 1;
    },
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers.global/events'),
    (MethodCall _) async => null,
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/package_info'),
    (MethodCall _) async => <String, dynamic>{
      'appName': AppConstants.appName,
      'packageName': 'com.aruninnovationstudio.water_bottle_ais',
      'version': AppConstants.appVersion,
      'buildNumber': '13',
    },
  );
}

Future<void> _initShowcaseServices(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  Get.reset();
  Get.testMode = true;
  await Get.putAsync(() => StorageService().init());
  await Get.putAsync(() => AudioService().init());
  await Get.putAsync(() => AdsService().init());
}

Future<void> _capturePosterToFile({
  required WidgetTester tester,
  required GlobalKey boundaryKey,
  required String fileName,
}) async {
  final renderObject = boundaryKey.currentContext?.findRenderObject();
  expect(
    renderObject,
    isA<RenderRepaintBoundary>(),
    reason: 'Expected RepaintBoundary for $fileName',
  );
  final boundary = renderObject! as RenderRepaintBoundary;

  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.0);
    expect(image.width, equals(1080));
    expect(image.height, equals(1920));
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    expect(byteData, isNotNull);
    final bytes = byteData!.buffer.asUint8List();
    final dir = Directory(_kOutputDir);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    final outFile = File('$_kOutputDir${Platform.pathSeparator}$fileName');
    outFile.writeAsBytesSync(bytes, flush: true);
    image.dispose();
  });
}

Future<void> _pumpAndCapture({
  required WidgetTester tester,
  required _PosterConfig config,
  required Widget screen,
  Future<void> Function()? afterInitialPump,
}) async {
  tester.view.physicalSize = const Size(_kPosterWidth, _kPosterHeight);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final errors = <FlutterErrorDetails>[];
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    final msg = details.exceptionAsString();
    if (msg.contains('xyz.luan/audioplayers/events/') ||
        msg.contains('xyz.luan/audioplayers.global/events')) {
      return;
    }
    errors.add(details);
  };

  final boundaryKey = GlobalKey();
  try {
    final baseTheme = AppTheme.darkTheme;
    final themed = baseTheme.copyWith(
      textTheme: baseTheme.textTheme.apply(
        fontFamily: 'Roboto',
        fontFamilyFallback: const ['Segoe UI Emoji'],
      ),
    );

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: GetMaterialApp(
          debugShowCheckedModeBanner: false,
          theme: themed,
          home: Scaffold(
            backgroundColor: Colors.transparent,
            body: _PlayStorePoster(
              config: config,
              screen: screen,
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    if (afterInitialPump != null) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await afterInitialPump();
      await tester.pump(const Duration(milliseconds: 250));
    }

    // Advance enough ticks so flutter_animate entrance transitions settle at full opacity.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }

    // ignore: avoid_print
    print('[poster] capturing ${config.fileName}...');
    await _capturePosterToFile(
      tester: tester,
      boundaryKey: boundaryKey,
      fileName: config.fileName,
    );
    // ignore: avoid_print
    print('[poster] saved ${config.fileName}');
  } finally {
    FlutterError.onError = previousOnError;
  }

  expect(
    errors.map((e) => e.exceptionAsString()).toList(),
    isEmpty,
    reason: 'Unexpected render/layout errors in ${config.fileName}',
  );

  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 50));
}

Map<String, Object> _baseShowcasePrefs() {
  final stars = <String, int>{};
  for (var i = 1; i <= 42; i++) {
    stars['$i'] = i % 7 == 0 ? 2 : 3;
  }
  return {
    'asm_google_promo_shown': true,
    'asm_google_promo_last_shown_ms': DateTime.now().millisecondsSinceEpoch,
    'asm_tutorial_completed': true,
    'asm_zoom_hint_shown': true,
    'asm_coins': 12500,
    'asm_unlocked_level': 42,
    'asm_current_level': 42,
    'asm_completed_count': 41,
    'asm_level_stars': stars.entries.map((e) => '${e.key}:${e.value}').join(','),
    'asm_daily_streak': 13,
    'asm_daily_last_claim': _yesterdayIsoDate(),
    'asm_streak_freeze_count': 2,
    'asm_sound_enabled': false,
    'asm_music_enabled': false,
    'asm_vibration_enabled': false,
    'asm_equipped_bottle': BottleSkinType.gold.name,
    'asm_equipped_bottle_shape': BottleShapeType.potion.name,
    'asm_equipped_background': BackgroundThemeType.coralReef.name,
    'asm_equipped_effect': EffectStyleType.golden.name,
    'asm_equipped_lb_frame': LeaderboardFrameType.diamond.name,
    'asm_equipped_lb_badge': LeaderboardBadgeType.grandChamp.name,
    'asm_unlocked_bottle_skins': <String>[
      BottleSkinType.glass.name,
      BottleSkinType.neon.name,
      BottleSkinType.crystal.name,
      BottleSkinType.gold.name,
      BottleSkinType.diamond.name,
    ],
    'asm_unlocked_bottle_shapes': <String>[
      BottleShapeType.classic.name,
      BottleShapeType.potion.name,
      BottleShapeType.diamond.name,
    ],
    'asm_unlocked_backgrounds': <String>[
      BackgroundThemeType.classic.name,
      BackgroundThemeType.coralReef.name,
      BackgroundThemeType.sakuraNight.name,
    ],
    'asm_unlocked_effects': <String>[
      EffectStyleType.classic.name,
      EffectStyleType.prism.name,
      EffectStyleType.golden.name,
    ],
    'asm_unlocked_lb_frames': <String>[
      LeaderboardFrameType.classic.name,
      LeaderboardFrameType.cyan.name,
      LeaderboardFrameType.gold.name,
      LeaderboardFrameType.diamond.name,
    ],
    'asm_unlocked_lb_badges': <String>[
      LeaderboardBadgeType.none.name,
      LeaderboardBadgeType.starAce.name,
      LeaderboardBadgeType.aquaMaster.name,
      LeaderboardBadgeType.grandChamp.name,
    ],
    'asm_booster_hint_count': 6,
    'asm_booster_bottle_count': 4,
    'asm_booster_reveal_count': 3,
    'asm_app_background_theme': AppBackgroundThemeType.deepOcean.name,
  };
}

class _PosterConfig {
  final String fileName;
  final String badge;
  final String line1;
  final String line2;
  final String subtitle;
  final List<Color> bgGradient;
  final Color glowColor;
  final Color accentStart;
  final Color accentEnd;
  final int seed;

  const _PosterConfig({
    required this.fileName,
    required this.badge,
    required this.line1,
    required this.line2,
    required this.subtitle,
    required this.bgGradient,
    required this.glowColor,
    required this.accentStart,
    required this.accentEnd,
    required this.seed,
  });
}

class _PlayStorePoster extends StatelessWidget {
  final _PosterConfig config;
  final Widget screen;

  const _PlayStorePoster({
    required this.config,
    required this.screen,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _kPosterWidth,
      height: _kPosterHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Deep multi-stop themed backdrop
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: config.bgGradient,
              ),
            ),
          ),

          // Ambient radial glow behind header and phone frame
          CustomPaint(
            painter: _PosterBackdropPainter(
              glowColor: config.glowColor,
              accentStart: config.accentStart,
              accentEnd: config.accentEnd,
              seed: config.seed,
            ),
          ),

          // Promo Header (Top zone)
          Positioned(
            top: 56,
            left: 52,
            right: 52,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Glowing category pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: config.accentStart.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: config.accentStart.withValues(alpha: 0.65),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: config.accentStart.withValues(alpha: 0.28),
                        blurRadius: 20,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Text(
                    config.badge,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3.2,
                      color: config.accentStart,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Two-line high-impact headline
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    config.line1,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 78,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                      letterSpacing: 1.2,
                      color: Colors.white,
                      decoration: TextDecoration.none,
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [config.accentStart, config.accentEnd],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ).createShader(bounds),
                    child: Text(
                      config.line2,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 82,
                        fontWeight: FontWeight.w900,
                        height: 1.02,
                        letterSpacing: 1.2,
                        color: Colors.white,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Concise feature subtitle
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    config.subtitle,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 27,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.4,
                      color: Colors.white.withValues(alpha: 0.88),
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Flagship Android Phone Frame with Live Screen Inside
          Positioned(
            top: 378,
            left: 0,
            right: 0,
            child: Center(
              child: _PhoneDeviceFrame(
                glowColor: config.glowColor,
                accentColor: config.accentStart,
                child: screen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneDeviceFrame extends StatelessWidget {
  final Color glowColor;
  final Color accentColor;
  final Widget child;

  const _PhoneDeviceFrame({
    required this.glowColor,
    required this.accentColor,
    required this.child,
  });

  static const double _frameWidth = 736;
  static const double _frameHeight = 1492;
  static const double _bezel = 16;
  static const double _innerWidth = _frameWidth - _bezel * 2; // 704
  static const double _innerHeight = _frameHeight - _bezel * 2; // 1460
  static const double _logicalWidth = 380;
  static const double _logicalHeight = 788;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _frameWidth + 12,
      height: _frameHeight,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Side volume buttons (left)
          Positioned(
            left: 1,
            top: 230,
            child: _sideButton(height: 92),
          ),
          Positioned(
            left: 1,
            top: 342,
            child: _sideButton(height: 92),
          ),
          // Side power button (right)
          Positioned(
            right: 1,
            top: 290,
            child: _sideButton(height: 112),
          ),

          // Outer metallic chassis
          Container(
            width: _frameWidth,
            height: _frameHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(68),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF3E4B63),
                  Color(0xFF141B29),
                  Color(0xFF0B101B),
                  Color(0xFF28344B),
                ],
              ),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.42),
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.65),
                  blurRadius: 56,
                  offset: const Offset(0, 28),
                ),
                BoxShadow(
                  color: glowColor.withValues(alpha: 0.36),
                  blurRadius: 90,
                  spreadRadius: 6,
                ),
              ],
            ),
            padding: const EdgeInsets.all(_bezel),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(52),
              child: Container(
                width: _innerWidth,
                height: _innerHeight,
                color: const Color(0xFF091322),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Live Flutter screen rendered at crisp phone proportions
                    FittedBox(
                      fit: BoxFit.fill,
                      child: SizedBox(
                        width: _logicalWidth,
                        height: _logicalHeight,
                        child: MediaQuery(
                          data: const MediaQueryData(
                            size: Size(_logicalWidth, _logicalHeight),
                            devicePixelRatio: 1.0,
                            padding: EdgeInsets.only(top: 26, bottom: 12),
                            viewPadding: EdgeInsets.only(top: 26, bottom: 12),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              child,
                              // Realistic minimal status bar overlay
                              const Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: _StatusBarOverlay(),
                              ),
                              // Home gesture indicator pill
                              Positioned(
                                bottom: 4,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: Container(
                                    width: 112,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.42),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Subtle diagonal glass reflection highlight
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.center,
                            colors: [
                              Colors.white.withValues(alpha: 0.06),
                              Colors.white.withValues(alpha: 0.015),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.35, 0.65],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideButton({required double height}) {
    return Container(
      width: 6,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF33415A),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 0.8,
        ),
      ),
    );
  }
}

class _StatusBarOverlay extends StatelessWidget {
  const _StatusBarOverlay();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '9:41',
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                decoration: TextDecoration.none,
              ),
            ),
            // Camera punch-hole cutout
            Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: const Color(0xFF05080F),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
            ),
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.signal_cellular_alt_rounded,
                    size: 13, color: Colors.white),
                SizedBox(width: 4),
                Icon(Icons.wifi_rounded, size: 13, color: Colors.white),
                SizedBox(width: 4),
                Icon(Icons.battery_full_rounded, size: 14, color: Colors.white),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PosterBackdropPainter extends CustomPainter {
  final Color glowColor;
  final Color accentStart;
  final Color accentEnd;
  final int seed;

  const _PosterBackdropPainter({
    required this.glowColor,
    required this.accentStart,
    required this.accentEnd,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Upper soft glow behind title
    final topGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.78),
        radius: 0.72,
        colors: [
          accentStart.withValues(alpha: 0.24),
          accentEnd.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, topGlow);

    // Central glow behind phone frame
    final centerGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 0.22),
        radius: 0.68,
        colors: [
          glowColor.withValues(alpha: 0.34),
          accentEnd.withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, centerGlow);

    // Concentric subtle water-ripple rings
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.white.withValues(alpha: 0.055);
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.58),
      440,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.58),
      560,
      ringPaint,
    );

    // Floating translucent bubbles & sparkles around borders
    final rng = math.Random(seed);
    for (var i = 0; i < 26; i++) {
      final isLeft = i.isEven;
      final x = isLeft
          ? rng.nextDouble() * 170 + 16
          : size.width - (rng.nextDouble() * 170 + 16);
      final y = rng.nextDouble() * size.height;
      final r = 8 + rng.nextDouble() * 28;
      final bubbleColor = i % 3 == 0 ? accentStart : (i % 3 == 1 ? accentEnd : Colors.white);

      final fill = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          colors: [
            Colors.white.withValues(alpha: 0.22),
            bubbleColor.withValues(alpha: 0.08),
            bubbleColor.withValues(alpha: 0.01),
          ],
        ).createShader(Rect.fromCircle(center: Offset(x, y), radius: r));
      canvas.drawCircle(Offset(x, y), r, fill);

      final rim = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.16);
      canvas.drawCircle(Offset(x, y), r, rim);
    }

    // Crisp 4-point sparkle stars in top & outer margins
    final sparkleSpots = <Offset>[
      const Offset(96, 130),
      const Offset(980, 148),
      const Offset(138, 310),
      const Offset(940, 326),
      const Offset(72, 620),
      const Offset(1008, 760),
      const Offset(88, 1280),
      const Offset(995, 1460),
      const Offset(115, 1730),
      const Offset(968, 1750),
    ];
    for (var i = 0; i < sparkleSpots.length; i++) {
      _drawSparkle(
        canvas,
        sparkleSpots[i],
        10 + (i % 3) * 6.0,
        i.isEven ? accentStart : Colors.white,
      );
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
      ..close();

    final paint = Paint()..color = color.withValues(alpha: 0.72);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PosterBackdropPainter oldDelegate) => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    _setupMockPlatformChannels();
    await _loadRealFonts();
  });

  tearDown(() {
    Get.reset();
  });

  if (_kGenerateScreenshots) {
    group('Generate Play Store Promo Screenshots (1080x1920)', () {
      testWidgets('01_home_screen.png', (tester) async {
        await _initShowcaseServices(_baseShowcasePrefs());
        await _pumpAndCapture(
          tester: tester,
          config: const _PosterConfig(
            fileName: '01_home_screen.png',
            badge: 'AIS WATER BOTTLE',
            line1: 'POUR, SORT',
            line2: '& RELAX',
            subtitle: 'Dynamic day-to-night skies & smooth liquid physics',
            bgGradient: [
              Color(0xFF041428),
              Color(0xFF0A2E5C),
              Color(0xFF051833),
            ],
            glowColor: Color(0xFF00C2FF),
            accentStart: Color(0xFF00E5FF),
            accentEnd: Color(0xFF5CE1FF),
            seed: 101,
          ),
          screen: const HomeView(),
        );
      });

      testWidgets('02_gameplay_puzzle.png', (tester) async {
        final prefs = _baseShowcasePrefs()
          ..['asm_equipped_background'] = BackgroundThemeType.coralReef.name
          ..['asm_equipped_bottle'] = BottleSkinType.gold.name
          ..['asm_equipped_bottle_shape'] = BottleShapeType.potion.name
          ..['asm_unlocked_level'] = 28
          ..['asm_current_level'] = 28;
        await _initShowcaseServices(prefs);

        await _pumpAndCapture(
          tester: tester,
          config: const _PosterConfig(
            fileName: '02_gameplay_puzzle.png',
            badge: '600+ HANDCRAFTED LEVELS',
            line1: 'STRATEGIC',
            line2: 'LIQUID PUZZLE',
            subtitle: 'Animated themes, custom shapes & tall bottles',
            bgGradient: [
              Color(0xFF031B26),
              Color(0xFF074259),
              Color(0xFF041A2C),
            ],
            glowColor: Color(0xFF00E5FF),
            accentStart: Color(0xFF4CF8FF),
            accentEnd: Color(0xFF00E676),
            seed: 202,
          ),
          screen: const GameView(levelId: 28),
          afterInitialPump: () async {
            if (Get.isRegistered<GameController>()) {
              final gc = Get.find<GameController>();
              // Show crisp vibrant layers with one completed bottle and one lifted bottle.
              gc.bottles.assignAll([
                Bottle(layers: [1, 1, 1, 1]),
                Bottle(layers: [6, 3, 2, 12]),
                Bottle(layers: [3, 6, 12, 2]),
                Bottle(layers: [2, 12, 4, 6]),
                Bottle(layers: [4, 2, 3, 4]),
                Bottle(layers: [12, 4, 6, 3]),
                Bottle(layers: [4, 2]),
                Bottle(layers: []),
              ]);
              gc.showDifficultySplash.value = false;
              gc.selectedBottleIndex.value = 1;
            }
          },
        );
      });

      testWidgets('03_victory_rewards.png', (tester) async {
        final prefs = _baseShowcasePrefs()
          ..['asm_equipped_background'] = BackgroundThemeType.sakuraNight.name
          ..['asm_equipped_bottle'] = BottleSkinType.diamond.name
          ..['asm_equipped_bottle_shape'] = BottleShapeType.diamond.name
          ..['asm_unlocked_level'] = 42
          ..['asm_current_level'] = 42;
        await _initShowcaseServices(prefs);

        await _pumpAndCapture(
          tester: tester,
          config: const _PosterConfig(
            fileName: '03_victory_rewards.png',
            badge: '3-STAR MASTERY',
            line1: 'WIN BIG',
            line2: 'REWARDS',
            subtitle: 'Bonus coins, 2x reward boosts & level mastery',
            bgGradient: [
              Color(0xFF140C2E),
              Color(0xFF2B175E),
              Color(0xFF0E1330),
            ],
            glowColor: Color(0xFFFFD600),
            accentStart: Color(0xFFFFE57F),
            accentEnd: Color(0xFFFF9100),
            seed: 303,
          ),
          screen: Stack(
            fit: StackFit.expand,
            children: [
              const GameView(levelId: 42),
              ColoredBox(
                color: const Color(0xFF050814).withValues(alpha: 0.54),
              ),
              Center(
                child: VictoryDialog(
                  levelId: 42,
                  stars: 3,
                  baseCoins: 40,
                  onNextLevel: () {},
                  onRestart: () {},
                  onHome: () {},
                ),
              ),
            ],
          ),
          afterInitialPump: () async {
            if (Get.isRegistered<GameController>()) {
              final gc = Get.find<GameController>();
              gc.bottles.assignAll([
                Bottle(layers: [1, 1, 1, 1]),
                Bottle(layers: [3, 3, 3, 3]),
                Bottle(layers: [4, 4, 4, 4]),
                Bottle(layers: [6, 6, 6, 6]),
                Bottle(layers: [12, 12, 12, 12]),
                Bottle(layers: []),
              ]);
              gc.showDifficultySplash.value = false;
              gc.selectedBottleIndex.value = null;
            }
          },
        );
      });

      testWidgets('04_shop_cosmetics.png', (tester) async {
        await _initShowcaseServices(_baseShowcasePrefs());
        await _pumpAndCapture(
          tester: tester,
          config: const _PosterConfig(
            fileName: '04_shop_cosmetics.png',
            badge: 'CUSTOMIZE EVERYTHING',
            line1: 'SKINS, SHAPES',
            line2: '& THEMES',
            subtitle: '12 skins • 6 shapes • 6 live themes • Boosters',
            bgGradient: [
              Color(0xFF100A2E),
              Color(0xFF2B1B68),
              Color(0xFF081833),
            ],
            glowColor: Color(0xFF9E5CFF),
            accentStart: Color(0xFFD1A4FF),
            accentEnd: Color(0xFF00E5FF),
            seed: 404,
          ),
          screen: const ShopView(),
        );
      });

      testWidgets('05_global_leaderboard.png', (tester) async {
        final prefs = _baseShowcasePrefs()
          ..['asm_user_email'] = 'player@ais.com'
          ..['asm_user_name'] = 'Arun'
          ..['asm_user_country_flag'] = 'IN';
        await _initShowcaseServices(prefs);
        await StorageService.to.setUserEmail('player@ais.com');
        await StorageService.to.setUserName('Arun', notifyCloud: false);
        await StorageService.to.saveCachedLeaderboard([
          LeaderboardUser(
            rank: 1,
            name: 'SkyLegend',
            countryFlag: 'IN',
            stars: 1620,
            level: 542,
            completedLevels: 540,
            frameType: LeaderboardFrameType.diamond.name,
            badgeType: LeaderboardBadgeType.grandChamp.name,
          ),
          LeaderboardUser(
            rank: 2,
            name: 'AquaNova',
            countryFlag: 'US',
            stars: 1485,
            level: 498,
            completedLevels: 496,
            frameType: LeaderboardFrameType.gold.name,
            badgeType: LeaderboardBadgeType.aquaMaster.name,
          ),
          LeaderboardUser(
            rank: 3,
            name: 'ZenFlow',
            countryFlag: 'GB',
            stars: 1320,
            level: 445,
            completedLevels: 442,
            frameType: LeaderboardFrameType.ember.name,
            badgeType: LeaderboardBadgeType.starAce.name,
          ),
          LeaderboardUser(
            rank: 4,
            name: 'Arun (You)',
            countryFlag: 'IN',
            stars: 1185,
            level: 398,
            completedLevels: 396,
            isCurrentUser: true,
            frameType: LeaderboardFrameType.diamond.name,
            badgeType: LeaderboardBadgeType.grandChamp.name,
          ),
          LeaderboardUser(
            rank: 5,
            name: 'PrismDrop',
            countryFlag: 'CA',
            stars: 1110,
            level: 372,
            completedLevels: 370,
            frameType: LeaderboardFrameType.cyan.name,
            badgeType: LeaderboardBadgeType.starAce.name,
          ),
          LeaderboardUser(
            rank: 6,
            name: 'HydroKing',
            countryFlag: 'DE',
            stars: 990,
            level: 334,
            completedLevels: 331,
          ),
          LeaderboardUser(
            rank: 7,
            name: 'LunaPour',
            countryFlag: 'JP',
            stars: 945,
            level: 318,
            completedLevels: 316,
          ),
        ]);

        await _pumpAndCapture(
          tester: tester,
          config: const _PosterConfig(
            fileName: '05_global_leaderboard.png',
            badge: 'GLOBAL COMPETITION',
            line1: 'CLIMB THE',
            line2: 'LEADERBOARD',
            subtitle: 'Top 3 podium, star mastery % & pro badges',
            bgGradient: [
              Color(0xFF0A162D),
              Color(0xFF1A2A55),
              Color(0xFF0D1426),
            ],
            glowColor: Color(0xFFFFC107),
            accentStart: Color(0xFFFFE066),
            accentEnd: Color(0xFFFF9800),
            seed: 505,
          ),
          screen: const LeaderboardView(),
          afterInitialPump: () async {
            if (Get.isRegistered<LeaderboardController>()) {
              final lb = Get.find<LeaderboardController>();
              lb.isLoading.value = false;
              lb.isUserLoggedIn.value = true;
              lb.currentUserRank.value = 4;
              lb.previousUserRank.value = 7;
              lb.hasRankClimbed.value = true;
              lb.userTotalStars.value = 1185;
              lb.userLevel.value = 398;
              lb.starsToNextRank.value = 135;
              lb.leaderboardUsers.assignAll([
                LeaderboardUser(
                  rank: 1,
                  name: 'SkyLegend',
                  countryFlag: 'IN',
                  stars: 1620,
                  level: 542,
                  completedLevels: 540,
                  frameType: LeaderboardFrameType.diamond.name,
                  badgeType: LeaderboardBadgeType.grandChamp.name,
                ),
                LeaderboardUser(
                  rank: 2,
                  name: 'AquaNova',
                  countryFlag: 'US',
                  stars: 1485,
                  level: 498,
                  completedLevels: 496,
                  frameType: LeaderboardFrameType.gold.name,
                  badgeType: LeaderboardBadgeType.aquaMaster.name,
                ),
                LeaderboardUser(
                  rank: 3,
                  name: 'ZenFlow',
                  countryFlag: 'GB',
                  stars: 1320,
                  level: 445,
                  completedLevels: 442,
                  frameType: LeaderboardFrameType.ember.name,
                  badgeType: LeaderboardBadgeType.starAce.name,
                ),
                LeaderboardUser(
                  rank: 4,
                  name: 'Arun (You)',
                  countryFlag: 'IN',
                  stars: 1185,
                  level: 398,
                  completedLevels: 396,
                  isCurrentUser: true,
                  frameType: LeaderboardFrameType.diamond.name,
                  badgeType: LeaderboardBadgeType.grandChamp.name,
                ),
                LeaderboardUser(
                  rank: 5,
                  name: 'PrismDrop',
                  countryFlag: 'CA',
                  stars: 1110,
                  level: 372,
                  completedLevels: 370,
                  frameType: LeaderboardFrameType.cyan.name,
                  badgeType: LeaderboardBadgeType.starAce.name,
                ),
                LeaderboardUser(
                  rank: 6,
                  name: 'HydroKing',
                  countryFlag: 'DE',
                  stars: 990,
                  level: 334,
                  completedLevels: 331,
                ),
                LeaderboardUser(
                  rank: 7,
                  name: 'LunaPour',
                  countryFlag: 'JP',
                  stars: 945,
                  level: 318,
                  completedLevels: 316,
                ),
              ]);
            }
          },
        );
      });

      testWidgets('06_daily_rewards_streak.png', (tester) async {
        await _initShowcaseServices(_baseShowcasePrefs());
        await _pumpAndCapture(
          tester: tester,
          config: const _PosterConfig(
            fileName: '06_daily_rewards_streak.png',
            badge: 'FREE DAILY BONUS',
            line1: 'BUILD YOUR',
            line2: 'STREAK',
            subtitle: '7-day calendar, streak freeze & 500 coin gift',
            bgGradient: [
              Color(0xFF1F0C24),
              Color(0xFF471A2F),
              Color(0xFF12122B),
            ],
            glowColor: Color(0xFFFF8F00),
            accentStart: Color(0xFFFFD54F),
            accentEnd: Color(0xFFFF5252),
            seed: 606,
          ),
          screen: const DailyRewardView(),
        );
      });
    });
  }

  group('Play Store Screenshot Asset Validation', () {
    test('All 6 Play Store screenshots exist as valid 1080x1920 PNGs', () {
      for (final fileName in _kExpectedFiles) {
        final file = File('$_kOutputDir${Platform.pathSeparator}$fileName');
        expect(file.existsSync(), isTrue, reason: 'Missing $fileName');

        final bytes = file.readAsBytesSync();
        expect(
          bytes.length,
          greaterThan(100 * 1024),
          reason: '$fileName looks unexpectedly small (${bytes.length} bytes)',
        );
        expect(
          bytes.sublist(0, 8),
          equals(_kPngSignature),
          reason: '$fileName does not have a valid PNG signature',
        );

        final bd = ByteData.sublistView(Uint8List.fromList(bytes));
        final chunkType = String.fromCharCodes(bytes.sublist(12, 16));
        expect(chunkType, equals('IHDR'), reason: '$fileName missing IHDR');

        final width = bd.getUint32(16, Endian.big);
        final height = bd.getUint32(20, Endian.big);
        expect(width, equals(1080), reason: '$fileName width must be 1080');
        expect(height, equals(1920), reason: '$fileName height must be 1920');
      }
    });
  });
}
