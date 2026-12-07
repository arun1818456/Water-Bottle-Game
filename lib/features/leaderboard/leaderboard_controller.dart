import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/storage_service.dart';

class LeaderboardUser {
  final int rank;
  final String name;
  final String photoUrl;
  final String avatarEmoji;
  final String countryFlag;
  final int stars;
  final int level;
  final bool isCurrentUser;
  final String frameType;
  final String badgeType;

  LeaderboardUser({
    required this.rank,
    required this.name,
    this.photoUrl = '',
    this.avatarEmoji = '🎮',
    required this.countryFlag,
    required this.stars,
    required this.level,
    this.isCurrentUser = false,
    this.frameType = 'classic',
    this.badgeType = 'none',
  });
}

class LeaderboardController extends GetxController {
  final storage = StorageService.to;

  final RxList<LeaderboardUser> leaderboardUsers = <LeaderboardUser>[].obs;
  final RxInt currentUserRank = 0.obs;
  final RxInt userTotalStars = 0.obs;
  final RxBool isLoading = false.obs;
  final RxBool isUserLoggedIn = false.obs;

  // Rank climbing animation tracking
  final RxInt previousUserRank = 0.obs;
  final RxBool hasRankClimbed = false.obs;

  /// Stars the current user still needs to overtake the player directly above them (0 when #1).
  final RxInt starsToNextRank = 0.obs;

  /// Current user's resolved level (max of local and cloud).
  final RxInt userLevel = 1.obs;

  // Guards against overlapping loads (e.g. onInit + view refresh + dialog refresh firing together)
  bool _isFetching = false;
  bool _reloadPending = false;

  @override
  void onInit() {
    super.onInit();
    _loadLeaderboardData();
  }

  Future<void> _loadLeaderboardData({bool silent = false}) async {
    if (_isFetching) {
      // Re-run once after the in-flight load so the latest state (e.g. fresh login) is applied
      _reloadPending = true;
      return;
    }
    _isFetching = true;
    try {
      await _performLoad(silent: silent);
    } finally {
      _isFetching = false;
      isLoading.value = false;
    }
    if (_reloadPending) {
      _reloadPending = false;
      await _loadLeaderboardData(silent: true);
    }
  }

  Future<void> _performLoad({required bool silent}) async {
    // Only show full-screen loader if we have zero cached players in memory
    if (!silent && leaderboardUsers.isEmpty) {
      isLoading.value = true;
    }

    userTotalStars.value = storage.totalStarsCollected;
    userLevel.value = storage.unlockedLevel.value;

    final firebaseService = Get.isRegistered<FirebaseService>() ? FirebaseService.to : null;
    final loggedIn = (firebaseService != null && firebaseService.isInitialized)
        ? firebaseService.isUserLoggedIn
        : storage.userEmail.value.isNotEmpty;
    isUserLoggedIn.value = loggedIn;

    // Guest users must sign in with Google (no dummy/static leaderboard data)
    if (!loggedIn) {
      leaderboardUsers.clear();
      currentUserRank.value = 0;
      starsToNextRank.value = 0;
      hasRankClimbed.value = false;
      return;
    }

    // User is logged in: sync user stats (debounced, force: false to save free quota)
    if (firebaseService != null && firebaseService.isInitialized) {
      try {
        // Zero-cost: Only write if player actually has unsynced progress
        await firebaseService.syncUserData(force: false);
        final onlineUsers = await firebaseService.fetchLeaderboard(limit: 50);

        if (onlineUsers.isNotEmpty) {
          _setOnlineLeaderboard(onlineUsers);
        } else {
          final cached = storage.getCachedLeaderboard();
          if (cached.isNotEmpty) {
            _setOnlineLeaderboard(cached);
          } else {
            _setSingleUserLeaderboard();
          }
        }
      } catch (e) {
        debugPrint('LeaderboardController: Online fetch failed, checking local cache: $e');
        final cached = storage.getCachedLeaderboard();
        if (cached.isNotEmpty) {
          _setOnlineLeaderboard(cached);
        } else if (leaderboardUsers.isEmpty) {
          _setSingleUserLeaderboard();
        }
      }
    } else {
      final cached = storage.getCachedLeaderboard();
      if (cached.isNotEmpty) {
        _setOnlineLeaderboard(cached);
      } else if (leaderboardUsers.isEmpty) {
        _setSingleUserLeaderboard();
      }
    }
  }

  void _setSingleUserLeaderboard() {
    final currentUserName = storage.getOrCreateUserName();
    final photoUrl = storage.userPhotoUrl.value;
    final countryFlag = storage.getOrCreateCountryFlag();
    final user = LeaderboardUser(
      rank: 1,
      name: '$currentUserName (You)',
      photoUrl: photoUrl,
      avatarEmoji: '🎮',
      countryFlag: countryFlag,
      stars: userTotalStars.value,
      level: storage.unlockedLevel.value,
      isCurrentUser: true,
      frameType: storage.equippedLeaderboardFrame.value,
      badgeType: storage.equippedLeaderboardBadge.value,
    );
    leaderboardUsers.assignAll([user]);
    currentUserRank.value = 1;
    starsToNextRank.value = 0;
  }

