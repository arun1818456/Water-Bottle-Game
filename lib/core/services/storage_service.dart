import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../../features/leaderboard/leaderboard_controller.dart';

/// StorageService manages persistent player data using SharedPreferences.
/// Designed with a clean interface so Hive or an alternative storage engine
/// can replace it seamlessly if desired.
class StorageService extends GetxService {
  static StorageService get to => Get.find<StorageService>();

  late SharedPreferences _prefs;

  /// Optional listener triggered when important player progress changes
  VoidCallback? onDataChanged;

  // Keys
  static const String _keyCoins = 'asm_coins';
  static const String _keyDebugCoinsSeeded = 'asm_debug_50k_seeded';
  static const int debugStartingCoins = 50000;
  static const String _keyUnlockedLevel = 'asm_unlocked_level';
  static const String _keyCurrentLevel = 'asm_current_level';
  static const String _keyLevelStars = 'asm_level_stars';
  static const String _keyCompletedCount = 'asm_completed_count';
  static const String _keyTutorialCompleted = 'asm_tutorial_completed';

  static const String _keyBottleSkins = 'asm_unlocked_bottle_skins';
  static const String _keyEquippedBottle = 'asm_equipped_bottle';
  static const String _keyBottleShapes = 'asm_unlocked_bottle_shapes';
  static const String _keyEquippedBottleShape = 'asm_equipped_bottle_shape';
  static const String _keyBackgrounds = 'asm_unlocked_backgrounds';
  static const String _keyEquippedBackground = 'asm_equipped_background';
  static const String _keyEffectStyles = 'asm_unlocked_effects';
  static const String _keyEquippedEffect = 'asm_equipped_effect';
  static const String _keyHintPackCount = 'asm_booster_hint_count';
  static const String _keyExtraBottlePackCount = 'asm_booster_bottle_count';
  static const String _keyRevealPackCount = 'asm_booster_reveal_count';
  static const String _keyStreakFreezeCount = 'asm_streak_freeze_count';
  static const String _keyLeaderboardFrames = 'asm_unlocked_lb_frames';
  static const String _keyEquippedLeaderboardFrame = 'asm_equipped_lb_frame';
  static const String _keyLeaderboardBadges = 'asm_unlocked_lb_badges';
  static const String _keyEquippedLeaderboardBadge = 'asm_equipped_lb_badge';

  static const String _keySound = 'asm_sound_enabled';
  static const String _keyMusic = 'asm_music_enabled';
  static const String _keyVibration = 'asm_vibration_enabled';
  static const String _keyAppBackgroundTheme = 'asm_app_background_theme';

  static const String _keyDailyLastClaim = 'asm_daily_last_claim';
  static const String _keyDailyStreak = 'asm_daily_streak';

  static const String _keyUserId = 'asm_user_id';
  static const String _keyUserName = 'asm_user_name';
  static const String _keyUserPhotoUrl = 'asm_user_photo_url';
  static const String _keyUserAvatar = 'asm_user_avatar';
  static const String _keyUserEmail = 'asm_user_email';
  static const String _keyCountryFlag = 'asm_user_country_flag';
  static const String _keyLastRank = 'asm_last_leaderboard_rank';
  static const String _keyNotificationIndex = 'asm_notification_message_idx';
  static const String _keyGooglePromoShown = 'asm_google_promo_shown';
  static const String _keyGooglePromoLastShownMs = 'asm_google_promo_last_shown_ms';
  static const String _keyZoomHintShown = 'asm_zoom_hint_shown';
  static const String _keyLastReviewPromptMs = 'asm_last_review_prompt_ms';
  static const String _keyReviewPromptCount = 'asm_review_prompt_count';
  static const String _keyReviewPromptedLevels = 'asm_review_prompted_levels';
  static const String _keyLastSignedInUid = 'asm_last_signed_in_uid';
  static const String _keyCachedLeaderboard = 'asm_cached_cloud_leaderboard';
  static const String _keyForceUpdateMinBuild = 'asm_force_update_min_build';
  static const String _keyForceUpdateEnabled = 'asm_force_update_enabled';
  static const String _keyForceUpdateMessage = 'asm_force_update_message';
  static const String _keyForceUpdateStoreUrl = 'asm_force_update_store_url';

  // Reactive Observables for Real-time UI updates
  final RxInt coins = 100.obs;
  final RxInt unlockedLevel = 1.obs;
  final RxInt currentLevel = 1.obs;
  final RxMap<int, int> levelStars = <int, int>{}.obs;
  final RxInt completedCount = 0.obs;
  final RxBool tutorialCompleted = false.obs;

  final RxList<String> unlockedBottleSkins = <String>['glass'].obs;
  final RxString equippedBottleSkin = 'glass'.obs;
  final RxList<String> unlockedBottleShapes = <String>['classic'].obs;
  final RxString equippedBottleShape = 'classic'.obs;
  final RxList<String> unlockedBackgrounds = <String>['classic'].obs;
  final RxString equippedBackground = 'classic'.obs;
  final RxList<String> unlockedEffectStyles = <String>['classic'].obs;
  final RxString equippedEffectStyle = 'classic'.obs;

  final RxInt hintPackCount = 0.obs;
  final RxInt extraBottlePackCount = 0.obs;
  final RxInt revealPackCount = 0.obs;
  final RxInt streakFreezeCount = 0.obs;

  final RxList<String> unlockedLeaderboardFrames = <String>['classic'].obs;
  final RxString equippedLeaderboardFrame = 'classic'.obs;
  final RxList<String> unlockedLeaderboardBadges = <String>['none'].obs;
  final RxString equippedLeaderboardBadge = 'none'.obs;

  final RxBool soundEnabled = true.obs;
  final RxMusicEnabled musicEnabled = RxMusicEnabled(true);
  final RxBool vibrationEnabled = true.obs;
  final RxString appBackgroundTheme = AppBackgroundThemeType.deepOcean.name.obs;

  AppBackgroundThemeType get activeAppBackgroundTheme =>
      AppBackgroundThemeType.values.firstWhere(
        (t) => t.name == appBackgroundTheme.value,
        orElse: () => AppBackgroundThemeType.deepOcean,
      );

  final RxInt dailyStreak = 0.obs;
  final RxString lastDailyClaimDate = ''.obs;

  bool get _isDebugApp =>
      kDebugMode &&
      (kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST'));

  Future<StorageService> init() async {
    _prefs = await SharedPreferences.getInstance();
    _loadAll();
    if (_isDebugApp) {
      await ensureDebugStartingCoins();
    }
    return this;
  }

  /// Grants [debugStartingCoins] (50,000) once in debug app builds so shop
  /// items and prices can be tested without unlocking everything for free.
  @visibleForTesting
  Future<void> ensureDebugStartingCoins() async {
    if (_prefs.getBool(_keyDebugCoinsSeeded) ?? false) return;
    if (coins.value < debugStartingCoins) {
      coins.value = debugStartingCoins;
      await _prefs.setInt(_keyCoins, coins.value);
    }
    await _prefs.setBool(_keyDebugCoinsSeeded, true);
  }

  void _loadAll() {
    coins.value = _prefs.getInt(_keyCoins) ?? 100;
    unlockedLevel.value = _prefs.getInt(_keyUnlockedLevel) ?? 1;
    currentLevel.value = _prefs.getInt(_keyCurrentLevel) ?? 1;
    completedCount.value = _prefs.getInt(_keyCompletedCount) ?? 0;
    tutorialCompleted.value = _prefs.getBool(_keyTutorialCompleted) ?? false;

    // Load stars map
    final starsRaw = _prefs.getString(_keyLevelStars);
    if (starsRaw != null && starsRaw.isNotEmpty) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(starsRaw);
        final parsed = decoded.map((k, v) => MapEntry(int.parse(k), v as int));
        levelStars.assignAll(parsed);
      } catch (_) {
        levelStars.clear();
      }
    }

