import 'dart:async';
import 'package:get/get.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/storage_service.dart';

class LevelController extends GetxController {
  final storage = StorageService.to;
  bool _isNavigating = false;
  Timer? _navGuardTimer;

  List<int> get filteredLevelIds {
    var maxLevel = AppConstants.totalHandcraftedLevels;
    if (storage.unlockedLevel.value > maxLevel) {
      maxLevel = storage.unlockedLevel.value;
    }
    for (final lvl in storage.levelStars.keys) {
      if (lvl > maxLevel) maxLevel = lvl;
    }
    return List.generate(maxLevel, (i) => i + 1);
  }

  @override
  void onClose() {
    _navGuardTimer?.cancel();
    super.onClose();
  }

  void onLevelTapped(int levelId) {
    if (_isNavigating || !storage.isLevelUnlocked(levelId)) return;
    _isNavigating = true;
    _navGuardTimer?.cancel();
    _navGuardTimer = Timer(const Duration(milliseconds: 350), () {
      _isNavigating = false;
    });

    AudioService.to.playButtonClick();
    final future = Get.toNamed('/game', arguments: {'levelId': levelId, 'fromLevels': true});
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
}
