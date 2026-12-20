import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/ad_config.dart';

class AdService {
  AdService._();
  static final AdService instance = AdService._();

  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  int _roundsSinceInterstitial = 0;

  Future<void> init() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await MobileAds.instance.initialize();
      _loadInterstitial();
      _loadRewarded();
    } catch (_) {}
  }

  BannerAd? createBanner({required VoidCallback onLoaded}) {
    if (kIsWeb || !Platform.isAndroid || AdConfig.bannerId.isEmpty) return null;
    final b = BannerAd(
      adUnitId: AdConfig.bannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => onLoaded(),
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    );
    b.load();
    return b;
  }

  void _loadInterstitial() {
    if (AdConfig.interstitialId.isEmpty) return;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) => _interstitial = null,
      ),
    );
  }

  void _loadRewarded() {
    if (AdConfig.rewardedId.isEmpty) return;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewarded = ad,
        onAdFailedToLoad: (_) => _rewarded = null,
      ),
    );
  }

  void maybeShowInterstitial() {
    _roundsSinceInterstitial++;
    if (_roundsSinceInterstitial < 2 || _interstitial == null) {
      if (_interstitial == null) _loadInterstitial();
      return;
    }
    _roundsSinceInterstitial = 0;
    _interstitial!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitial = null;
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _interstitial = null;
        _loadInterstitial();
      },
    );
    _interstitial!.show();
  }

  void showRewarded({required VoidCallback onEarned}) {
    if (_rewarded == null) {
      _loadRewarded();
      onEarned();
      return;
    }
    bool got = false;
    _rewarded!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewarded = null;
        _loadRewarded();
        if (got) onEarned();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _rewarded = null;
        _loadRewarded();
        onEarned();
      },
    );
    _rewarded!.show(onUserEarnedReward: (_, __) => got = true);
  }
}