  void _setOnlineLeaderboard(List<LeaderboardUser> onlineUsers) {
    int userRank = 1;
    bool foundCurrent = false;

    // Synchronize current user's local real-time stars and level
    final myStars = storage.totalStarsCollected;
    final myLevel = storage.unlockedLevel.value;
    final myPhoto = storage.userPhotoUrl.value;
    final myFlag = storage.getOrCreateCountryFlag();
    final myName = storage.getOrCreateUserName();
    final myFrame = storage.equippedLeaderboardFrame.value;
    final myBadge = storage.equippedLeaderboardBadge.value;

    final List<LeaderboardUser> updatedList = [];

    for (var i = 0; i < onlineUsers.length; i++) {
      final u = onlineUsers[i];
      if (u.isCurrentUser) {
        foundCurrent = true;
        // Always take the latest local stars and level if higher or updated!
        final resolvedStars = myStars > u.stars ? myStars : u.stars;
        final resolvedLevel = myLevel > u.level ? myLevel : u.level;
        updatedList.add(LeaderboardUser(
          rank: u.rank,
          name: u.name,
          photoUrl: myPhoto.isNotEmpty ? myPhoto : u.photoUrl,
          avatarEmoji: u.avatarEmoji,
          countryFlag: myFlag,
          stars: resolvedStars,
          level: resolvedLevel,
          isCurrentUser: true,
          frameType: myFrame,
          badgeType: myBadge,
        ));
      } else {
        updatedList.add(u);
      }
    }

    if (!foundCurrent) {
      updatedList.add(LeaderboardUser(
        rank: updatedList.length + 1,
        name: '$myName (You)',
        photoUrl: myPhoto,
        avatarEmoji: '🎮',
        countryFlag: myFlag,
        stars: myStars,
        level: myLevel,
        isCurrentUser: true,
        frameType: myFrame,
        badgeType: myBadge,
      ));
    }

    // Sort by stars descending to keep accurate ranks
    updatedList.sort((a, b) => b.stars.compareTo(a.stars));

    // Re-assign 1-based ranks
    for (var j = 0; j < updatedList.length; j++) {
      final u = updatedList[j];
      final newRank = j + 1;
      if (u.isCurrentUser) {
        userRank = newRank;
      }
      updatedList[j] = LeaderboardUser(
        rank: newRank,
        name: u.name,
        photoUrl: u.photoUrl,
        avatarEmoji: u.avatarEmoji,
        countryFlag: u.countryFlag,
        stars: u.stars,
        level: u.level,
        isCurrentUser: u.isCurrentUser,
        frameType: u.frameType,
        badgeType: u.badgeType,
      );
    }

    // Check rank climbing effect.
    // Keep an already-detected climb visible while the rank is unchanged, otherwise the
    // immediate follow-up refresh (saved rank == new rank) would wipe the celebration.
    final lastRank = storage.getLastLeaderboardRank();
    if (lastRank > 0 && userRank < lastRank) {
      previousUserRank.value = lastRank;
      hasRankClimbed.value = true;
    } else if (userRank != lastRank) {
      hasRankClimbed.value = false;
      previousUserRank.value = userRank;
    }

    // Keep the sticky bottom bar consistent with the resolved list entry
    final me = updatedList[userRank - 1];
    userTotalStars.value = me.stars;
    userLevel.value = me.level;
    if (userRank > 1) {
      final gap = updatedList[userRank - 2].stars - me.stars;
      starsToNextRank.value = gap < 0 ? 0 : gap + 1;
    } else {
      starsToNextRank.value = 0;
    }

    storage.setLastLeaderboardRank(userRank);
    if (!_isSameBoard(leaderboardUsers, updatedList)) {
      leaderboardUsers.assignAll(updatedList);
    }
    currentUserRank.value = userRank;
  }

  bool _isSameBoard(List<LeaderboardUser> a, List<LeaderboardUser> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final x = a[i];
      final y = b[i];
      if (x.rank != y.rank ||
          x.name != y.name ||
          x.photoUrl != y.photoUrl ||
          x.countryFlag != y.countryFlag ||
          x.stars != y.stars ||
          x.level != y.level ||
          x.isCurrentUser != y.isCurrentUser ||
          x.frameType != y.frameType ||
          x.badgeType != y.badgeType) {
        return false;
      }
    }
    return true;
  }

  /// Applies newly equipped Leaderboard Frame & Badge immediately in memory.
  void syncCurrentUserStyle() {
    final myFrame = storage.equippedLeaderboardFrame.value;
    final myBadge = storage.equippedLeaderboardBadge.value;
    for (var i = 0; i < leaderboardUsers.length; i++) {
      final u = leaderboardUsers[i];
      if (u.isCurrentUser) {
        leaderboardUsers[i] = LeaderboardUser(
          rank: u.rank,
          name: u.name,
          photoUrl: u.photoUrl,
          avatarEmoji: u.avatarEmoji,
          countryFlag: u.countryFlag,
          stars: u.stars,
          level: u.level,
          isCurrentUser: true,
          frameType: myFrame,
          badgeType: myBadge,
        );
      }
    }
  }

  void onBackPressed() {
    AudioService.to.playButtonClick();
    if (Get.isSnackbarOpen) {
      Get.closeAllSnackbars();
    }
    Get.key.currentState?.maybePop();
  }

  Future<void> refreshLeaderboard({bool invalidateCache = false}) {
    if (invalidateCache && Get.isRegistered<FirebaseService>()) {
      FirebaseService.to.invalidateLeaderboardCache();
    }
    // Silent refresh so that existing leaderboard data remains visible without flashing a loader
    return _loadLeaderboardData(silent: leaderboardUsers.isNotEmpty);
  }
}
