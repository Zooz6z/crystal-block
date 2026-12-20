import 'dart:io';

class AdConfig {
  static const bool useTestAds = true;

  static const String _prodBanner = 'ca-app-pub-XXXXXXXXXXXXXXXX/1111111111';
  static const String _prodInterstitial = 'ca-app-pub-XXXXXXXXXXXXXXXX/2222222222';
  static const String _prodRewarded = 'ca-app-pub-XXXXXXXXXXXXXXXX/3333333333';

  static const String _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewarded = 'ca-app-pub-3940256099942544/5224354917';

  static String get bannerId => Platform.isAndroid ? (useTestAds ? _testBanner : _prodBanner) : '';
  static String get interstitialId => Platform.isAndroid ? (useTestAds ? _testInterstitial : _prodInterstitial) : '';
  static String get rewardedId => Platform.isAndroid ? (useTestAds ? _testRewarded : _prodRewarded) : '';
}
