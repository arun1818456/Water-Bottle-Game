import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'core/constants/app_constants.dart';
import 'core/services/ads_service.dart';
import 'core/services/audio_service.dart';
import 'core/services/firebase_service.dart';
import 'core/services/force_update_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/review_service.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'features/daily_reward/daily_reward_view.dart';
import 'features/force_update/force_update_view.dart';
import 'features/game/game_view.dart';
import 'features/home/home_view.dart';
import 'features/leaderboard/leaderboard_view.dart';
import 'features/levels/level_select_view.dart';
import 'features/shop/shop_view.dart';
import 'features/settings/settings_view.dart';
import 'features/splash/splash_view.dart';
 
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait for optimal puzzle casual play
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Hide system navigation bar completely across the ENTIRE APP from Splash screen startup
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
  );

  // Initialize Core Services
  await Get.putAsync(() => StorageService().init());
  await Get.putAsync(() => NotificationService().init());
  await Get.putAsync(() => AudioService().init());
  await Get.putAsync(() => AdsService().init());
  await Get.putAsync(() => FirebaseService().init());
  await Get.putAsync(() => ForceUpdateService().init());
  await Get.putAsync(() => ReviewService().init());

  runApp(const AisWaterBottleApp());
}

class AisWaterBottleApp extends StatelessWidget {
  const AisWaterBottleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: '/splash',
      defaultTransition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
      getPages: [
        GetPage(
          name: '/splash',
          page: () => const SplashView(),
          transition: Transition.fade,
        ),
        GetPage(
          name: '/force-update',
          page: () => const ForceUpdateView(),
          transition: Transition.fade,
        ),
        GetPage(
          name: '/home',
          page: () => const HomeView(),
          transition: Transition.fade,
        ),
        GetPage(
          name: '/tutorial',
          page: () => const GameView(isTutorial: true),
          transition: Transition.fade,
        ),
        GetPage(
          name: '/game',
          page: () {
            final args = Get.arguments as Map<String, dynamic>?;
            final lvlId = args?['levelId'] as int?;
            final fromLevels = args?['fromLevels'] as bool? ?? false;
            return GameView(levelId: lvlId, fromLevels: fromLevels);
          },
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/levels',
          page: () => const LevelSelectView(),
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/shop',
          page: () => const ShopView(),
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/daily-reward',
          page: () => const DailyRewardView(),
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/leaderboard',
          page: () => const LeaderboardView(),
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/settings',
          page: () => const SettingsView(),
          transition: Transition.rightToLeft,
        ),
      ],
    );
  }
}
