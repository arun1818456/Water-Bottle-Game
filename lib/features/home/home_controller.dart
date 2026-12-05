import 'dart:async';
import 'package:get/get.dart';
import '../../core/services/ads_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/storage_service.dart';

class HomeController extends GetxController {
  final storage = StorageService.to;
  final ads = AdsService.to;

  bool _isNavigating = false;
  Timer? _navGuardTimer;

  @override
  void onInit() {
    super.onInit();
    ads.loadHomeBanner();
  }

  @override
  void onClose() {
    _navGuardTimer?.cancel();
    super.onClose();
  }

  void _navigateTo(String route, {dynamic arguments}) {
    if (_isNavigating) return;
    _isNavigating = true;
    _navGuardTimer?.cancel();
    _navGuardTimer = Timer(const Duration(milliseconds: 350), () {
      _isNavigating = false;
    });

    AudioService.to.playButtonClick();
    final future = Get.toNamed(route, arguments: arguments);
    if (future != null) {
      future.whenComplete(() {
        _navGuardTimer?.cancel();
        _isNavigating = false;
      });
    } else {
      _navGuardTimer?.cancel();
      _isNavigating = false;
    }
  }

  void onPlayPressed() {
    final targetLevel = storage.unlockedLevel.value;
    _navigateTo('/game', arguments: {'levelId': targetLevel});
  }

  void onLevelSelectPressed() => _navigateTo('/levels');

  void onShopPressed() => _navigateTo('/shop');

  void onDailyRewardPressed() => _navigateTo('/daily-reward');

  void onLeaderboardPressed() => _navigateTo('/leaderboard');

  void onSettingsPressed() => _navigateTo('/settings');
}
