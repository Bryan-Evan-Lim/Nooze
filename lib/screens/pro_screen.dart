// lib/screens/pro_screen.dart
// Full Pro upgrade screen — subscription tiers + watch ad for 24h option.

import 'package:flutter/material.dart';
import '../services/pro_service.dart';
import '../theme.dart';

class ProScreen extends StatefulWidget {
  const ProScreen({super.key});

  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  final _pro = ProService();
  bool _loading = false;
  int _adHoursLeft = 0;
  bool _selectedYearly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final h = await _pro.adProHoursRemaining();
    if (mounted) setState(() => _adHoursLeft = h);
  }

  Future<void> _subscribe() async {
    setState(() => _loading = true);
    try {
      final ok = _selectedYearly
          ? await _pro.buyYearly()
          : await _pro.buyMonthly();
      if (!ok && mounted) {
        _snack('Purchase could not be started. Try again.');
      }
    } catch (e) {
      if (mounted) _snack('Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _restore() async {
    setState(() => _loading = true);
    await _pro.restorePurchases();
    if (mounted) {
      setState(() => _loading = false);
      _snack('Purchases restored!');
    }
  }

  Future<void> _watchAd() async {
    if (!_pro.rewardedAdReady) {
      _snack('Ad not ready yet — try again in a moment');
      return;
    }
    setState(() => _loading = true);
    final rewarded = await _pro.showRewardedAd(context);
    if (mounted) {
      setState(() => _loading = false);
      if (rewarded) {
        await _load();
        _snack('🎉 24h Pro unlocked! Enjoy Nooze Pro!');
      } else {
        _snack('Ad not completed — no reward given');
      }
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: NoozeTheme.accent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _pro.proStream,
      initialData: _pro.isPro,
      builder: (context, snap) {
        final isPro = snap.data ?? false;
        return Scaffold(
          backgroundColor: NoozeTheme.background,
          appBar: AppBar(
            backgroundColor: NoozeTheme.background,
            title: const Text('Nooze Pro'),
            actions: [
              TextButton(
                onPressed: _loading ? null : _restore,
                child: const Text('Restore',
                    style: TextStyle(color: NoozeTheme.accentMid)),
              ),
            ],
          ),
          body: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: NoozeTheme.accent))
              : isPro
                  ? _buildProActive()
                  : _buildUpgrade(),
        );
      },
    );
  }

  // ── Already Pro ────────────────────────────────────────────────

  Widget _buildProActive() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2D3561), Color(0xFF5C6BC0)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified_rounded,
                color: Colors.white, size: 52),
          ),
          const SizedBox(height: 24),
          const Text('You\'re on Pro! ⚡',
              style: TextStyle(
                  color: NoozeTheme.textPrimary,
                  fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            _adHoursLeft > 0
                ? 'Ad reward active — ${ _adHoursLeft}h remaining'
                : 'Full Pro access active',
            style: const TextStyle(
                color: NoozeTheme.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 32),
          ..._proFeatures.map((f) => _featureTile(f.$1, f.$2, true)),
        ]),
      ),
    );
  }

  // ── Upgrade screen ─────────────────────────────────────────────

  Widget _buildUpgrade() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        // Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2D3561), Color(0xFF5C6BC0)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(children: [
            const Text('⚡', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 8),
            const Text('Nooze Pro',
                style: TextStyle(color: Colors.white, fontSize: 26,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('Wake up smarter. Every single day.',
                style: TextStyle(color: Colors.white70, fontSize: 14)),
          ]),
        ),

        const SizedBox(height: 24),

        // Features
        ..._proFeatures.map((f) => _featureTile(f.$1, f.$2, false)),

        const SizedBox(height: 24),

        // Plan toggle
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: NoozeTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: NoozeTheme.divider),
          ),
          child: Row(children: [
            _planTab('Monthly', '\$2.99', !_selectedYearly, () {
              setState(() => _selectedYearly = false);
            }),
            _planTab('Yearly', '\$19.99', _selectedYearly, () {
              setState(() => _selectedYearly = true);
            }, badge: 'SAVE 44%'),
          ]),
        ),

        const SizedBox(height: 16),

        // Subscribe button
        GestureDetector(
          onTap: _subscribe,
          child: Container(
            width: double.infinity, height: 58,
            decoration: BoxDecoration(
              color: NoozeTheme.accent,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Text(
              _selectedYearly
                  ? 'Start Yearly — \$19.99'
                  : 'Start Monthly — \$2.99',
              style: const TextStyle(
                  color: Colors.white, fontSize: 16,
                  fontWeight: FontWeight.w800),
            ),
          ),
        ),

        const SizedBox(height: 8),
        const Text('7-day free trial · Cancel anytime',
            style: TextStyle(
                color: NoozeTheme.textSecondary, fontSize: 12)),

        const SizedBox(height: 24),

        // Divider
        Row(children: [
          const Expanded(child: Divider(color: NoozeTheme.divider)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('OR', style: TextStyle(
                color: NoozeTheme.textSecondary.withOpacity(0.6),
                fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          const Expanded(child: Divider(color: NoozeTheme.divider)),
        ]),

        const SizedBox(height: 24),

        // Rewarded ad option
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: NoozeTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: NoozeTheme.divider),
          ),
          child: Column(children: [
            Row(children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: NoozeTheme.coralLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.ondemand_video_rounded,
                    color: NoozeTheme.coral, size: 26),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Watch an Ad',
                      style: TextStyle(
                          color: NoozeTheme.textPrimary,
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('Get 24h of Pro access — free',
                      style: TextStyle(
                          color: NoozeTheme.textSecondary, fontSize: 13)),
                ]),
              ),
            ]),

            const SizedBox(height: 16),

            if (_adHoursLeft > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: NoozeTheme.accentLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '✅ Ad reward active — $_adHoursLeft hour${_adHoursLeft != 1 ? "s" : ""} left',
                  style: const TextStyle(
                      color: NoozeTheme.accent,
                      fontWeight: FontWeight.w600, fontSize: 13),
                ),
              )
            else
              GestureDetector(
                onTap: _pro.rewardedAdReady ? _watchAd : null,
                child: Container(
                  width: double.infinity, height: 48,
                  decoration: BoxDecoration(
                    color: _pro.rewardedAdReady
                        ? NoozeTheme.coral
                        : NoozeTheme.divider,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.play_arrow_rounded,
                            color: Colors.white, size: 22),
                        const SizedBox(width: 6),
                        Text(
                          _pro.rewardedAdReady
                              ? 'Watch Ad (30s) → Get 24h Pro'
                              : 'Loading ad...',
                          style: TextStyle(
                              color: _pro.rewardedAdReady
                                  ? Colors.white
                                  : NoozeTheme.textSecondary,
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ]),
                ),
              ),
          ]),
        ),

        const SizedBox(height: 24),

        // Legal
        Text(
          'Subscriptions are billed through the App Store / Google Play. '
          'Cancel anytime. Terms apply.',
          style: TextStyle(
              color: NoozeTheme.textSecondary.withOpacity(0.6),
              fontSize: 11),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
      ]),
    );
  }

  Widget _planTab(String label, String price, bool selected,
      VoidCallback onTap, {String? badge}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? NoozeTheme.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(children: [
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 2),
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: selected ? Colors.white24 : NoozeTheme.accentLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(badge,
                    style: TextStyle(
                        color: selected
                            ? Colors.white
                            : NoozeTheme.accent,
                        fontSize: 9,
                        fontWeight: FontWeight.w900)),
              ),
            Text(label,
                style: TextStyle(
                    color: selected ? Colors.white : NoozeTheme.textSecondary,
                    fontSize: 13, fontWeight: FontWeight.w700)),
            Text(price,
                style: TextStyle(
                    color: selected ? Colors.white : NoozeTheme.textPrimary,
                    fontSize: 16, fontWeight: FontWeight.w900)),
            Text(selected && label == 'Yearly' ? 'per year' : 'per ${label.toLowerCase().replaceAll('ly', '')}',
                style: TextStyle(
                    color: selected ? Colors.white60 : NoozeTheme.textSecondary,
                    fontSize: 10)),
          ]),
        ),
      ),
    );
  }

  Widget _featureTile(String emoji, String text, bool active) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: active
                ? NoozeTheme.accentLight
                : NoozeTheme.surfaceVariant,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 18))),
        ),
        const SizedBox(width: 14),
        Text(text,
            style: const TextStyle(
                color: NoozeTheme.textPrimary,
                fontSize: 15, fontWeight: FontWeight.w500)),
        const Spacer(),
        Icon(Icons.check_circle_rounded,
            color: active ? NoozeTheme.success : NoozeTheme.divider,
            size: 20),
      ]),
    );
  }

  static const _proFeatures = [
    ('🎵', 'Custom alarm sounds'),
    ('📊', 'Detailed sleep analytics'),
    ('🎯', 'Custom task challenges'),
    ('🚫', 'Remove all ads'),
    ('📅', 'Unlimited alarm schedules'),
    ('🏆', 'Exclusive streak badges'),
  ];
}