    // Load cosmetics (sanitize against active shop catalogs so removed items
    // from older builds safely fall back to defaults without breaking UI state)
    final validSkinNames = BottleSkinType.values.map((e) => e.name).toSet();
    final skinsList = _prefs.getStringList(_keyBottleSkins);
    if (skinsList != null && skinsList.isNotEmpty) {
      final sanitizedSkins = skinsList.where(validSkinNames.contains).toSet()
        ..add(BottleSkinType.glass.name);
      unlockedBottleSkins.assignAll(sanitizedSkins);
      if (!setEquals(sanitizedSkins, skinsList.toSet())) {
        _prefs.setStringList(_keyBottleSkins, unlockedBottleSkins.toList());
      }
    } else {
      unlockedBottleSkins.assignAll([BottleSkinType.glass.name]);
    }
    final savedSkin = _prefs.getString(_keyEquippedBottle);
    equippedBottleSkin.value =
        (savedSkin != null && unlockedBottleSkins.contains(savedSkin))
            ? savedSkin
            : BottleSkinType.glass.name;
    if (savedSkin != null && savedSkin != equippedBottleSkin.value) {
      _prefs.setString(_keyEquippedBottle, equippedBottleSkin.value);
    }

    final validShapeNames = BottleShapeType.values.map((e) => e.name).toSet();
    final shapesList = _prefs.getStringList(_keyBottleShapes);
    if (shapesList != null && shapesList.isNotEmpty) {
      final sanitizedShapes = shapesList.where(validShapeNames.contains).toSet()
        ..add(BottleShapeType.classic.name);
      unlockedBottleShapes.assignAll(sanitizedShapes);
      if (!setEquals(sanitizedShapes, shapesList.toSet())) {
        _prefs.setStringList(_keyBottleShapes, unlockedBottleShapes.toList());
      }
    } else {
      unlockedBottleShapes.assignAll([BottleShapeType.classic.name]);
    }
    final savedShape = _prefs.getString(_keyEquippedBottleShape);
    equippedBottleShape.value =
        (savedShape != null && unlockedBottleShapes.contains(savedShape))
            ? savedShape
            : BottleShapeType.classic.name;
    if (savedShape != null && savedShape != equippedBottleShape.value) {
      _prefs.setString(_keyEquippedBottleShape, equippedBottleShape.value);
    }

    final validBgNames = BackgroundThemeType.values.map((e) => e.name).toSet();
    final bgList = _prefs.getStringList(_keyBackgrounds);
    if (bgList != null && bgList.isNotEmpty) {
      final sanitized = bgList.where(validBgNames.contains).toSet()
        ..add(BackgroundThemeType.classic.name);
      unlockedBackgrounds.assignAll(sanitized);
      if (!setEquals(sanitized, bgList.toSet())) {
        _prefs.setStringList(_keyBackgrounds, unlockedBackgrounds.toList());
      }
    } else {
      unlockedBackgrounds.assignAll([BackgroundThemeType.classic.name]);
    }
    final savedBg = _prefs.getString(_keyEquippedBackground);
    equippedBackground.value =
        (savedBg != null && unlockedBackgrounds.contains(savedBg))
            ? savedBg
            : BackgroundThemeType.classic.name;
    if (savedBg != null && savedBg != equippedBackground.value) {
      _prefs.setString(_keyEquippedBackground, equippedBackground.value);
    }

    final validEffectNames = EffectStyleType.values.map((e) => e.name).toSet();
    final effectsList = _prefs.getStringList(_keyEffectStyles);
    if (effectsList != null && effectsList.isNotEmpty) {
      final sanitizedEffects =
          effectsList.where(validEffectNames.contains).toSet()
            ..add(EffectStyleType.classic.name);
      unlockedEffectStyles.assignAll(sanitizedEffects);
      if (!setEquals(sanitizedEffects, effectsList.toSet())) {
        _prefs.setStringList(_keyEffectStyles, unlockedEffectStyles.toList());
      }
    } else {
      unlockedEffectStyles.assignAll([EffectStyleType.classic.name]);
    }
    final savedEffect = _prefs.getString(_keyEquippedEffect);
    equippedEffectStyle.value =
        (savedEffect != null && unlockedEffectStyles.contains(savedEffect))
            ? savedEffect
            : EffectStyleType.classic.name;
    if (savedEffect != null && savedEffect != equippedEffectStyle.value) {
      _prefs.setString(_keyEquippedEffect, equippedEffectStyle.value);
    }

    hintPackCount.value = _prefs.getInt(_keyHintPackCount) ?? 0;
    extraBottlePackCount.value = _prefs.getInt(_keyExtraBottlePackCount) ?? 0;
    revealPackCount.value = _prefs.getInt(_keyRevealPackCount) ?? 0;
    streakFreezeCount.value = _prefs.getInt(_keyStreakFreezeCount) ?? 0;

    final validFrameNames =
        LeaderboardFrameType.values.map((e) => e.name).toSet();
    final lbFramesList = _prefs.getStringList(_keyLeaderboardFrames);
    if (lbFramesList != null && lbFramesList.isNotEmpty) {
      final sanitizedFrames =
          lbFramesList.where(validFrameNames.contains).toSet()
            ..add(LeaderboardFrameType.classic.name);
      unlockedLeaderboardFrames.assignAll(sanitizedFrames);
      if (!setEquals(sanitizedFrames, lbFramesList.toSet())) {
        _prefs.setStringList(
          _keyLeaderboardFrames,
          unlockedLeaderboardFrames.toList(),
        );
      }
    } else {
      unlockedLeaderboardFrames.assignAll([LeaderboardFrameType.classic.name]);
    }
    final savedFrame = _prefs.getString(_keyEquippedLeaderboardFrame);
    equippedLeaderboardFrame.value =
        (savedFrame != null && unlockedLeaderboardFrames.contains(savedFrame))
            ? savedFrame
            : LeaderboardFrameType.classic.name;
    if (savedFrame != null && savedFrame != equippedLeaderboardFrame.value) {
      _prefs.setString(
        _keyEquippedLeaderboardFrame,
        equippedLeaderboardFrame.value,
      );
    }

    final validBadgeNames =
        LeaderboardBadgeType.values.map((e) => e.name).toSet();
    final lbBadgesList = _prefs.getStringList(_keyLeaderboardBadges);
    if (lbBadgesList != null && lbBadgesList.isNotEmpty) {
      final sanitizedBadges =
          lbBadgesList.where(validBadgeNames.contains).toSet()
            ..add(LeaderboardBadgeType.none.name);
      unlockedLeaderboardBadges.assignAll(sanitizedBadges);
      if (!setEquals(sanitizedBadges, lbBadgesList.toSet())) {
        _prefs.setStringList(
          _keyLeaderboardBadges,
          unlockedLeaderboardBadges.toList(),
        );
      }
    } else {
      unlockedLeaderboardBadges.assignAll([LeaderboardBadgeType.none.name]);
    }
    final savedBadge = _prefs.getString(_keyEquippedLeaderboardBadge);
    equippedLeaderboardBadge.value =
        (savedBadge != null && unlockedLeaderboardBadges.contains(savedBadge))
            ? savedBadge
            : LeaderboardBadgeType.none.name;
    if (savedBadge != null && savedBadge != equippedLeaderboardBadge.value) {
      _prefs.setString(
        _keyEquippedLeaderboardBadge,
        equippedLeaderboardBadge.value,
      );
    }

    // Load audio, vibration & accessibility settings
    soundEnabled.value = _prefs.getBool(_keySound) ?? true;
    musicEnabled.value = _prefs.getBool(_keyMusic) ?? true;
    vibrationEnabled.value = _prefs.getBool(_keyVibration) ?? true;
    final validAppBgNames =
        AppBackgroundThemeType.values.map((e) => e.name).toSet();
    final savedAppBg = _prefs.getString(_keyAppBackgroundTheme);
    appBackgroundTheme.value =
        (savedAppBg != null && validAppBgNames.contains(savedAppBg))
            ? savedAppBg
            : AppBackgroundThemeType.deepOcean.name;

