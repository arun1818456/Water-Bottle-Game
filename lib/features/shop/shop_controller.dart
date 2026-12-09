import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/storage_service.dart';

class ShopController extends GetxController {
  final storage = StorageService.to;
  final RxInt selectedTab = 0.obs; // 0 = Skins, 1 = Shapes, 2 = Backgrounds, 3 = Boosters, 4 = Effects

  void selectTab(int index) {
    AudioService.to.playButtonClick();
    selectedTab.value = index;
  }

  Future<void> onBottleAction(BottleSkinType skin) async {
    AudioService.to.playButtonClick();

    final isUnlocked = storage.unlockedBottleSkins.contains(skin.name);
    if (isUnlocked) {
      await storage.equipBottleSkin(skin.name);
      Get.snackbar(
        'Equipped!',
        '${skin.title} is now active.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } else {
      final success = await storage.buyAndUnlockBottleSkin(skin);
      if (success) {
        AudioService.to.playWinSound();
        Get.snackbar(
          'Unlocked!',
          'You unlocked ${skin.title}!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.black87,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      } else {
        Get.snackbar(
          'Not Enough Coins',
          'Complete more levels to earn coins!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withAlpha(200),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }
    }
  }

  Future<void> onBottleShapeAction(BottleShapeType shape) async {
    AudioService.to.playButtonClick();

    final isUnlocked = storage.unlockedBottleShapes.contains(shape.name);
    if (isUnlocked) {
      await storage.equipBottleShape(shape.name);
      Get.snackbar(
        'Equipped!',
        '${shape.title} shape is now active.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } else {
      final success = await storage.buyAndUnlockBottleShape(shape);
      if (success) {
        AudioService.to.playWinSound();
        Get.snackbar(
          'Unlocked!',
          'You unlocked ${shape.title} shape!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.black87,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      } else {
        Get.snackbar(
          'Not Enough Coins',
          'Complete more levels to earn coins!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withAlpha(200),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }
    }
  }

  Future<void> onBackgroundAction(BackgroundThemeType bg) async {
    AudioService.to.playButtonClick();

    final isUnlocked = storage.unlockedBackgrounds.contains(bg.name);
    if (isUnlocked) {
      await storage.equipBackground(bg.name);
      Get.snackbar(
        'Equipped!',
        '${bg.title} background is now active.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } else {
      final success = await storage.buyAndUnlockBackground(bg);
      if (success) {
        AudioService.to.playWinSound();
        Get.snackbar(
          'Unlocked!',
          'You unlocked ${bg.title}!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.black87,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      } else {
        Get.snackbar(
          'Not Enough Coins',
          'Complete more levels to earn coins!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withAlpha(200),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }
    }
  }

  Future<void> onBoosterPackAction(BoosterPackType pack) async {
    AudioService.to.playButtonClick();

    final success = await storage.buyBoosterPack(pack);
    if (success) {
      AudioService.to.playWinSound();
      Get.snackbar(
        'Pack Purchased!',
        '${pack.title} added to your inventory.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } else {
      Get.snackbar(
        'Not Enough Coins',
        'You need ${pack.price} coins for ${pack.title}.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withAlpha(200),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> onEffectStyleAction(EffectStyleType effect) async {
    AudioService.to.playButtonClick();

    final isUnlocked = storage.unlockedEffectStyles.contains(effect.name);
    if (isUnlocked) {
      await storage.equipEffectStyle(effect.name);
      Get.snackbar(
        'Equipped!',
        '${effect.title} effect is now active.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } else {
      final success = await storage.buyAndUnlockEffectStyle(effect);
      if (success) {
        AudioService.to.playWinSound();
        Get.snackbar(
          'Unlocked!',
          'You unlocked ${effect.title}!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.black87,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      } else {
        Get.snackbar(
          'Not Enough Coins',
          'Complete more levels to earn coins!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withAlpha(200),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }
    }
  }
}
