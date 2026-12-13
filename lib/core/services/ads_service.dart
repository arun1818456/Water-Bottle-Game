import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../constants/app_constants.dart';
import '../widgets/internet_required_dialog.dart';
import 'storage_service.dart';

/// Reusable Google Mobile Ads service managing Banners, Interstitials, and Rewarded ads.
/// Debug builds use Google's official test ad unit IDs; release builds use production IDs.
class AdsService extends GetxService with WidgetsBindingObserver {
  static AdsService get to => Get.find<AdsService>();

  static String get bannerAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      if (!kReleaseMode) {
        return 'ca-app-pub-3940256099942544/6300978111';
      }
      return 'ca-app-pub-4886824424959094/2276252420'; //original
    }
    // iOS: no production unit configured yet
    return '';
  }

  static String get gameBannerAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      if (!kReleaseMode) {
        return 'ca-app-pub-3940256099942544/6300978111';
      }
      return 'ca-app-pub-4886824424959094/9522410959'; //original
    }
    return '';
  }

  static String get interstitialAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      if (!kReleaseMode) {
        return 'ca-app-pub-3940256099942544/1033173712';
      }
      return 'ca-app-pub-4886824424959094/7105907276'; //original
    }
    return '';
  }

  static String get rewardedAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      if (!kReleaseMode) {
        return 'ca-app-pub-3940256099942544/5224354917';
      }
      return 'ca-app-pub-4886824424959094/8315047168'; //original
    }
    return '';
  }

  // --- Tuning ---

  /// Full-screen ads expire on Google's side after ~1 hour; drop cached ones a bit earlier.
  static const Duration _fullScreenAdMaxAge = Duration(minutes: 50);

  /// After this many consecutive failures, background retries pause until the next
  /// explicit request (screen open, preload call) instead of hammering AdMob forever.
  static const int _maxAutoRetries = 5;

  /// Minimum gap between an interstitial and any previous full-screen ad.
  static const Duration _minInterstitialGap = Duration(seconds: 30);

  /// How long the "Opening Video Ad..." loader waits for an on-demand rewarded ad.
  static const Duration _rewardedOnDemandTimeout = Duration(seconds: 4);

  /// Refresh interval for the continuous bottom banner while on the Game Screen.
  static const Duration _gameBannerRefreshInterval = Duration(seconds: 55);

  /// Periodic watchdog interval while the Game Screen banner is mounted.
  static const Duration _gameBannerWatchdogInterval = Duration(seconds: 15);

  /// Maximum time a single banner load may stay in-flight before being considered stalled.
  static const Duration _bannerLoadTimeout = Duration(seconds: 20);

  // --- State ---
  bool _isDisposed = false;
  bool _isInitialized = false;
  bool _consentChecked = false;
  bool _canRequestAds = false;
  final RxBool isPrivacyOptionsRequired = false.obs;
  bool get canRequestAds => _canRequestAds;
  Future<void>? _inFlightConsent;
  Future<void>? _inFlightInit;
  DateTime? _lastInitAttemptAt;

  DateTime? _lastConnectivityCheck;
  bool _lastConnectivityResult = true;
  Future<bool>? _inFlightConnectivityCheck;

  /// Fast, reliable connectivity check.
  /// - Races DNS lookups and direct TCP socket probes (bypassing cold DNS wakeup).
  /// - Returns `true` immediately as soon as any probe succeeds; returns `false`
  ///   immediately when all probes fail (e.g. mobile data / Wi-Fi off).
  /// - Caches only positive (`true`) results for 3 seconds so retries never see a stale `false`.
  Future<bool> checkInternetConnection({bool force = false}) async {
    if (kIsWeb) return true;
    final now = DateTime.now();
    if (!force &&
        _lastConnectivityResult &&
        _lastConnectivityCheck != null &&
        now.difference(_lastConnectivityCheck!) < const Duration(seconds: 3)) {
      return true;
    }

    if (!force && _inFlightConnectivityCheck != null) {
      return _inFlightConnectivityCheck!;
    }

    final future = _runConnectivityCheck();
    _inFlightConnectivityCheck = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightConnectivityCheck, future)) {
        _inFlightConnectivityCheck = null;
      }
    }
  }

  Future<bool> _runConnectivityCheck() async {
    const probeTimeout = Duration(milliseconds: 2500);
    final probes = <Future<bool>>[
      _probeSocket('1.1.1.1', 53, probeTimeout),
      _probeSocket('8.8.8.8', 53, probeTimeout),
      _probeDns('google.com', probeTimeout),
      _probeDns('cloudflare.com', probeTimeout),
    ];

    final completer = Completer<bool>();
    var remaining = probes.length;

    for (final probe in probes) {
      probe.then((ok) {
        if (completer.isCompleted) return;
        if (ok) {
          completer.complete(true);
        } else {
          remaining--;
          if (remaining == 0) {
            completer.complete(false);
          }
        }
      });
    }

    final connected = await completer.future;
    _lastConnectivityResult = connected;
    _lastConnectivityCheck = connected ? DateTime.now() : null;
    return connected;
  }

  Future<bool> _probeDns(String host, Duration timeout) async {
    try {
      final result = await InternetAddress.lookup(host).timeout(timeout);
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _probeSocket(String host, int port, Duration timeout) async {
    Socket? socket;
    try {
      socket = await Socket.connect(host, port, timeout: timeout);
      return true;
    } catch (_) {
      return false;
    } finally {
      try {
        socket?.destroy();
      } catch (_) {}
    }
  }

  final _BannerSlotState _homeBanner = _BannerSlotState('Home');
  final _BannerSlotState _gameBanner = _BannerSlotState('Game', continuousOnScreen: true);

  /// Kept for backwards compatibility with existing listeners.
  RxBool get isBannerLoaded => _homeBanner.isLoaded;
  RxBool get isGameBannerLoaded => _gameBanner.isLoaded;

  InterstitialAd? _interstitialAd;
  DateTime? _interstitialLoadedAt;
  bool _isInterstitialLoading = false;
  int _interstitialRetryAttempts = 0;

  RewardedAd? _rewardedAd;
  DateTime? _rewardedLoadedAt;
  bool _isRewardedLoading = false;
  int _rewardedRetryAttempts = 0;

  /// Callbacks waiting for the in-flight rewarded load (on-demand path joins it
  /// instead of firing a second parallel request that would overwrite the first).
  final List<void Function(bool loaded)> _rewardedLoadWaiters = [];

  /// True while any full-screen ad (interstitial or rewarded) is on screen.
  bool _isShowingFullScreenAd = false;
  bool _isPreparingRewardedAd = false;
  bool _isAppInForeground = true;
  DateTime? _lastFullScreenAdClosedAt;

  /// Whether a full-screen ad is currently being presented.
  bool get isShowingFullScreenAd => _isShowingFullScreenAd;

  Future<AdsService> init() async {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      WidgetsBinding.instance.addObserver(this);
      // Don't block app startup on the SDK handshake (it can take seconds on slow networks).
      unawaited(_initializeSdk());
    }
    return this;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;
    if (state == AppLifecycleState.resumed) {
      _isAppInForeground = true;
      if (_gameBanner.activeMounts > 0 || _gameBanner.wasOpened) {
        final force = _gameBanner.wasOpened;
        _gameBanner.wasOpened = false;
        ensureGameBannerLoaded(forceRefresh: force);
        if (_gameBanner.activeMounts > 0) {
          _startGameBannerWatchdog();
        }
      }
      if (_homeBanner.activeMounts > 0 || _homeBanner.wasOpened) {
        final force = _homeBanner.wasOpened;
        _homeBanner.wasOpened = false;
        _ensureSlotBannerLoaded(_homeBanner, bannerAdUnitId, forceRefresh: force);
      }
      preloadInterstitialAd();
      preloadRewardedAd();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _isAppInForeground = false;
      _gameBanner.refreshTimer?.cancel();
      _gameBanner.refreshTimer = null;
      _gameBanner.retryTimer?.cancel();
      _gameBanner.retryTimer = null;
      _homeBanner.retryTimer?.cancel();
      _homeBanner.retryTimer = null;
    }
  }

  Future<void> _ensureConsent() {
    if (_consentChecked) return Future.value();
    if (_inFlightConsent != null) return _inFlightConsent!;

    _inFlightConsent = () async {
      final completer = Completer<void>();
      try {
        final params = ConsentRequestParameters();
        ConsentInformation.instance.requestConsentInfoUpdate(
          params,
          () async {
            try {
              if (await ConsentInformation.instance.isConsentFormAvailable()) {
                await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
                  if (formError != null) {
                    debugPrint('AdsService: Consent form notice: ${formError.message}');
                  }
                });
              }
              _canRequestAds = await ConsentInformation.instance.canRequestAds();
              await _refreshPrivacyOptionsRequirement();
              _consentChecked = true;
            } catch (e) {
              debugPrint('AdsService: Consent form exception: $e');
              try {
                _canRequestAds = await ConsentInformation.instance.canRequestAds();
              } catch (_) {
                _canRequestAds = false;
              }
              await _refreshPrivacyOptionsRequirement();
            }
            if (!completer.isCompleted) completer.complete();
          },
          (FormError error) async {
            debugPrint('AdsService: Consent info update skipped/failed: ${error.message}');
            try {
              _canRequestAds = await ConsentInformation.instance.canRequestAds();
            } catch (_) {
              _canRequestAds = false;
            }
            await _refreshPrivacyOptionsRequirement();
            if (!completer.isCompleted) completer.complete();
          },
        );
        await completer.future.timeout(
          const Duration(seconds: 5),
          onTimeout: () async {
            try {
              _canRequestAds = await ConsentInformation.instance.canRequestAds();
            } catch (_) {
              _canRequestAds = false;
            }
            await _refreshPrivacyOptionsRequirement();
          },
        );
      } catch (e) {
        debugPrint('AdsService: Consent check error: $e');
        _canRequestAds = false;
        isPrivacyOptionsRequired.value = false;
      } finally {
        _inFlightConsent = null;
      }
    }();
    return _inFlightConsent!;
  }

  Future<void> _refreshPrivacyOptionsRequirement() async {
    if (kIsWeb || _isDisposed) {
      isPrivacyOptionsRequired.value = false;
      return;
    }
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      if (!_isDisposed) {
        isPrivacyOptionsRequired.value =
            status == PrivacyOptionsRequirementStatus.required;
      }
    } catch (e) {
      debugPrint('AdsService: Privacy options status check failed: $e');
      if (!_isDisposed) {
        isPrivacyOptionsRequired.value = false;
      }
    }
  }

  /// Refreshes [isPrivacyOptionsRequired] from Google UMP's cached/latest status.
  Future<void> refreshPrivacyOptionsStatus() async {
    if (kIsWeb || _isDisposed) {
      isPrivacyOptionsRequired.value = false;
      return;
    }
    if (_inFlightConsent != null) {
      await _inFlightConsent!;
    }
    await _refreshPrivacyOptionsRequirement();
  }

  /// Opens Google UMP's Privacy Options form so users in regulated regions
  /// (GDPR / US state privacy laws) can update or withdraw their ad consent.
  /// Returns `null` on success, or a user-friendly error message on failure.
  Future<String?> showPrivacyOptionsForm() async {
    if (kIsWeb) {
      return 'Ad privacy options are not available on web.';
    }
    try {
      FormError? formError;
      await ConsentForm.showPrivacyOptionsForm((error) {
        formError = error;
      });
      if (_isDisposed) return formError?.message;

      try {
        _canRequestAds = await ConsentInformation.instance.canRequestAds();
      } catch (_) {
        _canRequestAds = false;
      }
      await _refreshPrivacyOptionsRequirement();

      if (_canRequestAds &&
          !_isDisposed &&
          (Platform.isAndroid || Platform.isIOS)) {
        if (!_isInitialized) {
          await _ensureMobileAdsInitialized();
        }
        if (!_isDisposed) {
          loadHomeBanner();
          loadGameBanner();
          _loadInterstitialAd();
          _loadRewardedAd();
        }
      }

      return formError?.message;
    } catch (e) {
      debugPrint('AdsService: Privacy options form failed: $e');
      return 'Unable to open ad privacy options right now. Please try again later.';
    }
  }

  Future<void> _ensureMobileAdsInitialized() async {
    if (_isInitialized) return;
    final RequestConfiguration requestConfiguration = RequestConfiguration(
      ageRestrictedTreatment: AgeRestrictedTreatment.unspecified,
      maxAdContentRating: MaxAdContentRating.pg,
    );
    await MobileAds.instance.updateRequestConfiguration(requestConfiguration);
    await MobileAds.instance.initialize();
    _isInitialized = true;
  }

  Future<void> _initializeSdk() {
    if (_isDisposed) return Future.value();
    if (_isInitialized && _canRequestAds) return Future.value();
    if (_inFlightInit != null) return _inFlightInit!;

    final lastAttempt = _lastInitAttemptAt;
    if (lastAttempt != null &&
        DateTime.now().difference(lastAttempt) < const Duration(seconds: 5)) {
      return Future.value();
    }
    _lastInitAttemptAt = DateTime.now();

    _inFlightInit = () async {
      try {
        await _ensureConsent();
        if (_isDisposed) return;
        if (_canRequestAds) {
          await _ensureMobileAdsInitialized();
          if (_isDisposed) return;
          loadHomeBanner();
          loadGameBanner();
          _loadInterstitialAd();
          _loadRewardedAd();
        }
      } catch (e) {
        debugPrint('AdsService: Initialization failed: $e');
      } finally {
        _inFlightInit = null;
      }
    }();
    return _inFlightInit!;
  }

  static Duration _retryDelay(int attempts) =>
      Duration(seconds: (attempts * 4).clamp(4, 20));

  // ---------------------------------------------------------------------------
  // Banners
  // ---------------------------------------------------------------------------

  void loadHomeBanner() => _ensureSlotBannerLoaded(_homeBanner, bannerAdUnitId);

  void loadGameBanner() => ensureGameBannerLoaded();

  /// Ensures the Game Screen bottom banner is loaded and visible, or refreshes it
  /// seamlessly if [forceRefresh] is true or the current banner is stale.
  /// Safe to call on any user action: no-ops immediately if a fresh banner is already showing.
  void ensureGameBannerLoaded({bool forceRefresh = false}) =>
      _ensureSlotBannerLoaded(_gameBanner, gameBannerAdUnitId, forceRefresh: forceRefresh);

  void _disposeBannerAfterFrame(BannerAd banner) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          banner.dispose();
        } catch (_) {}
      });
    });
  }

  void _resetStuckBannerLoad(_BannerSlotState slot) {
    slot.isLoading = false;
    slot.loadingStartedAt = null;
    final stalledPending = slot.pendingAd;
    if (stalledPending != null) {
      slot.pendingAd = null;
      stalledPending.dispose();
    }
    if (!slot.isLoaded.value && slot.ad != null) {
      final stalledAd = slot.ad!;
      slot.ad = null;
      stalledAd.dispose();
    }
  }

  void _ensureSlotBannerLoaded(
    _BannerSlotState slot,
    String adUnitId, {
    bool forceRefresh = false,
  }) {
    if (_isDisposed || slot.isDisposed || adUnitId.isEmpty) return;

    if (!_isInitialized || !_canRequestAds) {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        unawaited(_initializeSdk().then((_) {
          if (!_isDisposed && !slot.isDisposed && _isInitialized && _canRequestAds) {
            _ensureSlotBannerLoaded(slot, adUnitId, forceRefresh: forceRefresh);
          }
        }));
      }
      return;
    }

    // Recover automatically if a previous load hung without firing any SDK callback.
    if (slot.isLoading &&
        slot.loadingStartedAt != null &&
        DateTime.now().difference(slot.loadingStartedAt!) >= _bannerLoadTimeout) {
      debugPrint('AdsService: ${slot.name} Banner load timed out, resetting.');
      _resetStuckBannerLoad(slot);
    }

    if (slot.isLoaded.value && slot.ad != null) {
      final isStale = slot.continuousOnScreen &&
          slot.loadedAt != null &&
          DateTime.now().difference(slot.loadedAt!) >= _gameBannerRefreshInterval;
      if (!forceRefresh && !isStale) return;
      if (slot.isLoading) return;
      if (!forceRefresh &&
          slot.nextAttemptAt != null &&
          DateTime.now().isBefore(slot.nextAttemptAt!)) {
        return;
      }
      _loadBanner(
        slot,
        adUnitId,
        forceReplace: true,
        resetRetries: forceRefresh,
      );
      return;
    }

    if (slot.isLoading) return;
    if (!forceRefresh &&
        slot.nextAttemptAt != null &&
        DateTime.now().isBefore(slot.nextAttemptAt!) &&
        (slot.retryTimer?.isActive ?? false)) {
      return;
    }

    // Banner is not currently loaded: fetch immediately.
    _loadBanner(
      slot,
      adUnitId,
      resetRetries: forceRefresh || !(slot.retryTimer?.isActive ?? false),
    );
  }

  void _loadBanner(
    _BannerSlotState slot,
    String adUnitId, {
    bool isRetry = false,
    bool forceReplace = false,
    bool resetRetries = false,
  }) {
    if (_isDisposed ||
        slot.isDisposed ||
        !_isInitialized ||
        !_canRequestAds ||
        !_isAppInForeground ||
        adUnitId.isEmpty) {
      return;
    }
    if (slot.isLoading) {
      if (slot.loadingStartedAt != null &&
          DateTime.now().difference(slot.loadingStartedAt!) >= _bannerLoadTimeout) {
        _resetStuckBannerLoad(slot);
      } else {
        return;
      }
    }

    final hasVisibleAd = slot.isLoaded.value && slot.ad != null;
    if (hasVisibleAd && !forceReplace) return;

    if (resetRetries) {
      slot.retryAttempts = 0;
      slot.nextAttemptAt = null;
      slot.retryTimer?.cancel();
      slot.retryTimer = null;
    } else if (!isRetry) {
      final next = slot.nextAttemptAt;
      if (next != null && DateTime.now().isBefore(next)) return;
      if (slot.retryAttempts > _maxAutoRetries) {
        slot.retryAttempts = 0;
      }
    } else if (!slot.continuousOnScreen &&
        slot.activeMounts <= 0 &&
        slot.retryAttempts > _maxAutoRetries) {
      return;
    }

    slot.isLoading = true;
    slot.loadingStartedAt = DateTime.now();
    slot.retryTimer?.cancel();
    slot.retryTimer = null;

    if (!hasVisibleAd) {
      slot.ad?.dispose();
      slot.ad = null;
      slot.isLoaded.value = false;
    }
    slot.pendingAd?.dispose();
    slot.pendingAd = null;

    final banner = BannerAd(
      adUnitId: adUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (_isDisposed ||
              slot.isDisposed ||
              (!identical(slot.ad, ad) && !identical(slot.pendingAd, ad))) {
            ad.dispose();
            return;
          }
          debugPrint('AdsService: ${slot.name} Banner loaded.');
          final loadedBanner = ad as BannerAd;
          final wasPending = identical(slot.pendingAd, loadedBanner);
          final previousAd = identical(slot.ad, loadedBanner) ? null : slot.ad;
          if (wasPending) {
            slot.pendingAd = null;
          }
          slot.ad = loadedBanner;
          slot.loadedAt = DateTime.now();
          if (wasPending || slot.pendingAd == null) {
            slot.isLoading = false;
            slot.loadingStartedAt = null;
          }
          slot.retryAttempts = 0;
          slot.nextAttemptAt = null;
          slot.retryTimer?.cancel();
          slot.retryTimer = null;
          slot.wasOpened = false;
          slot.isLoaded.value = true;
          slot.version.value++;

          if (previousAd != null) {
            _disposeBannerAfterFrame(previousAd);
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('AdsService: ${slot.name} Banner failed: ${error.message} (Code: ${error.code})');
          if (_isDisposed ||
              slot.isDisposed ||
              (!identical(slot.ad, ad) && !identical(slot.pendingAd, ad))) {
            ad.dispose();
            return;
          }

          if (identical(slot.pendingAd, ad)) {
            slot.pendingAd = null;
            slot.isLoading = false;
            slot.loadingStartedAt = null;
            ad.dispose();
            _scheduleBannerRetry(
              slot,
              adUnitId,
              forceReplace: slot.isLoaded.value && slot.ad != null,
            );
            return;
          }

          // If an already-visible banner fails an internal AdMob auto-refresh, keep the
          // existing banner on screen and schedule a fresh replacement instead of hiding it.
          if (identical(slot.ad, ad) && slot.isLoaded.value) {
            if (slot.pendingAd == null) {
              slot.isLoading = false;
              slot.loadingStartedAt = null;
              _scheduleBannerRetry(slot, adUnitId, forceReplace: true);
            }
            return;
          }

          slot.isLoading = false;
          slot.loadingStartedAt = null;
          ad.dispose();
          if (identical(slot.ad, ad)) slot.ad = null;
          slot.isLoaded.value = false;
          slot.version.value++;
          _scheduleBannerRetry(slot, adUnitId, forceReplace: false);
        },
        onAdOpened: (ad) {
          if (identical(slot.ad, ad)) {
            slot.wasOpened = true;
          }
        },
        onAdClosed: (ad) {
          debugPrint('AdsService: ${slot.name} Banner closed, loading fresh ad.');
          if (_isDisposed || slot.isDisposed || !identical(slot.ad, ad)) return;
          slot.wasOpened = false;
          slot.ad = null;
          slot.isLoaded.value = false;
          slot.version.value++;
          _disposeBannerAfterFrame(ad as BannerAd);
          if (slot.pendingAd == null) {
            slot.isLoading = false;
            slot.loadingStartedAt = null;
            _loadBanner(slot, adUnitId, resetRetries: true);
          }
        },
      ),
    );

    if (hasVisibleAd) {
      slot.pendingAd = banner;
    } else {
      slot.ad = banner;
    }
    banner.load();
  }

  void _scheduleBannerRetry(
    _BannerSlotState slot,
    String adUnitId, {
    required bool forceReplace,
  }) {
    if (_isDisposed || slot.isDisposed || !_isAppInForeground) return;
    slot.retryAttempts++;
    final delay = _retryDelay(slot.retryAttempts);
    slot.nextAttemptAt = DateTime.now().add(delay);

    final shouldRetry = slot.continuousOnScreen ||
        slot.activeMounts > 0 ||
        slot.retryAttempts <= _maxAutoRetries;
    if (shouldRetry) {
      slot.retryTimer?.cancel();
      slot.retryTimer = Timer(delay, () {
        if (!_isDisposed && !slot.isDisposed && _isAppInForeground) {
          _loadBanner(
            slot,
            adUnitId,
            isRetry: true,
            forceReplace: forceReplace,
          );
        }
      });
    }
  }

  void _startGameBannerWatchdog() {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS) && !Get.testMode) {
      _gameBanner.refreshTimer ??= Timer.periodic(_gameBannerWatchdogInterval, (_) {
        if (_isDisposed ||
            _gameBanner.isDisposed ||
            _gameBanner.activeMounts <= 0 ||
            !_isAppInForeground) {
          _gameBanner.refreshTimer?.cancel();
          _gameBanner.refreshTimer = null;
          return;
        }
        ensureGameBannerLoaded();
      });
    }
  }

  void _onGameBannerMounted() {
    if (_isDisposed || _gameBanner.isDisposed) return;
    final isFreshPreloaded = _gameBanner.isLoaded.value &&
        _gameBanner.ad != null &&
        _gameBanner.loadedAt != null &&
        DateTime.now().difference(_gameBanner.loadedAt!) < const Duration(seconds: 15);
    final shouldForce = _gameBanner.hadMountedView && !isFreshPreloaded;
    ensureGameBannerLoaded(forceRefresh: shouldForce);
    _startGameBannerWatchdog();
  }

  void _onGameBannerUnmounted() {
    _gameBanner.refreshTimer?.cancel();
    _gameBanner.refreshTimer = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed || _gameBanner.isDisposed || _gameBanner.activeMounts > 0) return;
      final oldAd = _gameBanner.ad;
      if (oldAd != null) {
        _gameBanner.ad = null;
        _gameBanner.isLoaded.value = false;
        _gameBanner.version.value++;
        _disposeBannerAfterFrame(oldAd);
      }
      ensureGameBannerLoaded();
    });
  }

  Widget getHomeBannerWidget() => _BannerAdSlot(slot: _homeBanner);

  Widget getGameBannerWidget() => _BannerAdSlot(
        slot: _gameBanner,
        onMounted: _onGameBannerMounted,
        onAllUnmounted: _onGameBannerUnmounted,
      );

  // ---------------------------------------------------------------------------
  // Interstitial
  // ---------------------------------------------------------------------------

  void _loadInterstitialAd() {
    if (!_isInitialized || !_canRequestAds || _isInterstitialLoading || interstitialAdUnitId.isEmpty) return;
    if (_interstitialAd != null) {
      if (!_isExpired(_interstitialLoadedAt)) return;
      debugPrint('AdsService: Cached interstitial expired, reloading.');
      _interstitialAd!.dispose();
      _interstitialAd = null;
    }
    _isInterstitialLoading = true;

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('AdsService: Interstitial pre-loaded.');
          _interstitialAd = ad;
          _interstitialLoadedAt = DateTime.now();
          _isInterstitialLoading = false;
          _interstitialRetryAttempts = 0;
        },
        onAdFailedToLoad: (error) {
          debugPrint('AdsService: Interstitial failed to load: $error');
          _interstitialAd = null;
          _isInterstitialLoading = false;
          _interstitialRetryAttempts++;
          if (_interstitialRetryAttempts <= _maxAutoRetries) {
            Future.delayed(_retryDelay(_interstitialRetryAttempts), () {
              if (_interstitialAd == null && !_isInterstitialLoading) {
                _loadInterstitialAd();
              }
            });
          }
        },
      ),
    );
  }

  /// Explicitly preloads interstitial ad in background
  void preloadInterstitialAd() {
    if (_interstitialAd == null && !_isInterstitialLoading) {
      _interstitialRetryAttempts = 0; // explicit request re-arms paused retries
    }
    _loadInterstitialAd();
  }

  /// Checks if interstitial ad is currently cached and ready to show instantly
  bool get isInterstitialAdReady => _interstitialAd != null && !_isExpired(_interstitialLoadedAt);

  /// Shows an interstitial every [AppConstants.interstitialLevelInterval] completed levels.
  /// [onComplete] always runs exactly once (after the ad, or immediately if none is shown).
  void showInterstitialIfEligible({VoidCallback? onComplete, bool isTutorial = false}) async {
    final completed = StorageService.to.completedCount.value;
    final lastClosed = _lastFullScreenAdClosedAt;
    final tooSoon = lastClosed != null &&
        DateTime.now().difference(lastClosed) < _minInterstitialGap;

    if (!isTutorial &&
        !tooSoon &&
        completed > 0 &&
        completed % AppConstants.interstitialLevelInterval == 0) {
      // If internet is off or ad is not ready, skip ad immediately so next level comes instantly
      final hasInternet = await checkInternetConnection();
      if (!hasInternet || !isInterstitialAdReady) {
        debugPrint('AdsService: Offline or interstitial not ready, continuing level progression directly.');
        onComplete?.call();
        return;
      }
      showInterstitialAd(onDismissed: onComplete);
    } else {
      onComplete?.call();
    }
  }

  void showInterstitialAd({VoidCallback? onDismissed}) {
    var done = false;
    Timer? safetyTimer;

    void finish() {
      if (done) return;
      done = true;
      safetyTimer?.cancel();
      onDismissed?.call();
    }

    if (_isShowingFullScreenAd || !isInterstitialAdReady) {
      preloadInterstitialAd();
      finish();
      return;
    }

    final ad = _interstitialAd!;
    _interstitialAd = null; // prevent double presentation
    _isShowingFullScreenAd = true;

    // Safety failsafe: if AdMob SDK fails to present the ad within 2 seconds,
    // guarantee level completion progression. Cancelled as soon as the ad appears.
    safetyTimer = Timer(const Duration(milliseconds: 2000), () {
      if (!done) {
        debugPrint('AdsService: Interstitial presentation timeout failsafe triggered.');
        _isShowingFullScreenAd = false;
        finish();
      }
    });

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        safetyTimer?.cancel();
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _onFullScreenAdClosed();
        _loadInterstitialAd();
        finish();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdsService: Interstitial failed to show: $error');
        ad.dispose();
        _isShowingFullScreenAd = false;
        _loadInterstitialAd();
        finish();
      },
    );

    try {
      ad.show();
    } catch (e) {
      debugPrint('AdsService: Error presenting interstitial ad: $e');
      ad.dispose();
      _isShowingFullScreenAd = false;
      _loadInterstitialAd();
      finish();
    }
  }

  // ---------------------------------------------------------------------------
  // Rewarded (Hints, Extra Bottle, Double Coins, Free Coins)
  // ---------------------------------------------------------------------------

  void _loadRewardedAd() {
    if (!_isInitialized || !_canRequestAds || _isRewardedLoading || rewardedAdUnitId.isEmpty) return;
    if (_rewardedAd != null) {
      if (!_isExpired(_rewardedLoadedAt)) return;
      debugPrint('AdsService: Cached rewarded ad expired, reloading.');
      _rewardedAd!.dispose();
      _rewardedAd = null;
    }
    _isRewardedLoading = true;

    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('AdsService: Rewarded ad pre-loaded.');
          _rewardedAd = ad;
          _rewardedLoadedAt = DateTime.now();
          _isRewardedLoading = false;
          _rewardedRetryAttempts = 0;
          _notifyRewardedWaiters(true);
        },
        onAdFailedToLoad: (error) {
          debugPrint('AdsService: Rewarded ad failed to load: $error');
          _rewardedAd = null;
          _isRewardedLoading = false;
          _rewardedRetryAttempts++;
          _notifyRewardedWaiters(false);
          if (_rewardedRetryAttempts <= _maxAutoRetries) {
            Future.delayed(_retryDelay(_rewardedRetryAttempts), () {
              if (_rewardedAd == null && !_isRewardedLoading) {
                _loadRewardedAd();
              }
            });
          }
        },
      ),
    );
  }

  void _notifyRewardedWaiters(bool loaded) {
    if (_rewardedLoadWaiters.isEmpty) return;
    final waiters = List.of(_rewardedLoadWaiters);
    _rewardedLoadWaiters.clear();
    for (final w in waiters) {
      w(loaded);
    }
  }

  /// Checks if rewarded ad is currently cached and ready to show instantly
  bool get isRewardedAdReady => _rewardedAd != null && !_isExpired(_rewardedLoadedAt);

  /// Preloads rewarded ad if not already loaded or loading
  void preloadRewardedAd() {
    if (_rewardedAd == null && !_isRewardedLoading) {
      _rewardedRetryAttempts = 0; // explicit request re-arms paused retries
    }
    _loadRewardedAd();
  }

  /// Shows a rewarded ad. If one is cached it plays instantly; otherwise a small
  /// loader is shown while one is fetched. Exactly one of [onAdClosed] / [onAdFailed]
  /// is called once the flow ends, so callers can always reset their busy state.
  void showRewardedAd({
    required Function(RewardItem reward) onUserEarnedReward,
    VoidCallback? onAdClosed,
    VoidCallback? onAdFailed,
    String? customOfflineMessage,
  }) async {
    var finished = false;
    void fail({bool notify = true}) {
      if (finished) return;
      finished = true;
      _isPreparingRewardedAd = false;
      if (notify) _showAdUnavailableMessage();
      onAdFailed?.call();
    }

    if (_isShowingFullScreenAd || _isPreparingRewardedAd) {
      if (!finished) {
        finished = true;
        onAdFailed?.call();
      }
      return;
    }
    _isPreparingRewardedAd = true;

    // Instant offline check: Never show the blocking loader if offline
    final hasInternet = await checkInternetConnection();
    if (!hasInternet) {
      fail(notify: false);
      InternetRequiredDialog.show(
        title: 'Internet Required',
        message: customOfflineMessage ??
            'An internet connection is required to watch the ad. Please connect to the internet and try again.',
      );
      return;
    }

    if (rewardedAdUnitId.isEmpty) {
      fail();
      return;
    }

    if (!_consentChecked) {
      await _ensureConsent();
    }
    if (!_canRequestAds) {
      fail();
      return;
    }

    if (!_isInitialized) {
      try {
        await _ensureMobileAdsInitialized();
        loadHomeBanner();
        loadGameBanner();
        _loadInterstitialAd();
      } catch (_) {
        fail();
        return;
      }
    }

    void present() {
      if (finished) return;
      finished = true;
      _isPreparingRewardedAd = false;
      _displayCachedRewardedAd(
        onUserEarnedReward: onUserEarnedReward,
        onAdClosed: onAdClosed,
        onAdFailed: onAdFailed,
      );
    }

    if (isRewardedAdReady) {
      present();
      return;
    }

    debugPrint('AdsService: Rewarded ad not cached, fetching on demand...');
    late final Timer timeoutTimer;
    late final VoidCallback closeLoader;

    void onLoadResult(bool loaded) {
      if (finished) return; // timed out or cancelled; the ad stays cached for next tap
      timeoutTimer.cancel();
      closeLoader();
      if (loaded && isRewardedAdReady) {
        present();
      } else {
        fail();
      }
    }

    closeLoader = _showAdLoader(
      onUserDismissed: () {
        if (finished) return;
        timeoutTimer.cancel();
        _rewardedLoadWaiters.remove(onLoadResult);
        fail(notify: false);
      },
    );

    timeoutTimer = Timer(_rewardedOnDemandTimeout, () {
      _rewardedLoadWaiters.remove(onLoadResult);
      closeLoader();
      fail();
    });

    _rewardedLoadWaiters.add(onLoadResult);
    _rewardedRetryAttempts = 0;
    _loadRewardedAd(); // no-op if a load is already in flight; we join it via the waiter
    if (!_isRewardedLoading && !isRewardedAdReady) {
      // Load could not even start (e.g. unit ID missing)
      _rewardedLoadWaiters.remove(onLoadResult);
      onLoadResult(false);
    }
  }

  void _displayCachedRewardedAd({
    required Function(RewardItem reward) onUserEarnedReward,
    VoidCallback? onAdClosed,
    VoidCallback? onAdFailed,
  }) {
    final adToShow = _rewardedAd;
    if (adToShow == null) {
      _showAdUnavailableMessage();
      onAdFailed?.call();
      return;
    }
    _rewardedAd = null; // Clear immediately to prevent double presentation
    _isShowingFullScreenAd = true;

    var rewarded = false;
    adToShow.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _onFullScreenAdClosed();
        _loadRewardedAd();
        onAdClosed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdsService: Rewarded ad failed to show: $error');
        ad.dispose();
        _isShowingFullScreenAd = false;
        _loadRewardedAd();
        _showAdUnavailableMessage();
        onAdFailed?.call();
      },
    );

    try {
      adToShow.show(onUserEarnedReward: (adWithoutView, reward) {
        if (rewarded) return; // guard against duplicate SDK callbacks
        rewarded = true;
        onUserEarnedReward(reward);
      });
    } catch (e) {
      debugPrint('AdsService: Error showing rewarded ad: $e');
      adToShow.dispose();
      _isShowingFullScreenAd = false;
      _loadRewardedAd();
      if (_gameBanner.activeMounts > 0) {
        ensureGameBannerLoaded();
      }
      _showAdUnavailableMessage();
      onAdFailed?.call();
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  bool _isExpired(DateTime? loadedAt) =>
      loadedAt == null || DateTime.now().difference(loadedAt) > _fullScreenAdMaxAge;

  void _onFullScreenAdClosed() {
    _isShowingFullScreenAd = false;
    _lastFullScreenAdClosedAt = DateTime.now();
    if (_gameBanner.activeMounts > 0) {
      ensureGameBannerLoaded();
    }
  }

  void _showAdUnavailableMessage() {
    if (Get.isSnackbarOpen) return;
    Get.snackbar(
      'Ad Not Available',
      'No ad is ready right now. Please check your internet connection and try again shortly.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF143767),
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  /// Shows the loader and returns a function that closes exactly that dialog.
  VoidCallback _showAdLoader({VoidCallback? onUserDismissed}) {
    final navigator = Get.key.currentState;
    final context = Get.overlayContext ?? Get.context;
    if (navigator == null || context == null) return () {};

    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (_) => const PopScope(
        canPop: true,
        child: _AdLoaderDialog(),
      ),
    );
    var closed = false;
    route.popped.then((_) {
      if (!closed) {
        closed = true;
        onUserDismissed?.call();
      }
    });
    navigator.push(route);

    return () {
      if (closed) return;
      closed = true;
      try {
        if (route.isActive) {
          navigator.removeRoute(route);
        }
      } catch (e) {
        debugPrint('AdsService: Safe route removal notice: $e');
      }
    };
  }

  @override
  void onClose() {
    _isDisposed = true;
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _homeBanner.disposeAll();
    _gameBanner.disposeAll();
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    super.onClose();
  }
}

/// Mutable state for one banner placement.
class _BannerSlotState {
  _BannerSlotState(this.name, {this.continuousOnScreen = false});

  final String name;
  final bool continuousOnScreen;

  BannerAd? ad;
  BannerAd? pendingAd;
  final RxBool isLoaded = false.obs;
  final RxInt version = 0.obs;
  bool isLoading = false;
  DateTime? loadingStartedAt;
  int retryAttempts = 0;
  DateTime? nextAttemptAt;
  DateTime? loadedAt;
  bool wasOpened = false;
  bool hadMountedView = false;
  bool isDisposed = false;

  int activeMounts = 0;
  Timer? retryTimer;
  Timer? refreshTimer;

  /// The mounted [_BannerAdSlot] currently allowed to render the AdWidget.
  /// A BannerAd may only be in the widget tree once; during route transitions two
  /// screens can briefly coexist, which otherwise throws "AdWidget is already in the Widget tree".
  final Rxn<Object> owner = Rxn<Object>();

  void disposeAll() {
    isDisposed = true;
    retryTimer?.cancel();
    retryTimer = null;
    refreshTimer?.cancel();
    refreshTimer = null;
    pendingAd?.dispose();
    pendingAd = null;
    ad?.dispose();
    ad = null;
    isLoaded.value = false;
    isLoading = false;
    loadingStartedAt = null;
  }
}

class _BannerAdSlot extends StatefulWidget {
  const _BannerAdSlot({
    required this.slot,
    this.onMounted,
    this.onAllUnmounted,
  });

  final _BannerSlotState slot;
  final VoidCallback? onMounted;
  final VoidCallback? onAllUnmounted;

  @override
  State<_BannerAdSlot> createState() => _BannerAdSlotState();
}

class _BannerAdSlotState extends State<_BannerAdSlot> {
  final Object _token = Object();

  @override
  void initState() {
    super.initState();
    widget.slot.activeMounts++;
    widget.slot.owner.value ??= _token;
    widget.onMounted?.call();
  }

  @override
  void dispose() {
    final slot = widget.slot;
    slot.activeMounts = (slot.activeMounts - 1).clamp(0, 999);
    slot.hadMountedView = true;
    if (slot.owner.value == _token) {
      // Defer: changing an Rx during unmount would rebuild another widget while the tree is locked.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!slot.isDisposed && slot.owner.value == _token) {
          slot.owner.value = null;
        }
      });
    }
    if (slot.activeMounts == 0) {
      widget.onAllUnmounted?.call();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slot = widget.slot;
    return Obx(() {
      final owner = slot.owner.value;
      final loaded = slot.isLoaded.value;
      final _ = slot.version.value;
      final ad = slot.ad;

      if (owner == null) {
        // Previous owner went away; claim the banner after this frame.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !slot.isDisposed) slot.owner.value ??= _token;
        });
        return const SizedBox.shrink();
      }
      if (owner != _token || !loaded || ad == null) {
        return const SizedBox.shrink();
      }

      return Center(
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
          decoration: BoxDecoration(
            color: const Color(0xFF061120).withValues(alpha: 0.92),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: 0.16),
                width: 1,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 2),
                child: Text(
                  'ADVERTISEMENT',
                  style: TextStyle(
                    fontSize: 7.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: Colors.white54,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
              SizedBox(
                width: ad.size.width.toDouble(),
                height: ad.size.height.toDouble(),
                // Key by ad instance so a reloaded banner gets a fresh AdWidget.
                child: AdWidget(key: ObjectKey(ad), ad: ad),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _AdLoaderDialog extends StatelessWidget {
  const _AdLoaderDialog();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF0C2448).withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF00E5FF), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.3),
              blurRadius: 20,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00E5FF)),
              ),
            ),
            const SizedBox(width: 14),
            const Text(
              'Opening Video Ad...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white70,
                  size: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
