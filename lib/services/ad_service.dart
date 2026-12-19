import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/ad_config.dart';

class AdService {
  AdService._();
  static final AdService instance = AdService._();

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  int _stagesSinceInterstitial = 0;

  Future<void> initialize() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await MobileAds.instance.initialize();
      _loadInterstitial();
      _loadRewarded();
    } catch (_) {}
  }

  BannerAd? createBannerAd({required VoidCallback onLoaded}) {
    if (kIsWeb || !Platform.isAndroid || AdConfig.bannerAdUnitId.isEmpty) return null;
    final banner = BannerAd(
      adUnitId: AdConfig.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => onLoaded(),
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    );
    banner.load();
    return banner;
  }

  void _loadInterstitial() {
    if (AdConfig.interstitialAdUnitId.isEmpty) return;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
  }

  void _loadRewarded() {
    if (AdConfig.rewardedAdUnitId.isEmpty) return;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (_) => _rewardedAd = null,
      ),
    );
  }

  /// Shows an interstitial ad only once every 2 completed stages (retention-friendly).
  void maybeShowInterstitialAfterStage() {
    _stagesSinceInterstitial++;
    if (_stagesSinceInterstitial < 2) return;
    if (_interstitialAd == null) {
      _loadInterstitial();
      return;
    }
    _stagesSinceInterstitial = 0;
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _interstitialAd = null;
        _loadInterstitial();
      },
    );
    _interstitialAd!.show();
  }

  /// Shows a Rewarded Video Ad; falls back gracefully if offline so the user is never blocked.
  void showRewardedAd({required VoidCallback onRewardEarned}) {
    if (_rewardedAd == null) {
      _loadRewarded();
      onRewardEarned();
      return;
    }
    bool rewarded = false;
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewarded();
        if (rewarded) onRewardEarned();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewarded();
        onRewardEarned();
      },
    );
    _rewardedAd!.show(
      onUserEarnedReward: (_, __) => rewarded = true,
    );
  }
}
