import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'audio_service.dart';
import 'review_service.dart';
import 'storage_service.dart';

/// Snapshot of Remote Config values used for force-update evaluation.
class RemoteUpdateConfig {
  final int minBuildNumber;
  final bool forceUpdateEnabled;
  final String updateMessage;
  final String storeUrl;
  final bool fetchedFromServer;

  const RemoteUpdateConfig({
    required this.minBuildNumber,
    required this.forceUpdateEnabled,
    required this.updateMessage,
    required this.storeUrl,
    required this.fetchedFromServer,
  });
}

/// Manages Firebase Remote Config force-update checks and Case 2 strict offline locking.
///
/// Once a server fetch confirms [forceUpdateEnabled] and a [minBuildNumber] higher
/// than the running app's build number, the config is persisted in [StorageService]
/// so the user cannot bypass the update lock by turning off the internet.
class ForceUpdateService extends GetxService with WidgetsBindingObserver {
  static ForceUpdateService get to => Get.find<ForceUpdateService>();

  static const String keyMinBuildNumber = 'min_build_number';
  static const String keyForceUpdateEnabled = 'force_update_enabled';
  static const String keyUpdateMessage = 'update_message';
  static const String keyStoreUrl = 'store_url';

  static const String packageId = 'com.aruninnovationstudio.water_bottle_ais';
  static const String defaultUpdateMessage =
      'A new version of AIS Water Bottle is available. Please update to continue playing.';
  static const String defaultStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageId';
  static const String defaultMarketUrl = 'market://details?id=$packageId';

  final Future<RemoteUpdateConfig?> Function()? _fetchConfigOverride;
  final Future<int> Function()? _currentBuildNumberOverride;
  final Future<bool> Function(String storeUrl)? _openStoreOverride;

  ForceUpdateService({
    Future<RemoteUpdateConfig?> Function()? fetchConfigOverride,
    Future<int> Function()? currentBuildNumberOverride,
    Future<bool> Function(String storeUrl)? openStoreOverride,
  })  : _fetchConfigOverride = fetchConfigOverride,
        _currentBuildNumberOverride = currentBuildNumberOverride,
        _openStoreOverride = openStoreOverride;

  final RxBool isUpdateRequired = false.obs;
  final RxInt minBuildNumber = 0.obs;
  final RxInt currentBuildNumber = 0.obs;
  final RxString currentVersionName = ''.obs;
  final RxString updateMessage = defaultUpdateMessage.obs;
  final RxString storeUrl = defaultStoreUrl.obs;

  FirebaseRemoteConfig? _remoteConfig;
  Future<bool>? _inFlightCheck;