    // Load daily reward & streak
    dailyStreak.value = _prefs.getInt(_keyDailyStreak) ?? 0;
    lastDailyClaimDate.value = _prefs.getString(_keyDailyLastClaim) ?? '';

    // Load user photo & email
    userPhotoUrl.value = _prefs.getString(_keyUserPhotoUrl) ?? '';
    userEmail.value = _prefs.getString(_keyUserEmail) ?? '';
    userCountryFlag.value = getOrCreateCountryFlag();

    // Migrate legacy one-time promo flag to local 2-day repeating timestamp
    if ((_prefs.getInt(_keyGooglePromoLastShownMs) ?? 0) <= 0 &&
        (_prefs.getBool(_keyGooglePromoShown) ?? false)) {
      _prefs.setInt(
        _keyGooglePromoLastShownMs,
        DateTime.now().millisecondsSinceEpoch,
      );
    }
  }

  // --- User Profile & Identification ---

  final RxString userAvatarEmoji = '🎮'.obs;
  final RxString userPhotoUrl = ''.obs;
  final RxString userEmail = ''.obs;
  final RxString userCountryFlag = '🌍'.obs;

  /// Detects the user's country code from the device platform dispatcher
  /// and converts it to a country flag emoji (e.g., 'IN' -> '🇮🇳', 'US' -> '🇺🇸').
  String detectDeviceCountryFlag() {
    try {
      final locale = ui.PlatformDispatcher.instance.locale;
      final countryCode = locale.countryCode?.toUpperCase();
      if (countryCode != null && countryCode.length == 2) {
        final firstChar = String.fromCharCode(0x1F1E6 + (countryCode.codeUnitAt(0) - 65));
        final secondChar = String.fromCharCode(0x1F1E6 + (countryCode.codeUnitAt(1) - 65));
        return '$firstChar$secondChar';
      }
    } catch (e) {
      debugPrint('StorageService: detectDeviceCountryFlag error: $e');
    }
    return '🌍';
  }

  String getOrCreateCountryFlag() {
    String? flag = _prefs.getString(_keyCountryFlag);
    if (flag == null || flag.isEmpty || flag == '🇮🇳' && _prefs.getString(_keyCountryFlag) == null) {
      flag = detectDeviceCountryFlag();
      _prefs.setString(_keyCountryFlag, flag);
    }
    userCountryFlag.value = flag;
    return flag;
  }

  Future<void> setUserCountryFlag(String flag) async {
    if (flag.isEmpty || userCountryFlag.value == flag) return;
    userCountryFlag.value = flag;
    await _prefs.setString(_keyCountryFlag, flag);
    onDataChanged?.call();
  }

  int getLastLeaderboardRank() {
    return _prefs.getInt(_keyLastRank) ?? 0;
  }

  Future<void> setLastLeaderboardRank(int rank) async {
    await _prefs.setInt(_keyLastRank, rank);
  }

  int getNextNotificationIndex(int totalCount) {
    if (totalCount <= 0) return 0;
    final current = _prefs.getInt(_keyNotificationIndex) ?? 0;
    final next = (current + 1) % totalCount;
    _prefs.setInt(_keyNotificationIndex, next);
    return current % totalCount;
  }

  String getOrCreateUserId() {
    String? id = _prefs.getString(_keyUserId);
    if (id == null || id.isEmpty) {
      id = 'user_${DateTime.now().millisecondsSinceEpoch}';
      _prefs.setString(_keyUserId, id);
    }
    return id;
  }

  String getOrCreateUserName() {
    String? name = _prefs.getString(_keyUserName);
    if (name == null || name.isEmpty) {
      final rand = (DateTime.now().millisecondsSinceEpoch % 8999) + 1000;
      name = 'Player_$rand';
      _prefs.setString(_keyUserName, name);
    }
    return name;
  }

  String getOrCreateUserAvatar() {
    String? emoji = _prefs.getString(_keyUserAvatar);
    if (emoji == null || emoji.isEmpty) {
      emoji = '🎮';
      _prefs.setString(_keyUserAvatar, emoji);
    }
    userAvatarEmoji.value = emoji;
    return emoji;
  }

  Future<void> setUserName(String newName, {bool notifyCloud = true}) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || _prefs.getString(_keyUserName) == trimmed) return;
    await _prefs.setString(_keyUserName, trimmed);
    if (notifyCloud) {
      onDataChanged?.call();
    }
  }

  Future<void> setUserPhotoUrl(String url, {bool notifyCloud = true}) async {
    if (userPhotoUrl.value == url) return;
    userPhotoUrl.value = url;
    await _prefs.setString(_keyUserPhotoUrl, url);
    if (notifyCloud) {
      onDataChanged?.call();
    }
  }

  Future<void> setUserAvatar(String emoji) async {
    if (userAvatarEmoji.value == emoji) return;
    userAvatarEmoji.value = emoji;
    await _prefs.setString(_keyUserAvatar, emoji);
  }

  Future<void> setUserEmail(String email) async {
    if (userEmail.value == email) return;
    userEmail.value = email;
    await _prefs.setString(_keyUserEmail, email);
  }

  /// Backward compatible wrapper calling [mergeAndRestoreFromCloudMap]
  Future<void> restoreFromCloudMap(Map<String, dynamic> data) async {
    await mergeAndRestoreFromCloudMap(data);
  }

  /// Smartly merges cloud data with local progress without data loss.
  /// - If local is a fresh/unplayed session (level 1, 0 completions),
  ///   it fully restores the cloud account (coins, level, stars, cosmetics, streaks).
  /// - If local has progress, it keeps highest level, highest coins, union of skins,
  ///   and highest star ratings.
  Future<void> mergeAndRestoreFromCloudMap(Map<String, dynamic> data) async {
    final bool isLocalFresh = completedCount.value == 0 &&
        unlockedLevel.value <= 1 &&
        levelStars.isEmpty;

    // 1. Coins
    if (data.containsKey('coins') && data['coins'] is int) {
      final cloudCoins = data['coins'] as int;
      if (isLocalFresh || cloudCoins > coins.value) {
        coins.value = cloudCoins;
        await _prefs.setInt(_keyCoins, coins.value);
      }
    }

    // 2. Unlocked Level & Current Level
    if (data.containsKey('unlockedLevel') && data['unlockedLevel'] is int) {
      final cloudLevel = data['unlockedLevel'] as int;
      if (isLocalFresh || cloudLevel > unlockedLevel.value) {
        unlockedLevel.value = cloudLevel;
        currentLevel.value = cloudLevel;
        await _prefs.setInt(_keyUnlockedLevel, unlockedLevel.value);
        await _prefs.setInt(_keyCurrentLevel, currentLevel.value);
      }
    }

    // 3. Tutorial Completed: if level > 1 or completedCount > 0, tutorial is completed!
    if (unlockedLevel.value > 1 || completedCount.value > 0) {
      tutorialCompleted.value = true;
      await _prefs.setBool(_keyTutorialCompleted, true);
    }

    // 5. Level Stars: merge map preserving the highest star per level
    if (data.containsKey('levelStars') && data['levelStars'] is Map) {
      try {
        final Map rawMap = data['levelStars'] as Map;
        final Map<int, int> mergedStars = Map<int, int>.from(levelStars);
        rawMap.forEach((k, v) {
          final lvl = int.tryParse(k.toString());
          final star = v is int ? v : int.tryParse(v.toString());
          if (lvl != null && star != null) {
            final existing = mergedStars[lvl] ?? 0;
            if (isLocalFresh || star > existing) {
              mergedStars[lvl] = star;
            }
          }
        });
        levelStars.assignAll(mergedStars);
        await _prefs.setString(
          _keyLevelStars,
          jsonEncode(levelStars.map((k, v) => MapEntry(k.toString(), v))),
        );
      } catch (_) {}
    }

    // 6. Unlocked Bottle Skins: Set union (filtered to active catalog)
    final validSkinNames = BottleSkinType.values.map((e) => e.name).toSet();
    if (data.containsKey('unlockedBottleSkins') && data['unlockedBottleSkins'] is List) {
      final cloudSkins = (data['unlockedBottleSkins'] as List)
          .map((e) => e.toString())
          .where(validSkinNames.contains);
      final mergedSkins = Set<String>.from(
        unlockedBottleSkins.where(validSkinNames.contains),
      )
        ..add(BottleSkinType.glass.name)
        ..addAll(cloudSkins);
      unlockedBottleSkins.assignAll(mergedSkins);
      await _prefs.setStringList(_keyBottleSkins, unlockedBottleSkins.toList());
    }

    // 7. Equipped Skin
    if (data.containsKey('equippedBottleSkin') && data['equippedBottleSkin'] is String) {
      final cloudEquipped = data['equippedBottleSkin'] as String;
      if (cloudEquipped.isNotEmpty &&
          validSkinNames.contains(cloudEquipped) &&
          unlockedBottleSkins.contains(cloudEquipped)) {
        if (isLocalFresh || equippedBottleSkin.value == 'glass') {
          equippedBottleSkin.value = cloudEquipped;
          await _prefs.setString(_keyEquippedBottle, cloudEquipped);
        }
      }
    }

    // 7b. Unlocked & Equipped Bottle Shapes
    final validShapeNames = BottleShapeType.values.map((e) => e.name).toSet();
    if (data.containsKey('unlockedBottleShapes') && data['unlockedBottleShapes'] is List) {
      final cloudShapes = (data['unlockedBottleShapes'] as List)
          .map((e) => e.toString())
          .where(validShapeNames.contains);
      final mergedShapes = Set<String>.from(
        unlockedBottleShapes.where(validShapeNames.contains),
      )
        ..add(BottleShapeType.classic.name)
        ..addAll(cloudShapes);
      unlockedBottleShapes.assignAll(mergedShapes);
      await _prefs.setStringList(_keyBottleShapes, unlockedBottleShapes.toList());
    }
    if (data.containsKey('equippedBottleShape') && data['equippedBottleShape'] is String) {
      final cloudShape = data['equippedBottleShape'] as String;
      if (cloudShape.isNotEmpty &&
          validShapeNames.contains(cloudShape) &&
          unlockedBottleShapes.contains(cloudShape)) {
        if (isLocalFresh ||
            equippedBottleShape.value == BottleShapeType.classic.name) {
          equippedBottleShape.value = cloudShape;
          await _prefs.setString(_keyEquippedBottleShape, cloudShape);
        }
      }
    }

    // 8. Unlocked Backgrounds: Set union (filtered to active themes)
    final validBgNames = BackgroundThemeType.values.map((e) => e.name).toSet();
    if (data.containsKey('unlockedBackgrounds') && data['unlockedBackgrounds'] is List) {
      final cloudBgs = (data['unlockedBackgrounds'] as List)
          .map((e) => e.toString())
          .where(validBgNames.contains);
      final mergedBgs = Set<String>.from(
        unlockedBackgrounds.where(validBgNames.contains),
      )
        ..add(BackgroundThemeType.classic.name)
        ..addAll(cloudBgs);
      unlockedBackgrounds.assignAll(mergedBgs);
      await _prefs.setStringList(_keyBackgrounds, unlockedBackgrounds.toList());
    }

    // 9. Equipped Background
    if (data.containsKey('equippedBackground') && data['equippedBackground'] is String) {
      final cloudBg = data['equippedBackground'] as String;
      if (cloudBg.isNotEmpty &&
          validBgNames.contains(cloudBg) &&
          unlockedBackgrounds.contains(cloudBg)) {
        if (isLocalFresh ||
            equippedBackground.value == BackgroundThemeType.classic.name) {
          equippedBackground.value = cloudBg;
          await _prefs.setString(_keyEquippedBackground, cloudBg);
        }
      }
    }

    // 9b. Unlocked & Equipped Pour/Victory Effects
    final validEffectNames = EffectStyleType.values.map((e) => e.name).toSet();
    if (data.containsKey('unlockedEffectStyles') && data['unlockedEffectStyles'] is List) {
      final cloudEffects = (data['unlockedEffectStyles'] as List)
          .map((e) => e.toString())
          .where(validEffectNames.contains);
      final mergedEffects = Set<String>.from(
        unlockedEffectStyles.where(validEffectNames.contains),
      )
        ..add(EffectStyleType.classic.name)
        ..addAll(cloudEffects);
      unlockedEffectStyles.assignAll(mergedEffects);
      await _prefs.setStringList(_keyEffectStyles, unlockedEffectStyles.toList());
    }
    if (data.containsKey('equippedEffectStyle') && data['equippedEffectStyle'] is String) {
      final cloudEffect = data['equippedEffectStyle'] as String;
      if (cloudEffect.isNotEmpty &&
          validEffectNames.contains(cloudEffect) &&
          unlockedEffectStyles.contains(cloudEffect)) {
        if (isLocalFresh || equippedEffectStyle.value == 'classic') {
          equippedEffectStyle.value = cloudEffect;
          await _prefs.setString(_keyEquippedEffect, cloudEffect);
        }
      }
    }

    // 9c. Booster Pack Inventory (always preserve max count so purchased packs are never lost)
    if (data.containsKey('hintPackCount') && data['hintPackCount'] is int) {
      final cloudHints = data['hintPackCount'] as int;
      if (cloudHints > hintPackCount.value) {
        hintPackCount.value = cloudHints;
        await _prefs.setInt(_keyHintPackCount, cloudHints);
      }
    }
    if (data.containsKey('extraBottlePackCount') && data['extraBottlePackCount'] is int) {
      final cloudBottles = data['extraBottlePackCount'] as int;
      if (cloudBottles > extraBottlePackCount.value) {
        extraBottlePackCount.value = cloudBottles;
        await _prefs.setInt(_keyExtraBottlePackCount, cloudBottles);
      }
    }
    if (data.containsKey('revealPackCount') && data['revealPackCount'] is int) {
      final cloudReveals = data['revealPackCount'] as int;
      if (cloudReveals > revealPackCount.value) {
        revealPackCount.value = cloudReveals;
        await _prefs.setInt(_keyRevealPackCount, cloudReveals);
      }
    }
    if (data.containsKey('streakFreezeCount') && data['streakFreezeCount'] is int) {
      final cloudFreezes = data['streakFreezeCount'] as int;
      if (cloudFreezes > streakFreezeCount.value) {
        streakFreezeCount.value = cloudFreezes;
        await _prefs.setInt(_keyStreakFreezeCount, cloudFreezes);
      }
    }

    // 9d. Leaderboard Frames & Badges (filtered to active catalog)
    final validFrameNames =
        LeaderboardFrameType.values.map((e) => e.name).toSet();
    if (data.containsKey('unlockedLeaderboardFrames') && data['unlockedLeaderboardFrames'] is List) {
      final cloudFrames = (data['unlockedLeaderboardFrames'] as List)
          .map((e) => e.toString())
          .where(validFrameNames.contains);
      unlockedLeaderboardFrames.assignAll(
        Set<String>.from(unlockedLeaderboardFrames.where(validFrameNames.contains))
          ..add(LeaderboardFrameType.classic.name)
          ..addAll(cloudFrames),
      );
      await _prefs.setStringList(_keyLeaderboardFrames, unlockedLeaderboardFrames.toList());
    }
    if (data.containsKey('equippedLeaderboardFrame') && data['equippedLeaderboardFrame'] is String) {
      final cloudFrame = data['equippedLeaderboardFrame'] as String;
      if (cloudFrame.isNotEmpty &&
          validFrameNames.contains(cloudFrame) &&
          unlockedLeaderboardFrames.contains(cloudFrame)) {
        if (isLocalFresh || equippedLeaderboardFrame.value == 'classic') {
          equippedLeaderboardFrame.value = cloudFrame;
          await _prefs.setString(_keyEquippedLeaderboardFrame, cloudFrame);
        }
      }
    }
    final validBadgeNames =
        LeaderboardBadgeType.values.map((e) => e.name).toSet();
    if (data.containsKey('unlockedLeaderboardBadges') && data['unlockedLeaderboardBadges'] is List) {
      final cloudBadges = (data['unlockedLeaderboardBadges'] as List)
          .map((e) => e.toString())
          .where(validBadgeNames.contains);
      unlockedLeaderboardBadges.assignAll(
        Set<String>.from(unlockedLeaderboardBadges.where(validBadgeNames.contains))
          ..add(LeaderboardBadgeType.none.name)
          ..addAll(cloudBadges),
      );
      await _prefs.setStringList(_keyLeaderboardBadges, unlockedLeaderboardBadges.toList());
    }
    if (data.containsKey('equippedLeaderboardBadge') && data['equippedLeaderboardBadge'] is String) {
      final cloudBadge = data['equippedLeaderboardBadge'] as String;
      if (cloudBadge.isNotEmpty &&
          validBadgeNames.contains(cloudBadge) &&
          unlockedLeaderboardBadges.contains(cloudBadge)) {
        if (isLocalFresh || equippedLeaderboardBadge.value == 'none') {
          equippedLeaderboardBadge.value = cloudBadge;
          await _prefs.setString(_keyEquippedLeaderboardBadge, cloudBadge);
        }
      }
    }

    // 10. User Name, PhotoUrl & CountryFlag (write directly without marking cloud dirty)
    if (data.containsKey('userName') && data['userName'] is String && (data['userName'] as String).isNotEmpty) {
      final cloudName = data['userName'] as String;
      final currentName = getOrCreateUserName();
      if ((isLocalFresh || currentName.startsWith('Player_')) && !cloudName.startsWith('Player_')) {
        await _prefs.setString(_keyUserName, cloudName);
      }
    }
    if (data.containsKey('photoUrl') && data['photoUrl'] is String && (data['photoUrl'] as String).isNotEmpty) {
      final cloudPhoto = data['photoUrl'] as String;
      if (userPhotoUrl.value != cloudPhoto) {
        userPhotoUrl.value = cloudPhoto;
        await _prefs.setString(_keyUserPhotoUrl, cloudPhoto);
      }
    }
    if (data.containsKey('countryFlag') && data['countryFlag'] is String && (data['countryFlag'] as String).isNotEmpty) {
      final cloudFlag = data['countryFlag'] as String;
      if (userCountryFlag.value != cloudFlag) {
        userCountryFlag.value = cloudFlag;
        await _prefs.setString(_keyCountryFlag, cloudFlag);
      }
    }
  }

  int get totalStarsCollected {
    int sum = levelStars.values.fold(0, (acc, s) => acc + s);
    if (sum == 0 && completedCount.value > 0) {
      return completedCount.value * 3;
    }
    return sum;
  }

  /// Distinct completed levels count used for star-mastery percentage.
  int get completedLevelsCount {
    if (levelStars.isNotEmpty) {
      return levelStars.length;
    }
    final earned = totalStarsCollected;
    if (earned <= 0) return 0;
    final byUnlocked = unlockedLevel.value > 1 ? unlockedLevel.value - 1 : 0;
    final byStars = (earned / 3).ceil();
    return byUnlocked > byStars ? byUnlocked : byStars;
  }

  /// Maximum stars possible across all completed levels (3 stars per completed level).
  int get maxStarsForCompletedLevels => completedLevelsCount * 3;

  /// Ratio (0.0..1.0) of earned stars vs maximum possible stars for completed levels.
  double get starCompletionProgress {
    final maxStars = maxStarsForCompletedLevels;
    if (maxStars <= 0) return 0.0;
    return (totalStarsCollected / maxStars).clamp(0.0, 1.0);
  }

  /// Whole percentage (0..100) of earned stars across completed levels.
  int get starCompletionPercentage => (starCompletionProgress * 100).round();

  // --- Economy Methods ---

  Future<void> addCoins(int amount) async {
    if (amount <= 0) return;
    coins.value += amount;
    await _prefs.setInt(_keyCoins, coins.value);
    onDataChanged?.call();
  }

  Future<bool> spendCoins(int amount) async {
    if (amount <= 0) return true;
    if (coins.value < amount) return false;
    coins.value -= amount;
    await _prefs.setInt(_keyCoins, coins.value);
    onDataChanged?.call();
    return true;
  }

  // --- Level Progress ---

  Future<void> completeLevel(int levelId, int stars) async {
    // Update stars (keep highest)
    final existingStars = levelStars[levelId] ?? 0;
    if (stars > existingStars) {
      levelStars[levelId] = stars;
      final encoded = jsonEncode(levelStars.map((k, v) => MapEntry(k.toString(), v)));
      await _prefs.setString(_keyLevelStars, encoded);
    }

    // Increment completed count
    completedCount.value++;
    await _prefs.setInt(_keyCompletedCount, completedCount.value);

    // Unlock next level
    if (levelId >= unlockedLevel.value) {
      unlockedLevel.value = levelId + 1;
      await _prefs.setInt(_keyUnlockedLevel, unlockedLevel.value);
    }

    onDataChanged?.call();
  }

  /// Unlocks the next level when the player skips a stuck level using coins.
  Future<void> unlockNextLevelAfterSkip(int levelId) async {
    if (levelId >= unlockedLevel.value) {
      unlockedLevel.value = levelId + 1;
      await _prefs.setInt(_keyUnlockedLevel, unlockedLevel.value);
    }
    onDataChanged?.call();
  }

  Future<void> setCurrentLevel(int levelId) async {
    currentLevel.value = levelId;
    await _prefs.setInt(_keyCurrentLevel, currentLevel.value);
  }

  int getStarsForLevel(int levelId) {
    return levelStars[levelId] ?? 0;
  }

  bool isLevelUnlocked(int levelId) {
    if (kDebugMode) return true;
    return levelId <= unlockedLevel.value;
  }

  /// The interactive tutorial is only dismissed after the player completes it.
  Future<void> completeTutorial() async {
    tutorialCompleted.value = true;
    await _prefs.setBool(_keyTutorialCompleted, true);
  }

  // --- Cosmetics & Shop ---

  Future<bool> buyAndUnlockBottleSkin(BottleSkinType skin) async {
    if (unlockedBottleSkins.contains(skin.name)) {
      equippedBottleSkin.value = skin.name;
      await _prefs.setString(_keyEquippedBottle, skin.name);
      onDataChanged?.call();
      return true;
    }
    if (coins.value < skin.price) return false;

    unlockedBottleSkins.add(skin.name);
    equippedBottleSkin.value = skin.name;
    await spendCoins(skin.price);
    await _prefs.setStringList(_keyBottleSkins, unlockedBottleSkins.toList());
    await _prefs.setString(_keyEquippedBottle, skin.name);
    onDataChanged?.call();
    return true;
  }

  Future<void> equipBottleSkin(String skinName) async {
    if (unlockedBottleSkins.contains(skinName)) {
      equippedBottleSkin.value = skinName;
      await _prefs.setString(_keyEquippedBottle, skinName);
      onDataChanged?.call();
    }
  }

  Future<bool> buyAndUnlockBottleShape(BottleShapeType shape) async {
    if (unlockedBottleShapes.contains(shape.name)) {
      equippedBottleShape.value = shape.name;
      await _prefs.setString(_keyEquippedBottleShape, shape.name);
      onDataChanged?.call();
      return true;
    }
    if (coins.value < shape.price) return false;

    unlockedBottleShapes.add(shape.name);
    equippedBottleShape.value = shape.name;
    await spendCoins(shape.price);
    await _prefs.setStringList(_keyBottleShapes, unlockedBottleShapes.toList());
    await _prefs.setString(_keyEquippedBottleShape, shape.name);
    onDataChanged?.call();
    return true;
  }

  Future<void> equipBottleShape(String shapeName) async {
    if (unlockedBottleShapes.contains(shapeName)) {
      equippedBottleShape.value = shapeName;
      await _prefs.setString(_keyEquippedBottleShape, shapeName);
      onDataChanged?.call();
    }
  }

  Future<bool> buyAndUnlockBackground(BackgroundThemeType bg) async {
    if (unlockedBackgrounds.contains(bg.name)) {
      equippedBackground.value = bg.name;
      await _prefs.setString(_keyEquippedBackground, bg.name);
      onDataChanged?.call();
      return true;
    }
    if (coins.value < bg.price) return false;

    unlockedBackgrounds.add(bg.name);
    equippedBackground.value = bg.name;
    await spendCoins(bg.price);
    await _prefs.setStringList(_keyBackgrounds, unlockedBackgrounds.toList());
    await _prefs.setString(_keyEquippedBackground, bg.name);
    onDataChanged?.call();
    return true;
  }

  Future<void> equipBackground(String bgName) async {
    if (unlockedBackgrounds.contains(bgName)) {
      equippedBackground.value = bgName;
      await _prefs.setString(_keyEquippedBackground, bgName);
      onDataChanged?.call();
    }
  }

  Future<bool> buyAndUnlockEffectStyle(EffectStyleType effect) async {
    if (unlockedEffectStyles.contains(effect.name)) {
      equippedEffectStyle.value = effect.name;
      await _prefs.setString(_keyEquippedEffect, effect.name);
      onDataChanged?.call();
      return true;
    }
    if (coins.value < effect.price) return false;

    unlockedEffectStyles.add(effect.name);
    equippedEffectStyle.value = effect.name;
    await spendCoins(effect.price);
    await _prefs.setStringList(_keyEffectStyles, unlockedEffectStyles.toList());
    await _prefs.setString(_keyEquippedEffect, effect.name);
    onDataChanged?.call();
    return true;
  }

  Future<void> equipEffectStyle(String effectName) async {
    if (unlockedEffectStyles.contains(effectName)) {
      equippedEffectStyle.value = effectName;
      await _prefs.setString(_keyEquippedEffect, effectName);
      onDataChanged?.call();
    }
  }

  // --- Booster Pack Inventory ---

  Future<bool> buyBoosterPack(BoosterPackType pack) async {
    if (!await spendCoins(pack.price)) {
      return false;
    }
    await _grantBoosterPack(pack);
    return true;
  }

  Future<void> _grantBoosterPack(BoosterPackType pack) async {
    switch (pack.category) {
      case BoosterCategory.hint:
        hintPackCount.value += pack.quantity;
        await _prefs.setInt(_keyHintPackCount, hintPackCount.value);
        break;
      case BoosterCategory.extraBottle:
        extraBottlePackCount.value += pack.quantity;
        await _prefs.setInt(_keyExtraBottlePackCount, extraBottlePackCount.value);
        break;
      case BoosterCategory.revealHidden:
        revealPackCount.value += pack.quantity;
        await _prefs.setInt(_keyRevealPackCount, revealPackCount.value);
        break;
      case BoosterCategory.bundle:
        hintPackCount.value += 5;
        extraBottlePackCount.value += 3;
        revealPackCount.value += 3;
        await _prefs.setInt(_keyHintPackCount, hintPackCount.value);
        await _prefs.setInt(_keyExtraBottlePackCount, extraBottlePackCount.value);
        await _prefs.setInt(_keyRevealPackCount, revealPackCount.value);
        break;
    }

    onDataChanged?.call();
  }

  Future<bool> consumeHintPack() async {
    if (hintPackCount.value <= 0) return false;
    hintPackCount.value--;
    await _prefs.setInt(_keyHintPackCount, hintPackCount.value);
    onDataChanged?.call();
    return true;
  }

  Future<bool> consumeExtraBottlePack() async {
    if (extraBottlePackCount.value <= 0) return false;
    extraBottlePackCount.value--;
    await _prefs.setInt(_keyExtraBottlePackCount, extraBottlePackCount.value);
    onDataChanged?.call();
    return true;
  }

  Future<bool> consumeRevealPack() async {
    if (revealPackCount.value <= 0) return false;
    revealPackCount.value--;
    await _prefs.setInt(_keyRevealPackCount, revealPackCount.value);
    onDataChanged?.call();
    return true;
  }

  // --- Settings ---

  Future<void> setSoundEnabled(bool enabled) async {
    soundEnabled.value = enabled;
    await _prefs.setBool(_keySound, enabled);
  }

  Future<void> setMusicEnabled(bool enabled) async {
    musicEnabled.value = enabled;
    await _prefs.setBool(_keyMusic, enabled);
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    vibrationEnabled.value = enabled;
    await _prefs.setBool(_keyVibration, enabled);
  }

  Future<void> setAppBackgroundTheme(AppBackgroundThemeType theme) async {
    appBackgroundTheme.value = theme.name;
    await _prefs.setString(_keyAppBackgroundTheme, theme.name);
  }

  // --- Daily Reward & Streak System ---

  String get _todayDateString {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String get _yesterdayDateString {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
  }

  bool isDailyRewardClaimable() {
    final lastClaim = lastDailyClaimDate.value;
    final today = _todayDateString;
    return lastClaim != today;
  }

  bool isStreakBroken() {
    final lastClaim = lastDailyClaimDate.value;
    if (lastClaim.isEmpty) return false;
    final today = _todayDateString;
    final yesterday = _yesterdayDateString;
    return lastClaim != today && lastClaim != yesterday;
  }

  Future<int> claimDailyReward() async {
    if (!isDailyRewardClaimable()) return 0;

    final today = _todayDateString;
    final yesterday = _yesterdayDateString;

    if (lastDailyClaimDate.value == yesterday) {
      dailyStreak.value += 1;
    } else if (isStreakBroken() && streakFreezeCount.value > 0) {
      // Auto-consume 1 Streak Freeze to preserve streak progression
      streakFreezeCount.value--;
      await _prefs.setInt(_keyStreakFreezeCount, streakFreezeCount.value);
      dailyStreak.value += 1;
    } else {
      // Streak broken or brand new
      dailyStreak.value = 1;
    }

    // Determine current day in 7-day cycle (0 to 6)
    final cycleDay = (dailyStreak.value - 1) % 7;
    final rewardCoins = AppConstants.dailyRewards[cycleDay];

    await addCoins(rewardCoins);
    lastDailyClaimDate.value = today;
    await _prefs.setString(_keyDailyLastClaim, today);
    await _prefs.setInt(_keyDailyStreak, dailyStreak.value);

    return rewardCoins;
  }

  /// Purchases a Streak Freeze item using coins to guard against a missed day.
  Future<bool> buyStreakFreeze() async {
    if (!await spendCoins(AppConstants.streakRepairCoinCost)) {
      return false;
    }
    streakFreezeCount.value++;
    await _prefs.setInt(_keyStreakFreezeCount, streakFreezeCount.value);
    onDataChanged?.call();
    return true;
  }

  /// Repairs a broken daily streak using coins so today's claim continues the streak.
  Future<bool> restoreBrokenStreakWithCoins() async {
    if (!isStreakBroken()) return false;
    if (!await spendCoins(AppConstants.streakRepairCoinCost)) {
      return false;
    }
    final yesterday = _yesterdayDateString;
    lastDailyClaimDate.value = yesterday;
    await _prefs.setString(_keyDailyLastClaim, yesterday);
    onDataChanged?.call();
    return true;
  }

  /// Repairs a broken daily streak without spending coins (e.g. after watching a Rewarded Ad
  /// or consuming a Streak Freeze).
  Future<bool> restoreBrokenStreakFree({bool consumeFreezeIfAvailable = false}) async {
    if (!isStreakBroken()) return false;
    if (consumeFreezeIfAvailable) {
      if (streakFreezeCount.value <= 0) return false;
      streakFreezeCount.value--;
      await _prefs.setInt(_keyStreakFreezeCount, streakFreezeCount.value);
    }
    final yesterday = _yesterdayDateString;
    lastDailyClaimDate.value = yesterday;
    await _prefs.setString(_keyDailyLastClaim, yesterday);
    onDataChanged?.call();
    return true;
  }

  Future<void> resetDailyStreak() async {
    dailyStreak.value = 0;
    lastDailyClaimDate.value = '';
    await _prefs.setInt(_keyDailyStreak, 0);
    await _prefs.setString(_keyDailyLastClaim, '');
  }

  // --- Leaderboard Profile Frames & Badges ---

  Future<bool> buyAndUnlockLeaderboardFrame(LeaderboardFrameType frame) async {
    if (unlockedLeaderboardFrames.contains(frame.name)) {
      equippedLeaderboardFrame.value = frame.name;
      await _prefs.setString(_keyEquippedLeaderboardFrame, frame.name);
      onDataChanged?.call();
      return true;
    }
    if (coins.value < frame.price) return false;

    unlockedLeaderboardFrames.add(frame.name);
    equippedLeaderboardFrame.value = frame.name;
    await spendCoins(frame.price);
    await _prefs.setStringList(_keyLeaderboardFrames, unlockedLeaderboardFrames.toList());
    await _prefs.setString(_keyEquippedLeaderboardFrame, frame.name);
    onDataChanged?.call();
    return true;
  }

  Future<void> equipLeaderboardFrame(String frameName) async {
    if (unlockedLeaderboardFrames.contains(frameName)) {
      equippedLeaderboardFrame.value = frameName;
      await _prefs.setString(_keyEquippedLeaderboardFrame, frameName);
      onDataChanged?.call();
    }
  }

  Future<bool> buyAndUnlockLeaderboardBadge(LeaderboardBadgeType badge) async {
    if (unlockedLeaderboardBadges.contains(badge.name)) {
      equippedLeaderboardBadge.value = badge.name;
      await _prefs.setString(_keyEquippedLeaderboardBadge, badge.name);
      onDataChanged?.call();
      return true;
    }
    if (coins.value < badge.price) return false;

    unlockedLeaderboardBadges.add(badge.name);
    equippedLeaderboardBadge.value = badge.name;
    await spendCoins(badge.price);
    await _prefs.setStringList(_keyLeaderboardBadges, unlockedLeaderboardBadges.toList());
    await _prefs.setString(_keyEquippedLeaderboardBadge, badge.name);
    onDataChanged?.call();
    return true;
  }

  Future<void> equipLeaderboardBadge(String badgeName) async {
    if (unlockedLeaderboardBadges.contains(badgeName)) {
      equippedLeaderboardBadge.value = badgeName;
      await _prefs.setString(_keyEquippedLeaderboardBadge, badgeName);
      onDataChanged?.call();
    }
  }

  // --- Google Onboarding / Promo Dialog (Local-Only 2-Day Repeat) ---

  bool hasGooglePromoBeenShown() {
    return getGooglePromoLastShownMs() > 0 ||
        (_prefs.getBool(_keyGooglePromoShown) ?? false);
  }

  int getGooglePromoLastShownMs() {
    return _prefs.getInt(_keyGooglePromoLastShownMs) ?? 0;
  }

  /// Returns true on first Home visit or every [AppConstants.googlePromoRepeatDays]
  /// days while the player is still signed out of Google. Strictly local-only.
  bool shouldShowGooglePromo({required bool isLoggedIn, DateTime? now}) {
    if (isLoggedIn) return false;
    final lastMs = getGooglePromoLastShownMs();
    if (lastMs <= 0) {
      return !(_prefs.getBool(_keyGooglePromoShown) ?? false);
    }
    final current = now ?? DateTime.now();
    final lastShown = DateTime.fromMillisecondsSinceEpoch(lastMs);
    return current.difference(lastShown) >=
        const Duration(days: AppConstants.googlePromoRepeatDays);
  }

  Future<void> setGooglePromoShown({DateTime? now}) async {
    final ms = (now ?? DateTime.now()).millisecondsSinceEpoch;
    await _prefs.setBool(_keyGooglePromoShown, true);
    await _prefs.setInt(_keyGooglePromoLastShownMs, ms);
  }

  // --- First-Time Two-Finger Zoom Hint Flag (Local Storage Only) ---

  bool hasZoomHintBeenShown() {
    return _prefs.getBool(_keyZoomHintShown) ?? false;
  }

  Future<void> setZoomHintShown() async {
    await _prefs.setBool(_keyZoomHintShown, true);
  }

  // --- In-App Review Prompt Cooldown & Milestone Tracking ---

  int getReviewPromptCount() {
    return _prefs.getInt(_keyReviewPromptCount) ?? 0;
  }

  int getLastReviewPromptMs() {
    return _prefs.getInt(_keyLastReviewPromptMs) ?? 0;
  }

  List<int> getReviewPromptedLevels() {
    final raw = _prefs.getStringList(_keyReviewPromptedLevels) ?? const [];
    return raw.map(int.tryParse).whereType<int>().toList();
  }

  bool shouldRequestInAppReview({
    required int levelId,
    required int stars,
    bool isTutorial = false,
    DateTime? now,
  }) {
    if (isTutorial || stars < 3) return false;
    if (!AppConstants.reviewMilestoneLevels.contains(levelId)) return false;
    if (getReviewPromptedLevels().contains(levelId)) return false;
    if (getReviewPromptCount() >= AppConstants.maxAutoReviewPrompts) return false;

    final lastMs = getLastReviewPromptMs();
    if (lastMs > 0) {
      final current = now ?? DateTime.now();
      final lastDate = DateTime.fromMillisecondsSinceEpoch(lastMs);
      if (current.difference(lastDate).inDays < AppConstants.reviewCooldownDays) {
        return false;
      }
    }
    return true;
  }

  Future<void> markInAppReviewRequested(int levelId, {DateTime? now}) async {
    final current = now ?? DateTime.now();
    await _prefs.setInt(_keyLastReviewPromptMs, current.millisecondsSinceEpoch);
    await _prefs.setInt(_keyReviewPromptCount, getReviewPromptCount() + 1);

    final prompted = getReviewPromptedLevels();
    if (!prompted.contains(levelId)) {
      prompted.add(levelId);
      await _prefs.setStringList(
        _keyReviewPromptedLevels,
        prompted.map((e) => e.toString()).toList(),
      );
    }
  }

  // --- Cached Real Firebase Leaderboard (Offline Support) ---

  /// Persists real Firebase leaderboard players in SharedPreferences so rank
  /// changes and offline leaderboard rendering work without hitting Firestore.
  Future<void> saveCachedLeaderboard(List<LeaderboardUser> users) async {
    if (users.isEmpty) return;
    final serialized = users
        .map((u) => {
              'name': u.name,
              'photoUrl': u.photoUrl,
              'avatarEmoji': u.avatarEmoji,
              'countryFlag': u.countryFlag,
              'stars': u.stars,
              'level': u.level,
              'completedLevels': u.completedLevels,
              'isCurrentUser': u.isCurrentUser,
              'frameType': u.frameType,
              'badgeType': u.badgeType,
            })
        .toList();
    await _prefs.setString(_keyCachedLeaderboard, jsonEncode(serialized));
  }

  /// Builds a sorted leaderboard from the locally cached real Firebase users,
  /// updating the current user's live star/level count.
  /// Returns an empty list if no real Firebase leaderboard has been cached yet.
  List<LeaderboardUser> getCachedLeaderboard({
    int? overrideUserStars,
    int? overrideUserLevel,
  }) {
    final raw = _prefs.getString(_keyCachedLeaderboard);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List || decoded.isEmpty) return [];

      final others = <LeaderboardUser>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final isMe = item['isCurrentUser'] == true;
        if (isMe) continue;
        others.add(
          LeaderboardUser(
            rank: 0,
            name: (item['name'] as String?) ?? 'Player',
            photoUrl: (item['photoUrl'] as String?) ?? '',
            avatarEmoji: (item['avatarEmoji'] as String?) ?? '🎮',
            countryFlag: (item['countryFlag'] as String?) ?? '🌍',
            stars: (item['stars'] as int?) ?? 0,
            level: (item['level'] as int?) ?? 1,
            completedLevels: item['completedLevels'] as int?,
            isCurrentUser: false,
            frameType: (item['frameType'] as String?) ?? 'classic',
            badgeType: (item['badgeType'] as String?) ?? 'none',
          ),
        );
      }

      if (others.isEmpty) return [];

      final myStars = overrideUserStars ?? totalStarsCollected;
      final myLevel = overrideUserLevel ?? unlockedLevel.value;
      final myName = getOrCreateUserName();
      final myPhoto = userPhotoUrl.value;
      final myAvatar = getOrCreateUserAvatar();
      final myFlag = getOrCreateCountryFlag();

      final entries = <LeaderboardUser>[
        ...others,
        LeaderboardUser(
          rank: 0,
          name: '$myName (You)',
          photoUrl: myPhoto,
          avatarEmoji: myAvatar,
          countryFlag: myFlag,
          stars: myStars,
          level: myLevel,
          completedLevels: completedLevelsCount,
          isCurrentUser: true,
          frameType: equippedLeaderboardFrame.value,
          badgeType: equippedLeaderboardBadge.value,
        ),
      ];

      entries.sort((a, b) {
        final cmp = b.stars.compareTo(a.stars);
        if (cmp != 0) return cmp;
        // On exact tie, keep existing real user ahead so player must pass (> stars) to overtake
        if (a.isCurrentUser != b.isCurrentUser) {
          return a.isCurrentUser ? 1 : -1;
        }
        return a.name.compareTo(b.name);
      });

      for (var i = 0; i < entries.length; i++) {
        final u = entries[i];
        entries[i] = LeaderboardUser(
          rank: i + 1,
          name: u.name,
          photoUrl: u.photoUrl,
          avatarEmoji: u.avatarEmoji,
          countryFlag: u.countryFlag,
          stars: u.stars,
          level: u.level,
          completedLevels: u.completedLevels,
          isCurrentUser: u.isCurrentUser,
          frameType: u.frameType,
          badgeType: u.badgeType,
        );
      }

      return entries;
    } catch (_) {
      return [];
    }
  }

  // --- Force Update Cache (Strict Offline Lock / Case 2) ---

  int get forceUpdateMinBuild => _prefs.getInt(_keyForceUpdateMinBuild) ?? 0;

  bool get forceUpdateEnabled => _prefs.getBool(_keyForceUpdateEnabled) ?? false;

  String get forceUpdateMessage => _prefs.getString(_keyForceUpdateMessage) ?? '';

  String get forceUpdateStoreUrl => _prefs.getString(_keyForceUpdateStoreUrl) ?? '';

  Future<void> saveForceUpdateConfig({
    required int minBuildNumber,
    required bool enabled,
    required String message,
    required String storeUrl,
  }) async {
    await _prefs.setInt(_keyForceUpdateMinBuild, minBuildNumber);
    await _prefs.setBool(_keyForceUpdateEnabled, enabled);
    await _prefs.setString(_keyForceUpdateMessage, message);
    await _prefs.setString(_keyForceUpdateStoreUrl, storeUrl);
  }

  // --- Reset Progress ---

  String getLastSignedInUid() {
    return _prefs.getString(_keyLastSignedInUid) ?? '';
  }

  Future<void> setLastSignedInUid(String uid) async {
    if (uid.isEmpty) {
      await _prefs.remove(_keyLastSignedInUid);
    } else {
      await _prefs.setString(_keyLastSignedInUid, uid);
    }
  }

  /// Clears account-specific progress when signing out or switching Google accounts,
  /// while preserving local device settings (audio, vibration, tutorial, promo flag).
  Future<void> resetGameProgressForSignOut() async {
    await _prefs.remove(_keyCoins);
    await _prefs.remove(_keyUnlockedLevel);
    await _prefs.remove(_keyCurrentLevel);
    await _prefs.remove(_keyLevelStars);
    await _prefs.remove(_keyCompletedCount);
    await _prefs.remove(_keyBottleSkins);
    await _prefs.remove(_keyEquippedBottle);
    await _prefs.remove(_keyBottleShapes);
    await _prefs.remove(_keyEquippedBottleShape);
    await _prefs.remove(_keyBackgrounds);
    await _prefs.remove(_keyEquippedBackground);
    await _prefs.remove(_keyEffectStyles);
    await _prefs.remove(_keyEquippedEffect);
    await _prefs.remove(_keyHintPackCount);
    await _prefs.remove(_keyExtraBottlePackCount);
    await _prefs.remove(_keyRevealPackCount);
    await _prefs.remove(_keyStreakFreezeCount);
    await _prefs.remove(_keyLeaderboardFrames);
    await _prefs.remove(_keyEquippedLeaderboardFrame);
    await _prefs.remove(_keyLeaderboardBadges);
    await _prefs.remove(_keyEquippedLeaderboardBadge);
    await _prefs.remove(_keyDailyLastClaim);
    await _prefs.remove(_keyDailyStreak);
    await _prefs.remove(_keyUserId);
    await _prefs.remove(_keyUserName);
    await _prefs.remove(_keyUserPhotoUrl);
    await _prefs.remove(_keyUserAvatar);
    await _prefs.remove(_keyUserEmail);
    await _prefs.remove(_keyLastRank);
    await _prefs.remove(_keyLastSignedInUid);
    await _prefs.remove(_keyCachedLeaderboard);

    coins.value = 100;
    unlockedLevel.value = 1;
    currentLevel.value = 1;
    completedCount.value = 0;
    levelStars.clear();
    unlockedBottleSkins.assignAll(['glass']);
    equippedBottleSkin.value = 'glass';
    unlockedBottleShapes.assignAll([BottleShapeType.classic.name]);
    equippedBottleShape.value = BottleShapeType.classic.name;
    unlockedBackgrounds.assignAll(['classic']);
    equippedBackground.value = 'classic';
    unlockedEffectStyles.assignAll(['classic']);
    equippedEffectStyle.value = 'classic';
    hintPackCount.value = 0;
    extraBottlePackCount.value = 0;
    revealPackCount.value = 0;
    streakFreezeCount.value = 0;
    unlockedLeaderboardFrames.assignAll(['classic']);
    equippedLeaderboardFrame.value = 'classic';
    unlockedLeaderboardBadges.assignAll(['none']);
    equippedLeaderboardBadge.value = 'none';
    dailyStreak.value = 0;
    lastDailyClaimDate.value = '';
    userEmail.value = '';
    userPhotoUrl.value = '';
    userAvatarEmoji.value = '🎮';
    if (_isDebugApp) {
      await _prefs.remove(_keyDebugCoinsSeeded);
      await ensureDebugStartingCoins();
    }
  }

  Future<void> resetAll() async {
    await _prefs.clear();
    coins.value = 100;
    unlockedLevel.value = 1;
    currentLevel.value = 1;
    completedCount.value = 0;
    tutorialCompleted.value = false;
    levelStars.clear();
    unlockedBottleSkins.assignAll(['glass']);
    equippedBottleSkin.value = 'glass';
    unlockedBottleShapes.assignAll([BottleShapeType.classic.name]);
    equippedBottleShape.value = BottleShapeType.classic.name;
    unlockedBackgrounds.assignAll(['classic']);
    equippedBackground.value = 'classic';
    unlockedEffectStyles.assignAll(['classic']);
    equippedEffectStyle.value = 'classic';
    hintPackCount.value = 0;
    extraBottlePackCount.value = 0;
    revealPackCount.value = 0;
    streakFreezeCount.value = 0;
    unlockedLeaderboardFrames.assignAll(['classic']);
    equippedLeaderboardFrame.value = 'classic';
    unlockedLeaderboardBadges.assignAll(['none']);
    equippedLeaderboardBadge.value = 'none';
    soundEnabled.value = true;
    musicEnabled.value = true;
    vibrationEnabled.value = true;
    appBackgroundTheme.value = AppBackgroundThemeType.deepOcean.name;
    dailyStreak.value = 0;
    lastDailyClaimDate.value = '';
    userEmail.value = '';
    userPhotoUrl.value = '';
    userAvatarEmoji.value = '🎮';
    userCountryFlag.value = detectDeviceCountryFlag();
    if (_isDebugApp) {
      await ensureDebugStartingCoins();
    }
  }
}

typedef RxMusicEnabled = RxBool;
