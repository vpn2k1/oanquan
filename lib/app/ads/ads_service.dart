import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Google Mobile Ads (AdMob): khởi tạo, banner (BannerAdBox), interstitial cuối ván.
abstract final class AdsService {
  /// Ad unit ID thử nghiệm của Google; thay bằng ID thật khi phát hành.
  static String get bannerUnitId {
    if (Platform.isIOS) return 'ca-app-pub-6166003229705732/7518887502';
    return 'ca-app-pub-6166003229705732/3836014550';
  }

  static String get interstitialUnitId {
    if (Platform.isIOS) return 'ca-app-pub-6166003229705732/9023540862';
    return 'ca-app-pub-6166003229705732/9598255938';
  }

  /// Tạm tắt quảng cáo; bật lại (`true`) khi đã có AdMob ID thật.
  static bool enabled = false;

  static String get rewardedInterstitialUnitId {
    if (Platform.isIOS) return 'ca-app-pub-6166003229705732/4505711356';
    return 'ca-app-pub-6166003229705732/3616522704';
  }

  static bool get supported =>
      enabled && !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static Future<void> init() async {
    if (!supported) return;
    try {
      await MobileAds.instance.initialize();
      loadInterstitial();
      loadRewarded();
    } on Object {
      // Không để lỗi quảng cáo chặn mở app.
    }
  }

  static InterstitialAd? _interstitial;
  static int _games = 0;
  static DateTime? _lastShown;

  /// Cứ 3 ván mới được hiện 1 lần, và cách lần trước ≥ 3 phút.
  static bool shouldShow(int games, DateTime? last, DateTime now) {
    if (games < 3) return false;
    return last == null || now.difference(last) >= const Duration(minutes: 3);
  }

  static void loadInterstitial() {
    if (!supported || _interstitial != null) return;
    InterstitialAd.load(
      adUnitId: interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) {},
      ),
    );
  }

  /// Gọi khi hết ván; `onDone` luôn được gọi (kể cả khi không hiện/lỗi).
  /// `force`: bỏ qua giới hạn tần suất (ván chơi với người).
  static void maybeShowInterstitial(VoidCallback onDone, {bool force = false}) {
    _games++;
    final ad = _interstitial;
    if (ad == null ||
        !(force || shouldShow(_games, _lastShown, DateTime.now()))) {
      loadInterstitial();
      onDone();
      return;
    }
    _interstitial = null;
    _games = 0;
    _lastShown = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadInterstitial();
        onDone();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        loadInterstitial();
        onDone();
      },
    );
    ad.show();
  }

  static RewardedInterstitialAd? _rewarded;

  static void loadRewarded() {
    if (!supported || _rewarded != null) return;
    RewardedInterstitialAd.load(
      adUnitId: rewardedInterstitialUnitId,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
        onAdLoaded: (ad) => _rewarded = ad,
        onAdFailedToLoad: (_) {},
      ),
    );
  }

  /// Chỉ trả `true` khi SDK xác nhận người dùng đã nhận thưởng.
  static Future<bool> showRewarded() async {
    final ad = _rewarded;
    if (ad == null) {
      loadRewarded();
      return false;
    }
    _rewarded = null;
    var earned = false;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        closed.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        closed.complete();
      },
    );
    ad.show(onUserEarnedReward: (_, _) => earned = true);
    await closed.future;
    loadRewarded();
    return earned;
  }
}
