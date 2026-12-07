import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';
import 'storage_service.dart';

/// ReviewService wraps native Google Play / App Store In-App Review prompts,
/// enforcing happy-moment triggers and cooldown guards via [StorageService].
class ReviewService extends GetxService {
  static ReviewService get to => Get.find<ReviewService>();

  final InAppReview _inAppReview;
  final Future<bool> Function()? _isAvailableOverride;
  final Future<void> Function()? _requestReviewOverride;
  final Future<void> Function()? _openStoreListingOverride;

  ReviewService({
    InAppReview? inAppReview,
    Future<bool> Function()? isAvailableOverride,
    Future<void> Function()? requestReviewOverride,
    Future<void> Function()? openStoreListingOverride,
  })  : _inAppReview = inAppReview ?? InAppReview.instance,
        _isAvailableOverride = isAvailableOverride,
        _requestReviewOverride = requestReviewOverride,
        _openStoreListingOverride = openStoreListingOverride;

  Future<ReviewService> init() async {
    return this;
  }

  /// Requests the native Google Play / App Store in-app review bottom sheet
  /// when the player earns 3 stars on an eligible milestone level.
  Future<bool> maybeRequestReviewOnVictory({
    required int levelId,
    required int stars,
    bool isTutorial = false,
  }) async {
    if (!Get.isRegistered<StorageService>()) return false;

    final storage = StorageService.to;
    if (!storage.shouldRequestInAppReview(
      levelId: levelId,
      stars: stars,
      isTutorial: isTutorial,
    )) {
      return false;
    }

    try {
      final available = _isAvailableOverride != null
          ? await _isAvailableOverride()
          : await _inAppReview.isAvailable();
      if (!available) return false;

      // Record before triggering native UI to prevent duplicate prompts on rapid taps.
      await storage.markInAppReviewRequested(levelId);

      if (_requestReviewOverride != null) {
        await _requestReviewOverride();
      } else {
        await _inAppReview.requestReview();
      }
      return true;
    } catch (e) {
      debugPrint('ReviewService: requestReview error: $e');
      return false;
    }
  }

  /// Opens the Play Store / App Store listing directly for manual "Rate App" taps.
  Future<bool> openStoreListing({String? appStoreId}) async {
    try {
      if (_openStoreListingOverride != null) {
        await _openStoreListingOverride();
      } else {
        await _inAppReview.openStoreListing(appStoreId: appStoreId);
      }
      return true;
    } catch (e) {
      debugPrint('ReviewService: openStoreListing error: $e');
      return false;
    }
  }
}
