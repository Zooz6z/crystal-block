import 'dart:io';

/// Google AdMob Configuration.
/// Uses official Google Test Ad Unit IDs by default so your APK builds and
/// displays test ads immediately without risking an AdMob policy violation.
/// Replace with your production AdMob IDs before publishing to Google Play.
class AdConfig {
  static const bool useTestAds = true;

  // Replace with your real AdMob Unit IDs when ready to publish
  static const String _prodBannerAndroid = 'ca-app-pub-XXXXXXXXXXXXXXXX/1111111111';
  static const String _prodInterstitialAndroid = 'ca-app-pub-XXXXXXXXXXXXXXXX/2222222222';
  static const String _prodRewardedAndroid = 'ca-app-pub-XXXXXXXXXXXXXXXX/3333333333';

  // Official Google Android Test IDs
  static const String _testBannerAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';

  static String get bannerAdUnitId {
    if (!Platform.isAndroid) return '';
    return useTestAds ? _testBannerAndroid : _prodBannerAndroid;
  }

  static String get interstitialAdUnitId {
    if (!Platform.isAndroid) return '';
    return useTestAds ? _testInterstitialAndroid : _prodInterstitialAndroid;
  }

  static String get rewardedAdUnitId {
    if (!Platform.isAndroid) return '';
    return useTestAds ? _testRewardedAndroid : _prodRewardedAndroid;
  }
}
