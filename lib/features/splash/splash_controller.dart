import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/app_images.dart';
import '../../core/services/force_update_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/widgets/app_screen_background.dart';

class SplashController extends GetxController {
  final RxDouble progress = 0.0.obs;
  bool _loadingStarted = false;

  /// Starts after SplashView has a BuildContext so Home assets can be decoded
  /// into Flutter's image cache before the route changes.
  void startLoading(BuildContext context) {
    if (_loadingStarted) return;
    _loadingStarted = true;
    _startLoadingSequence(context);
  }

  Future<void> _startLoadingSequence(BuildContext context) async {
    final updateCheck = Get.isRegistered<ForceUpdateService>()
        ? ForceUpdateService.to.checkForUpdate()
        : Future<bool>.value(false);

    final homeAssets = Future.wait([
      precacheImage(const AssetImage(AppImages.backGround), context),
      precacheImage(
        ResizeImage(
          const AssetImage(AppImages.backGround),
          width: AppScreenBackground.backdropCacheWidth,
        ),
        context,
      ),
      precacheImage(const AssetImage(AppImages.appLogo), context),
    ]);

    for (var i = 1; i <= 100; i++) {
      await Future.delayed(const Duration(milliseconds: 15));
      progress.value = i / 100.0;
    }

    // Do not stall on Splash if image precaching fails or takes too long.
    try {
      await homeAssets.timeout(const Duration(seconds: 3));
    } catch (_) {}

    // Wait up to 6s on Splash; if network is slower, ForceUpdateService finishes
    // in background and enforces the lock screen as soon as server values arrive.
    try {
      await updateCheck.timeout(const Duration(seconds: 6));
    } catch (_) {}

    await Future.delayed(const Duration(milliseconds: 250));
    if (isClosed) return;

    if (Get.isRegistered<ForceUpdateService>() &&
        ForceUpdateService.to.isUpdateRequired.value) {
      Get.offAllNamed('/force-update');
      return;
    }

    // Check if app is opened for the first time (tutorial not yet completed)
    final isFirstTime = !StorageService.to.tutorialCompleted.value;
    if (isFirstTime) {
      Get.offNamed('/tutorial');
    } else {
      Get.offNamed('/home');
    }
  }
}
