// lib/services/pro_service.dart
//
// Handles:
//   • Nooze Pro monthly/yearly subscription via in_app_purchase
//   • Rewarded video ads via google_mobile_ads
//   • "Watch ad for 24h Pro" reward logic
//
// BEFORE PUBLISHING:
//   1. Replace _kAdUnitIdRewarded with your real AdMob rewarded unit ID
//   2. Replace _kProductMonthly / _kProductYearly with your Play Console product IDs
//   3. Replace the AdMob app ID in AndroidManifest.xml

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Product IDs (match exactly what you create in Google Play / App Store) ──
const _kProductMonthly = 'nooze_pro_monthly';
const _kProductYearly = 'nooze_pro_yearly';

// ── AdMob IDs — TEST IDs (safe to use during development) ───────────────────
// Replace with real IDs before publishing to stores
// Test IDs — replace before publishing
const _kAdUnitIdRewarded = 'ca-app-pub-3940256099942544/5224354917';

const _kAdUnitIdBanner = 'ca-app-pub-3940256099942544/6300978111';

// SharedPreferences keys
const _kIsPro = 'is_pro';
const _kAdProExpiry = 'ad_pro_expiry_ms'; // epoch ms when ad-reward expires

class ProService {
  static final ProService _instance = ProService._internal();
  factory ProService() => _instance;
  ProService._internal();

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;

  bool _isPro = false;
  bool _adProActive = false;
  bool _adsInitialized = false;

  RewardedAd? _rewardedAd;
  BannerAd? _bannerAd;
  bool _rewardedLoading = false;

  final _proController = StreamController<bool>.broadcast();
  Stream<bool> get proStream => _proController.stream;
  bool get isPro => _isPro || _adProActive;

  // ── Init ───────────────────────────────────────────────────────

  Future<void> initialize() async {
    await _loadFromPrefs();
    await _initAds();
    await _initIap();
    _loadRewardedAd();
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _isPro = prefs.getBool(_kIsPro) ?? false;

    // Check if ad-granted pro is still valid
    final expiry = prefs.getInt(_kAdProExpiry) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    _adProActive = expiry > now;

    _proController.add(isPro);
  }

  Future<void> _initAds() async {
    if (_adsInitialized) return;
    await MobileAds.instance.initialize();
    _adsInitialized = true;
    debugPrint('[Ads] MobileAds initialized');
  }

  Future<void> _initIap() async {
    final available = await _iap.isAvailable();
    if (!available) {
      debugPrint('[IAP] Store not available');
      return;
    }

    // Listen for purchase updates
    _purchaseSub = _iap.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (e) => debugPrint('[IAP] Error: $e'),
    );

    // Restore any existing purchases
    await _iap.restorePurchases();
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        if (purchase.productID == _kProductMonthly ||
            purchase.productID == _kProductYearly) {
          await _grantPro();
        }
        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
      } else if (purchase.status == PurchaseStatus.error) {
        debugPrint('[IAP] Purchase error: ${purchase.error?.message}');
      }
    }
  }

  Future<void> _grantPro() async {
    _isPro = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsPro, true);
    _proController.add(true);
    debugPrint('[Pro] Pro granted via purchase');
  }

  // ── Subscription purchase ───────────────────────────────────────

  Future<bool> buyMonthly() => _buyProduct(_kProductMonthly);
  Future<bool> buyYearly() => _buyProduct(_kProductYearly);

  Future<bool> _buyProduct(String productId) async {
    final available = await _iap.isAvailable();
    if (!available) return false;

    final response = await _iap.queryProductDetails({productId});
    if (response.productDetails.isEmpty) {
      debugPrint('[IAP] Product not found: $productId');
      return false;
    }

    final purchaseParam = PurchaseParam(
      productDetails: response.productDetails.first,
    );
    return await _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> restorePurchases() async {
    await _iap.restorePurchases();
  }

  // ── Rewarded ads ────────────────────────────────────────────────

  void _loadRewardedAd() {
    if (_rewardedLoading) return;
    _rewardedLoading = true;
    RewardedAd.load(
      adUnitId: _kAdUnitIdRewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _rewardedLoading = false;
          debugPrint('[Ads] Rewarded ad loaded');
        },
        onAdFailedToLoad: (err) {
          _rewardedLoading = false;
          debugPrint('[Ads] Rewarded ad failed: $err');
          // Retry after 30s
          Future.delayed(const Duration(seconds: 30), _loadRewardedAd);
        },
      ),
    );
  }

  /// Show rewarded ad. On reward → grants 24h Pro access.
  /// Returns true if ad was shown, false if not ready.
  Future<bool> showRewardedAd(BuildContext context) async {
    if (_rewardedAd == null) {
      debugPrint('[Ads] Rewarded ad not ready yet');
      return false;
    }

    bool rewarded = false;
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd(); // preload next
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd();
      },
    );

    await _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) async {
        rewarded = true;
        await _grantAdPro();
      },
    );

    return rewarded;
  }

  Future<void> _grantAdPro() async {
    // Grant 24 hours of Pro access
    final expiry = DateTime.now()
        .add(const Duration(hours: 24))
        .millisecondsSinceEpoch;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kAdProExpiry, expiry);
    _adProActive = true;
    _proController.add(true);
    debugPrint('[Ads] 24h Pro granted via rewarded ad');
  }

  /// How many hours remain on ad-granted pro (0 if expired)
  Future<int> adProHoursRemaining() async {
    final prefs = await SharedPreferences.getInstance();
    final expiry = prefs.getInt(_kAdProExpiry) ?? 0;
    final diff = expiry - DateTime.now().millisecondsSinceEpoch;
    return diff > 0 ? (diff / 3600000).ceil() : 0;
  }

  bool get rewardedAdReady => _rewardedAd != null;

  // ── Banner ad ───────────────────────────────────────────────────

  BannerAd createBannerAd() {
    _bannerAd?.dispose();
    _bannerAd = BannerAd(
      adUnitId: _kAdUnitIdBanner,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => debugPrint('[Ads] Banner loaded'),
        onAdFailedToLoad: (_, err) => debugPrint('[Ads] Banner failed: $err'),
      ),
    )..load();
    return _bannerAd!;
  }

  void disposeBanner() {
    _bannerAd?.dispose();
    _bannerAd = null;
  }

  void dispose() {
    _purchaseSub?.cancel();
    _rewardedAd?.dispose();
    _bannerAd?.dispose();
    _proController.close();
  }
}
