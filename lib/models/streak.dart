// lib/models/streak.dart
class StreakData {
  final int currentStreak;
  final int longestStreak;
  final int totalDismissals;
  final DateTime? lastDismissed;

  const StreakData({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalDismissals = 0,
    this.lastDismissed,
  });

  String get streakMessage {
    if (currentStreak == 0) return 'Start your streak today!';
    if (currentStreak == 1) return 'Great start! Keep it going.';
    if (currentStreak < 7) return '$currentStreak days strong 🔥';
    if (currentStreak < 30) return 'Unstoppable! $currentStreak days 🚀';
    return 'Legend status: $currentStreak days 👑';
  }

  String get streakEmoji {
    if (currentStreak == 0) return '😴';
    if (currentStreak < 3) return '🌱';
    if (currentStreak < 7) return '🔥';
    if (currentStreak < 14) return '⚡';
    if (currentStreak < 30) return '🚀';
    return '👑';
  }

  Map<String, dynamic> toMap() => {
    'current_streak': currentStreak,
    'longest_streak': longestStreak,
    'total_dismissals': totalDismissals,
    'last_dismissed': lastDismissed?.toIso8601String(),
  };

  factory StreakData.fromMap(Map<String, dynamic> m) => StreakData(
    currentStreak: m['current_streak'] as int? ?? 0,
    longestStreak: m['longest_streak'] as int? ?? 0,
    totalDismissals: m['total_dismissals'] as int? ?? 0,
    lastDismissed: m['last_dismissed'] != null
        ? DateTime.tryParse(m['last_dismissed'] as String)
        : null,
  );

  /// Called once per alarm dismissal. Rules:
  /// - Same calendar day → streak stays the same (don't double-count)
  /// - Next calendar day → streak +1
  /// - Gap of 2+ days → streak resets to 1
  StreakData incrementStreak() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int newStreak;
    if (lastDismissed == null) {
      // First ever dismissal
      newStreak = 1;
    } else {
      final lastDay = DateTime(
        lastDismissed!.year,
        lastDismissed!.month,
        lastDismissed!.day,
      );
      final diff = today.difference(lastDay).inDays;

      if (diff == 0) {
        // Already dismissed today — don't increment streak, just count total
        return StreakData(
          currentStreak: currentStreak,
          longestStreak: longestStreak,
          totalDismissals: totalDismissals + 1,
          lastDismissed: now,
        );
      } else if (diff == 1) {
        // Consecutive day
        newStreak = currentStreak + 1;
      } else {
        // Streak broken
        newStreak = 1;
      }
    }

    return StreakData(
      currentStreak: newStreak,
      longestStreak: newStreak > longestStreak ? newStreak : longestStreak,
      totalDismissals: totalDismissals + 1,
      lastDismissed: now,
    );
  }
}
