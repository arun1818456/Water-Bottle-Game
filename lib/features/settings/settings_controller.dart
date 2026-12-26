import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/ads_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/review_service.dart';
import '../../core/services/storage_service.dart';
import '../leaderboard/leaderboard_controller.dart';

class SettingsController extends GetxController {
  final storage = StorageService.to;
  final RxString versionString = AppConstants.appVersion.obs;
  final RxBool _fallbackPrivacyOptionsRequired = false.obs;
  bool _isOpeningPrivacyOptions = false;

  RxBool get isPrivacyOptionsRequired => Get.isRegistered<AdsService>()
      ? AdsService.to.isPrivacyOptionsRequired
      : _fallbackPrivacyOptionsRequired;

  @override
  void onInit() {
    super.onInit();
    _loadPackageInfo();
    unawaited(_syncPrivacyOptionsStatus());
  }

  Future<void> _syncPrivacyOptionsStatus() async {
    if (!Get.isRegistered<AdsService>()) return;
    await AdsService.to.refreshPrivacyOptionsStatus();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      versionString.value = '${info.version}+${info.buildNumber}';
    } catch (_) {
      versionString.value = AppConstants.appVersion;
    }
  }

  void toggleSound(bool val) {
    AudioService.to.playButtonClick();
    storage.setSoundEnabled(val);
  }

  void toggleMusic(bool val) {
    AudioService.to.playButtonClick();
    storage.setMusicEnabled(val);
  }

  void toggleVibration(bool val) {
    AudioService.to.playButtonClick();
    storage.setVibrationEnabled(val);
  }

  void selectAppBackgroundTheme(AppBackgroundThemeType theme) {
    if (storage.appBackgroundTheme.value == theme.name) return;
    AudioService.to.playButtonClick();
    storage.setAppBackgroundTheme(theme);
  }

  void confirmResetProgress() {
    AudioService.to.playButtonClick();
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E1020), Color(0xFF0F0B18)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFFFF5252).withValues(alpha: 0.6),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF5252).withValues(alpha: 0.25),
                blurRadius: 20,
              ),
              const BoxShadow(
                color: Colors.black87,
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFF5252).withValues(alpha: 0.15),
                  border: Border.all(color: const Color(0xFFFF5252), width: 1.5),
                ),
                child: const Icon(
                  Icons.delete_forever_rounded,
                  color: Color(0xFFFF5252),
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Reset Progress?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'This will permanently clear all your unlocked levels, earned coins, and custom skins. Are you sure you want to proceed?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        if (Get.isRegistered<FirebaseService>() &&
                            FirebaseService.to.isUserLoggedIn) {
                          await FirebaseService.to.signOut();
                        }
                        await storage.resetAll();
                        Get.back();
                        Get.snackbar(
                          'Progress Reset',
                          'Game progress has been successfully reset.',
                          snackPosition: SnackPosition.BOTTOM,
                          backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.95),
                          colorText: Colors.white,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF5252), Color(0xFFD50000)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF5252).withValues(alpha: 0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Reset All',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  void confirmDeleteAccount() {
    AudioService.to.playButtonClick();
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF281018), Color(0xFF12080E)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFFFF5252).withValues(alpha: 0.7),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF5252).withValues(alpha: 0.28),
                blurRadius: 20,
              ),
              const BoxShadow(
                color: Colors.black87,
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFF5252).withValues(alpha: 0.18),
                    border: Border.all(color: const Color(0xFFFF5252), width: 1.5),
                  ),
                  child: const Icon(
                    Icons.person_remove_rounded,
                    color: Color(0xFFFF8A8A),
                    size: 30,
                  ),
                ),
                const SizedBox(height: 16),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Delete Account & Data?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'This will permanently delete your Firebase account, cloud save (levels, stars, coins, skins), and global leaderboard entry, and clear local progress on this device.\n\nThis action cannot be undone.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Get.back(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          Get.back();
                          if (!Get.isRegistered<FirebaseService>()) return;
                          final err = await FirebaseService.to.deleteAccount();
                          if (err == null) {
                            if (Get.isRegistered<LeaderboardController>()) {
                              Get.find<LeaderboardController>()
                                  .refreshLeaderboard(invalidateCache: true);
                            }
                            Get.snackbar(
                              'Account Deleted',
                              'Your Firebase account, cloud progress, and leaderboard entry have been permanently deleted.',
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.95),
                              colorText: Colors.white,
                              duration: const Duration(seconds: 4),
                            );
                          } else {
                            Get.snackbar(
                              'Delete Account',
                              err,
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: const Color(0xFF7F1D1D)
                                  .withValues(alpha: 0.95),
                              colorText: Colors.white,
                              duration: const Duration(seconds: 4),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF5252), Color(0xFFD50000)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF5252)
                                    .withValues(alpha: 0.4),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Delete Forever',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void showPrivacyPolicy() {
    AudioService.to.playButtonClick();
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0E223D), Color(0xFF071324)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.2),
                blurRadius: 20,
              ),
              const BoxShadow(
                color: Colors.black87,
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.privacy_tip_rounded,
                      color: Color(0xFF00E5FF),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Privacy Policy',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Flexible(
                child: SingleChildScrollView(
                  physics: BouncingScrollPhysics(),
                  child: Text(
                    '${AppConstants.appName} is committed to protecting your privacy.\n\n'
                    '• Local Data: Game state, levels, coins, and settings are stored locally on your device.\n\n'
                    '• Google Sign-In & Cloud Backup: If you choose to sign in with Google, Firebase Authentication handles sign-in and Cloud Firestore stores your display name, profile photo URL, country flag, and game progress to enable cloud sync and the global leaderboard.\n\n'
                    '• Account & Data Deletion: You can permanently delete your Firebase account and all associated cloud data anytime inside the app via Settings → Account & Cloud Backup → Delete Account & Cloud Data (or under Game Data → Delete Account & Data), or by emailing aruninnovationstudio@gmail.com.\n\n'
                    '• Advertisements: Google Mobile Ads (AdMob) may collect device identifiers and usage data to serve personalized or non-personalized ads in accordance with Google\'s privacy policy and your consent preferences. Where required by regional privacy laws, you can review or update your consent anytime via Settings → Ad Privacy Options.\n\n'
                    'For any questions or privacy concerns, please contact aruninnovationstudio@gmail.com',
                    style: TextStyle(
                      height: 1.5,
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00E5FF), Color(0xFF0072FF)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'I Understand',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> openAdPrivacyOptions() async {
    if (_isOpeningPrivacyOptions) return;
    _isOpeningPrivacyOptions = true;
    AudioService.to.playButtonClick();
    try {
      if (!Get.isRegistered<AdsService>()) return;
      final error = await AdsService.to.showPrivacyOptionsForm();
      if (error == null) {
        Get.snackbar(
          'Ad Privacy Updated',
          'Your ad consent preferences have been saved.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.95),
          colorText: Colors.white,
        );
      } else {
        Get.snackbar(
          'Ad Privacy Options',
          error,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.95),
          colorText: Colors.white,
        );
      }
    } finally {
      _isOpeningPrivacyOptions = false;
    }
  }

  Future<void> updateApp() async {
    AudioService.to.playButtonClick();
    final marketUri = Uri.parse('market://details?id=com.aruninnovationstudio.water_bottle_ais');
    final webUri = Uri.parse('https://play.google.com/store/apps/details?id=com.aruninnovationstudio.water_bottle_ais');
    try {
      if (await canLaunchUrl(marketUri)) {
        await launchUrl(marketUri, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar(
          'Error',
          'Could not open the Play Store',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.95),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Could not open the Play Store: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.95),
        colorText: Colors.white,
      );
    }
  }

  Future<void> rateApp() async {
    AudioService.to.playButtonClick();

    if (Get.isRegistered<ReviewService>()) {
      final opened = await ReviewService.to.openStoreListing();
      if (opened) return;
    }

    final marketUri = Uri.parse('market://details?id=com.aruninnovationstudio.water_bottle_ais');
    final webUri = Uri.parse('https://play.google.com/store/apps/details?id=com.aruninnovationstudio.water_bottle_ais');

    try {
      if (await canLaunchUrl(marketUri)) {
        await launchUrl(marketUri, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar(
          'Rate App',
          'Could not open the Play Store page.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.95),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Rate App',
        'Could not open the Play Store: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.95),
        colorText: Colors.white,
      );
    }
  }

  Future<void> shareApp() async {
    AudioService.to.playButtonClick();
    const shareText = '🎮 Play AIS Water Bottle - The ultimate water pouring and sorting puzzle game! 💧🧪\n\n'
        'Download now on Google Play Store:\n'
        'https://play.google.com/store/apps/details?id=com.aruninnovationstudio.water_bottle_ais\n\n'
        'Can you beat all 600+ levels? Challenge your friends! 🏆';

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: 'Play AIS Water Bottle Puzzle Game!',
        ),
      );
    } catch (e) {
      Get.snackbar(
        'Share',
        'Could not open share dialog: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.95),
        colorText: Colors.white,
      );
    }
  }
}
