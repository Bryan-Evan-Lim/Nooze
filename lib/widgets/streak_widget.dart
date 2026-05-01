// lib/widgets/streak_widget.dart
import 'package:flutter/material.dart';
import '../models/streak.dart';
import '../theme.dart';

class StreakWidget extends StatefulWidget {
  final StreakData streak;
  final VoidCallback? onTap;
  const StreakWidget({super.key, required this.streak, this.onTap});

  @override
  State<StreakWidget> createState() => _StreakWidgetState();
}

class _StreakWidgetState extends State<StreakWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowCtrl;
  late Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(
      begin: 0.85,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.streak;
    final hasStreak = s.currentStreak > 0;

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _glowAnim,
        builder: (_, child) => Container(
          decoration: BoxDecoration(
            color: NoozeTheme.accent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: hasStreak
                ? [
                    BoxShadow(
                      color: NoozeTheme.accent.withValues(
                        alpha: _glowAnim.value * 0.4,
                      ),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [],
          ),
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Top row
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    widget.streak.streakEmoji,
                    style: const TextStyle(fontSize: 42),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${widget.streak.currentStreak}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 56,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -3,
                              height: 1,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8, left: 6),
                            child: Text(
                              'day streak',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        widget.streak.streakMessage,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _statChip(
                        '🏆',
                        '${widget.streak.longestStreak}d',
                        'best',
                      ),
                      const SizedBox(height: 6),
                      _statChip(
                        '✅',
                        '${widget.streak.totalDismissals}',
                        'total',
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.15)),
              const SizedBox(height: 14),

              // Weekly dots — only marks actual dismissal days
              _WeeklyDots(streak: widget.streak),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statChip(String emoji, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: Colors.white60, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyDots extends StatelessWidget {
  final StreakData streak;
  const _WeeklyDots({required this.streak});

  @override
  Widget build(BuildContext context) {
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Find the Monday of the current week
    final mondayOfWeek = today.subtract(Duration(days: today.weekday - 1));

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(7, (i) {
        // Each dot represents a specific calendar day this week
        final dotDay = mondayOfWeek.add(Duration(days: i));
        final isToday = dotDay == today;
        final isFuture = dotDay.isAfter(today);

        // A day is filled (🔥) only if:
        // 1. It is today or in the past
        // 2. The last dismissal was on that day OR within the streak window
        bool filled = false;
        if (!isFuture && streak.lastDismissed != null) {
          final lastDay = DateTime(
            streak.lastDismissed!.year,
            streak.lastDismissed!.month,
            streak.lastDismissed!.day,
          );
          // Days within the current streak, counting backwards from lastDismissed
          final daysFromLast = lastDay.difference(dotDay).inDays;
          filled =
              daysFromLast >= 0 &&
              daysFromLast < streak.currentStreak &&
              !dotDay.isAfter(lastDay);
        }

        return Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled
                    ? Colors.white
                    : isFuture
                    ? Colors.transparent
                    : Colors.white.withValues(alpha: 0.12),
                border: isToday && !filled
                    ? Border.all(color: Colors.white54, width: 1.5)
                    : null,
              ),
              child: filled
                  ? const Center(
                      child: Text('🔥', style: TextStyle(fontSize: 14)),
                    )
                  : isFuture
                  ? null
                  : Center(
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withValues(alpha: 0.3),
                        size: 13,
                      ),
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              dayLabels[i],
              style: TextStyle(
                color: filled
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.4),
                fontSize: 10,
                fontWeight: filled ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        );
      }),
    );
  }
}
