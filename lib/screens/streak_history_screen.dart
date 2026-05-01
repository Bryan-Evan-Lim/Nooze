// lib/screens/streak_history_screen.dart
import 'package:flutter/material.dart';
import '../models/streak.dart';
import '../services/database_service.dart';
import '../theme.dart';

class StreakHistoryScreen extends StatefulWidget {
  const StreakHistoryScreen({super.key});
  @override
  State<StreakHistoryScreen> createState() => _StreakHistoryScreenState();
}

class _StreakHistoryScreenState extends State<StreakHistoryScreen> {
  StreakData _streak = const StreakData();
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final s = await DatabaseService().getStreak();
    if (mounted) setState(() { _streak = s; _loading = false; });
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Reset streak?'),
      content: const Text('This clears all streak data. Cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset', style: TextStyle(color: NoozeTheme.coral))),
      ],
    ));
    if (ok == true) { await DatabaseService().saveStreak(const StreakData()); await _load(); }
  }

  String _fmt(DateTime dt) {
    const mo = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${mo[dt.month-1]} ${dt.day}';
  }

  List<(String, String, int)> get _milestones => [
    ('🌱','First Wake', 1), ('🔥','3-Day Streak', 3), ('⚡','7-Day Streak', 7),
    ('💪','14-Day Streak', 14), ('🚀','30-Day Streak', 30),
    ('👑','100 Tasks Done', 100), ('🌟','365-Day Streak', 365),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NoozeTheme.background,
      appBar: AppBar(
        backgroundColor: NoozeTheme.background,
        title: const Text('Streak'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Reset', onPressed: _loading ? null : _reset),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: NoozeTheme.accent))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                // Hero
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: NoozeTheme.accent, borderRadius: BorderRadius.circular(20)),
                  child: Column(children: [
                    Text(_streak.streakEmoji, style: const TextStyle(fontSize: 56)),
                    const SizedBox(height: 8),
                    Text('${_streak.currentStreak}', style: const TextStyle(
                        color: Colors.white, fontSize: 64,
                        fontWeight: FontWeight.w800, letterSpacing: -3)),
                    const Text('day streak', style: TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 6),
                    Text(_streak.streakMessage,
                        style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ]),
                ),

                const SizedBox(height: 16),

                // Stats grid
                Row(children: [
                  _statCard('🔥', 'Current', '${_streak.currentStreak}', 'days'),
                  const SizedBox(width: 12),
                  _statCard('🏆', 'Best', '${_streak.longestStreak}', 'days'),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  _statCard('✅', 'Total', '${_streak.totalDismissals}', 'tasks'),
                  const SizedBox(width: 12),
                  _statCard('📅', 'Last', _streak.lastDismissed != null ? _fmt(_streak.lastDismissed!) : '—', ''),
                ]),

                const SizedBox(height: 28),
                const Align(alignment: Alignment.centerLeft,
                    child: Text('MILESTONES', style: TextStyle(
                        color: NoozeTheme.textSecondary,
                        fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.8))),
                const SizedBox(height: 12),
                ..._milestones.map((m) {
                  final achieved = _streak.totalDismissals >= m.$3;
                  final progress = (_streak.totalDismissals / m.$3).clamp(0.0, 1.0);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: achieved ? NoozeTheme.accentLight : NoozeTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: achieved ? NoozeTheme.accent.withOpacity(0.3) : NoozeTheme.divider),
                    ),
                    child: Row(children: [
                      Text(m.$1, style: TextStyle(
                          fontSize: 24,
                          color: achieved ? null : Colors.grey.withOpacity(0.35))),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text(m.$2, style: TextStyle(
                              color: achieved ? NoozeTheme.textPrimary : NoozeTheme.textSecondary,
                              fontWeight: FontWeight.w600)),
                          Text(achieved ? '✓' : '${_streak.totalDismissals} / ${m.$3}',
                              style: TextStyle(
                                  color: achieved ? NoozeTheme.accent : NoozeTheme.textSecondary,
                                  fontWeight: FontWeight.w700, fontSize: 12)),
                        ]),
                        if (!achieved) ...[
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress, minHeight: 4,
                              backgroundColor: NoozeTheme.divider,
                              valueColor: const AlwaysStoppedAnimation(NoozeTheme.accent),
                            ),
                          ),
                        ],
                      ])),
                    ]),
                  );
                }),
                const SizedBox(height: 32),
              ]),
            ),
    );
  }

  Widget _statCard(String emoji, String label, String value, String unit) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NoozeTheme.surface, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: NoozeTheme.divider)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(
            color: NoozeTheme.accent, fontSize: 28,
            fontWeight: FontWeight.w800, letterSpacing: -1)),
        if (unit.isNotEmpty)
          Text(unit, style: const TextStyle(color: NoozeTheme.textSecondary, fontSize: 12)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(
            color: NoozeTheme.textSecondary, fontSize: 12)),
      ]),
    ),
  );
}