  Future<ForceUpdateService> init() async {
    WidgetsBinding.instance.addObserver(this);
    await _initRemoteConfig();
    await _applyCachedStorageState();
    // Kick off Remote Config fetch early without blocking app startup
    if (_fetchConfigOverride == null && Firebase.apps.isNotEmpty) {
      unawaited(checkForUpdate());
    }
    return this;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(checkAndEnforceUpdate());
    }
  }

  Future<void> _initRemoteConfig() async {
    if (_fetchConfigOverride != null) return;
    if (Firebase.apps.isEmpty) return;

    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 15),
          minimumFetchInterval:
              kDebugMode ? Duration.zero : const Duration(minutes: 5),
        ),
      );
      await rc.setDefaults(const {
        keyMinBuildNumber: 0,
        keyForceUpdateEnabled: false,
        keyUpdateMessage: defaultUpdateMessage,
        keyStoreUrl: defaultStoreUrl,
      });
      _remoteConfig = rc;
    } catch (e) {
      debugPrint('ForceUpdateService: RemoteConfig init error: $e');
      _remoteConfig = null;
    }
  }

  Future<void> _applyCachedStorageState() async {
    final appBuild = await _readCurrentBuildNumber();
    currentBuildNumber.value = appBuild;

    if (!Get.isRegistered<StorageService>()) return;
    final storage = StorageService.to;
    final cachedMin = storage.forceUpdateMinBuild;
    final cachedEnabled = storage.forceUpdateEnabled;

    if (cachedMin > 0) {
      minBuildNumber.value = cachedMin;
    }
    if (storage.forceUpdateMessage.isNotEmpty) {
      updateMessage.value = storage.forceUpdateMessage;
    }
    if (storage.forceUpdateStoreUrl.isNotEmpty) {
      storeUrl.value = storage.forceUpdateStoreUrl;
    }

    isUpdateRequired.value = cachedEnabled &&
        cachedMin > 0 &&
        appBuild > 0 &&
        appBuild < cachedMin;
  }

  /// Checks current build against Firebase Remote Config (or cached Case 2 config
  /// when offline). Returns `true` if the app must be frozen for a required update.
  Future<bool> checkForUpdate() {
    final existing = _inFlightCheck;
    if (existing != null) return existing;

    final future = _performCheck().whenComplete(() {
      _inFlightCheck = null;
    });
    _inFlightCheck = future;
    return future;
  }

  /// Re-checks update status and navigates to `/force-update` if locked.
  Future<bool> checkAndEnforceUpdate() async {
    final required = await checkForUpdate();
    _enforceLockIfActive();
    return required;
  }

  void _enforceLockIfActive() {
    if (!isUpdateRequired.value) return;
    if (Get.key.currentState == null) return;
    final route = Get.currentRoute;
    if (route != '/force-update' && route != '/splash') {
      Get.offAllNamed('/force-update');
    }
  }

  Future<bool> _performCheck() async {
    final appBuild = await _readCurrentBuildNumber();
    currentBuildNumber.value = appBuild;

    RemoteUpdateConfig? remote;
    try {
      if (_fetchConfigOverride != null) {
        remote = await _fetchConfigOverride();
      } else {
        remote = await _fetchFromFirebaseRemoteConfig();
      }
    } catch (e) {
      debugPrint('ForceUpdateService: checkForUpdate fetch failed: $e');
    }

    int effectiveMinBuild = 0;
    bool effectiveEnabled = false;
    String effectiveMessage = defaultUpdateMessage;
    String effectiveStoreUrl = defaultStoreUrl;

    if (remote != null && remote.fetchedFromServer) {
      effectiveMinBuild = remote.minBuildNumber;
      effectiveEnabled = remote.forceUpdateEnabled;
      effectiveMessage = remote.updateMessage.trim().isNotEmpty
          ? remote.updateMessage.trim()
          : defaultUpdateMessage;
      effectiveStoreUrl = remote.storeUrl.trim().isNotEmpty
          ? remote.storeUrl.trim()
          : defaultStoreUrl;

      // Persist confirmed server config for Case 2 strict offline lock
      if (Get.isRegistered<StorageService>()) {
        await StorageService.to.saveForceUpdateConfig(
          minBuildNumber: effectiveMinBuild,
          enabled: effectiveEnabled,
          message: effectiveMessage,
          storeUrl: effectiveStoreUrl,
        );
      }
    } else if (Get.isRegistered<StorageService>()) {
      // Offline / failed fetch fallback -> enforce last confirmed server config
      final storage = StorageService.to;
      effectiveMinBuild = storage.forceUpdateMinBuild;
      effectiveEnabled = storage.forceUpdateEnabled;
      effectiveMessage = storage.forceUpdateMessage.trim().isNotEmpty
          ? storage.forceUpdateMessage.trim()
          : defaultUpdateMessage;
      effectiveStoreUrl = storage.forceUpdateStoreUrl.trim().isNotEmpty
          ? storage.forceUpdateStoreUrl.trim()
          : defaultStoreUrl;
    }

    minBuildNumber.value = effectiveMinBuild;
    updateMessage.value = effectiveMessage;
    storeUrl.value = effectiveStoreUrl;

    final locked = effectiveEnabled &&
        effectiveMinBuild > 0 &&
        appBuild > 0 &&
        appBuild < effectiveMinBuild;
    isUpdateRequired.value = locked;

    debugPrint(
      'ForceUpdateService: currentBuild=$appBuild, minBuild=$effectiveMinBuild, '
      'enabled=$effectiveEnabled, fromServer=${remote?.fetchedFromServer ?? false}, '
      'locked=$locked',
    );

    // If a slow fetch completed after Splash already moved to /home or /tutorial,
    // immediately enforce the freeze screen.
    _enforceLockIfActive();

    return locked;
  }

  Future<int> _readCurrentBuildNumber() async {
    if (_currentBuildNumberOverride != null) {
      return _currentBuildNumberOverride();
    }
    try {
      final info = await PackageInfo.fromPlatform();
      currentVersionName.value = info.version;
      return int.tryParse(info.buildNumber.trim()) ?? 0;
    } catch (e) {
      debugPrint('ForceUpdateService: PackageInfo error: $e');
      return 0;
    }
  }

  Future<RemoteUpdateConfig?> _fetchFromFirebaseRemoteConfig() async {
    if (_remoteConfig == null) {
      await _initRemoteConfig();
    }
    final rc = _remoteConfig;
    if (rc == null) return null;

    try {
      await rc.fetchAndActivate().timeout(const Duration(seconds: 15));
      final status = rc.lastFetchStatus;
      final hasFetchedBefore = rc.lastFetchTime.millisecondsSinceEpoch > 0;
      if (status != RemoteConfigFetchStatus.success && !hasFetchedBefore) {
        debugPrint('ForceUpdateService: fetch status=$status, no prior fetch.');
        return null;
      }

      final minBuildInt = rc.getInt(keyMinBuildNumber);
      final minBuild = minBuildInt != 0
          ? minBuildInt
          : (int.tryParse(rc.getString(keyMinBuildNumber).trim()) ?? 0);
      final enabled = rc.getBool(keyForceUpdateEnabled);
      final message = rc.getString(keyUpdateMessage);
      final url = rc.getString(keyStoreUrl);

      return RemoteUpdateConfig(
        minBuildNumber: minBuild,
        forceUpdateEnabled: enabled,
        updateMessage: message,
        storeUrl: url,
        fetchedFromServer: status == RemoteConfigFetchStatus.success || hasFetchedBefore,
      );
    } catch (e) {
      debugPrint('ForceUpdateService: RemoteConfig fetchAndActivate error: $e');
      return null;
    }
  }

  /// Opens the app store page so the user can install the latest update.
  Future<bool> openStore() async {
    if (Get.isRegistered<AudioService>()) {
      AudioService.to.playButtonClick();
    }

    final customUrl = storeUrl.value.trim();
    if (_openStoreOverride != null) {
      return _openStoreOverride(customUrl.isNotEmpty ? customUrl : defaultStoreUrl);
    }

    final candidates = <Uri>[
      if (customUrl.isNotEmpty && customUrl != defaultStoreUrl)
        Uri.parse(customUrl),
      Uri.parse(defaultMarketUrl),
      Uri.parse(defaultStoreUrl),
    ];

    for (final uri in candidates) {
      try {
        if (await canLaunchUrl(uri)) {
          final launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) return true;
        }
      } catch (e) {
        debugPrint('ForceUpdateService: launchUrl failed for $uri: $e');
      }
    }

    if (Get.isRegistered<ReviewService>()) {
      final opened = await ReviewService.to.openStoreListing();
      if (opened) return true;
    }

    Get.snackbar(
      'Update Required',
      'Could not open the Play Store. Please update the app manually.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.95),
      colorText: Colors.white,
    );
    return false;
  }
}
