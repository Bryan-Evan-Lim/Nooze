// lib/screens/progress_screen.dart
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../models/streak.dart';
import '../services/database_service.dart';
import '../services/pro_service.dart';
import '../services/user_preferences.dart';
import '../theme.dart';
import '../widgets/streak_widget.dart';
import 'pro_screen.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with SingleTickerProviderStateMixin {
  StreakData _streak = const StreakData();
  String _name = '';
  bool _loading = true;
  late TabController _tabCtrl;

  final _pro = ProService();
  BannerAd? _bannerAd;
  bool _bannerReady = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
    _pro.initialize().then((_) => _loadBanner());
  }

  Future<void> _load() async {
    final streak = await DatabaseService().getStreak();
    final name = await UserPreferences().userName;
    if (mounted)
      setState(() {
        _streak = streak;
        _name = name;
        _loading = false;
      });
  }

  void _loadBanner() {
    if (_pro.isPro) return; // No ads for Pro users
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111',
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _bannerReady = true);
        },
        onAdFailedToLoad: (_, err) {
          if (mounted) setState(() => _bannerReady = false);
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _pro.disposeBanner();
    super.dispose();
  }

  Future<void> _resetStreak() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset streak?'),
        content: const Text('This clears all streak data permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Reset',
              style: TextStyle(color: NoozeTheme.coral),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseService().saveStreak(const StreakData());
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NoozeTheme.background,
      appBar: AppBar(
        backgroundColor: NoozeTheme.background,
        title: Text(_name.isNotEmpty ? '$_name\'s Progress' : 'Progress'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            color: NoozeTheme.textSecondary,
            onPressed: _loading ? null : _resetStreak,
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: NoozeTheme.accent,
          indicatorWeight: 3,
          labelColor: NoozeTheme.accent,
          unselectedLabelColor: NoozeTheme.textSecondary,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: 'STATS'),
            Tab(text: 'MILESTONES'),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: NoozeTheme.accent),
            )
          : Column(
              children: [
                // Banner ad (non-Pro users)
                if (_bannerReady && _bannerAd != null && !_pro.isPro)
                  Container(
                    height: 50,
                    color: NoozeTheme.surface,
                    child: AdWidget(ad: _bannerAd!),
                  ),
                Expanded(
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _StatsTab(streak: _streak, pro: _pro, onReload: _load),
                      _MilestonesTab(streak: _streak),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

// ── STATS TAB ─────────────────────────────────────────────────────────────────

class _StatsTab extends StatelessWidget {
  final StreakData streak;
  final ProService pro;
  final VoidCallback onReload;

  const _StatsTab({
    required this.streak,
    required this.pro,
    required this.onReload,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => onReload(),
      color: NoozeTheme.accent,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Streak widget
            StreakWidget(streak: streak),

            const SizedBox(height: 20),

            // Quote / Bible verse card
            _DailyInspirationCard(total: streak.totalDismissals),

            const SizedBox(height: 20),

            // Stats grid
            _sectionHeader('Your Numbers'),
            const SizedBox(height: 12),
            Row(
              children: [
                _StatCard(
                  '🔥',
                  'Current\nStreak',
                  '${streak.currentStreak}',
                  'days',
                  NoozeTheme.coral,
                ),
                const SizedBox(width: 12),
                _StatCard(
                  '🏆',
                  'Longest\nStreak',
                  '${streak.longestStreak}',
                  'days',
                  const Color(0xFFFFB300),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _StatCard(
                  '✅',
                  'Tasks\nCompleted',
                  '${streak.totalDismissals}',
                  'total',
                  NoozeTheme.success,
                ),
                const SizedBox(width: 12),
                _StatCard(
                  '📅',
                  'Last\nWake',
                  _fmtDate(streak.lastDismissed),
                  '',
                  NoozeTheme.accentMid,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Pro card
            _ProCard(pro: pro, onReload: onReload),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String t) => Text(
    t.toUpperCase(),
    style: const TextStyle(
      color: NoozeTheme.textSecondary,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.8,
    ),
  );

  String _fmtDate(DateTime? dt) {
    if (dt == null) return '—';
    const mo = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${mo[dt.month - 1]} ${dt.day}';
  }
}

// ── MILESTONES TAB ────────────────────────────────────────────────────────────

class _MilestonesTab extends StatelessWidget {
  final StreakData streak;
  const _MilestonesTab({required this.streak});

  static const _milestones = [
    (
      1,
      '🌱',
      'First Rise',
      'You woke up for the first time!',
      Color(0xFF4CAF50),
    ),
    (3, '🔥', 'On Fire', '3 days in a row. Keep going!', Color(0xFFFF5722)),
    (7, '⚡', 'Week Warrior', 'A full week of crushing it.', Color(0xFF9C27B0)),
    (
      14,
      '💪',
      'Iron Will',
      'Two weeks. You\'re unstoppable.',
      Color(0xFF2196F3),
    ),
    (
      21,
      '🧠',
      'Habit Formed',
      'Science says 21 days builds a habit.',
      Color(0xFF00BCD4),
    ),
    (
      30,
      '🚀',
      'Month Champion',
      '30 days — you\'ve transformed.',
      Color(0xFFFF9800),
    ),
    (50, '💎', 'Diamond Waker', '50 wakes. Elite tier.', Color(0xFF3F51B5)),
    (
      100,
      '👑',
      'Hall of Fame',
      '100 tasks — legendary status.',
      Color(0xFFFFD700),
    ),
    (
      200,
      '🌟',
      'Morning Legend',
      '200 mornings won. Incredible.',
      Color(0xFFE91E63),
    ),
    (
      365,
      '🏆',
      'Year of Mastery',
      'One full year. You are the alarm.',
      Color(0xFF2D3561),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: _milestones.length,
      itemBuilder: (_, i) {
        final m = _milestones[i];
        final (target, emoji, title, desc, color) = m;
        final achieved = streak.totalDismissals >= target;
        final progress = (streak.totalDismissals / target).clamp(0.0, 1.0);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: achieved
                ? color.withValues(alpha: 0.08)
                : NoozeTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: achieved
                  ? color.withValues(alpha: 0.35)
                  : NoozeTheme.divider,
              width: achieved ? 2 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Emoji in circle
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: achieved
                        ? color.withValues(alpha: 0.15)
                        : NoozeTheme.surfaceVariant,
                    shape: BoxShape.circle,
                    border: achieved
                        ? Border.all(
                            color: color.withValues(alpha: 0.4),
                            width: 2,
                          )
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      achieved ? emoji : '🔒',
                      style: TextStyle(
                        fontSize: 24,
                        color: achieved
                            ? null
                            : Colors.grey.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: achieved
                                    ? NoozeTheme.textPrimary
                                    : NoozeTheme.textSecondary,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (achieved)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'DONE',
                                style: TextStyle(
                                  color: color,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            )
                          else
                            Text(
                              '$target wakes',
                              style: const TextStyle(
                                color: NoozeTheme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        desc,
                        style: const TextStyle(
                          color: NoozeTheme.textSecondary,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                      if (!achieved) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 6,
                                  backgroundColor: NoozeTheme.divider,
                                  valueColor: AlwaysStoppedAnimation(color),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${streak.totalDismissals}/$target',
                              style: const TextStyle(
                                color: NoozeTheme.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── Daily inspiration card (quotes + Bible verses) ────────────────────────────

class _DailyInspirationCard extends StatelessWidget {
  final int total;
  const _DailyInspirationCard({required this.total});

  static const _inspirations = [
    // Motivational quotes
    ('The secret of getting ahead is getting started.', 'Mark Twain', false),
    ('Win the morning, win the day.', 'Tim Ferriss', false),
    (
      'Discipline is the bridge between goals and accomplishment.',
      'Jim Rohn',
      false,
    ),
    ('The early bird catches the worm.', 'Proverb', false),
    ('Every morning is a new beginning.', 'Unknown', false),
    (
      'You don\'t have to be great to start, but you have to start.',
      'Zig Ziglar',
      false,
    ),
    (
      'Success is the sum of small efforts, repeated daily.',
      'Robert Collier',
      false,
    ),
    (
      'Rise up, start fresh, see the bright opportunity in each new day.',
      'Unknown',
      false,
    ),
    // Bible verses
    (
      'This is the day that the Lord has made; let us rejoice and be glad in it.',
      'Psalm 118:24',
      true,
    ),
    (
      'I can do all things through Christ who strengthens me.',
      'Philippians 4:13',
      true,
    ),
    (
      'The Lord\'s mercies are new every morning; great is your faithfulness.',
      'Lamentations 3:22–23',
      true,
    ),
    (
      'Be strong and courageous. Do not be afraid; do not be discouraged.',
      'Joshua 1:9',
      true,
    ),
    ('Let all that you do be done in love.', '1 Corinthians 16:14', true),
    (
      'Trust in the Lord with all your heart and lean not on your own understanding.',
      'Proverbs 3:5',
      true,
    ),
    (
      'For I know the plans I have for you, plans to prosper you and not to harm you.',
      'Jeremiah 29:11',
      true,
    ),
    (
      'The steadfast love of the Lord never ceases; his mercies never come to an end.',
      'Lamentations 3:22',
      true,
    ),
    ('Be still and know that I am God.', 'Psalm 46:10', true),
    (
      'His compassions never fail. They are new every morning.',
      'Lamentations 3:22–23',
      true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final idx = DateTime.now().day % _inspirations.length;
    final (text, source, isBible) = _inspirations[idx];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isBible
            ? const Color(0xFFF5F0FF) // soft purple for Bible
            : NoozeTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isBible ? const Color(0xFFCDB4FF) : NoozeTheme.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(isBible ? '✝️' : '💬', style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Text(
                isBible ? 'Daily Verse' : 'Daily Motivation',
                style: TextStyle(
                  color: isBible
                      ? const Color(0xFF7C4DFF)
                      : NoozeTheme.accentMid,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '"$text"',
            style: const TextStyle(
              color: NoozeTheme.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              height: 1.5,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '— $source',
            style: TextStyle(
              color: isBible
                  ? const Color(0xFF7C4DFF)
                  : NoozeTheme.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Pro card with rewarded ad ─────────────────────────────────────────────────

class _ProCard extends StatefulWidget {
  final ProService pro;
  final VoidCallback onReload;
  const _ProCard({required this.pro, required this.onReload});
  @override
  State<_ProCard> createState() => _ProCardState();
}

class _ProCardState extends State<_ProCard> {
  bool _adLoading = false;
  int _adHours = 0;

  @override
  void initState() {
    super.initState();
    _loadHours();
  }

  Future<void> _loadHours() async {
    final h = await widget.pro.adProHoursRemaining();
    if (mounted) setState(() => _adHours = h);
  }

  Future<void> _watchAd() async {
    if (!widget.pro.rewardedAdReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ad not ready yet — try again shortly'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _adLoading = true);
    final rewarded = await widget.pro.showRewardedAd(context);
    await _loadHours();
    if (mounted) {
      setState(() => _adLoading = false);
      if (rewarded) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('🎉 24h Pro unlocked!'),
            backgroundColor: NoozeTheme.accent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pro.isPro && _adHours == 0) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2D3561), Color(0xFF5C6BC0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('⚡', style: TextStyle(fontSize: 18)),
              SizedBox(width: 6),
              Text(
                'Nooze Pro',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _adHours > 0
                ? '✅ Ad reward active — $_adHours hour\${_adHours != 1 ? "s" : ""} left'
                : 'Remove ads · Custom sounds · Analytics',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProScreen()),
                  ),
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'View Pro Plans',
                      style: TextStyle(
                        color: NoozeTheme.accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
              if (_adHours == 0) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: _adLoading ? null : _watchAd,
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: NoozeTheme.coral,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: _adLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Watch Ad',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String emoji, label, value, unit;
  final Color color;
  const _StatCard(this.emoji, this.label, this.value, this.unit, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          if (unit.isNotEmpty)
            Text(
              unit,
              style: const TextStyle(
                color: NoozeTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: NoozeTheme.textSecondary,
              fontSize: 11,
              height: 1.3,
            ),
          ),
        ],
      ),
    ),
  );
}
