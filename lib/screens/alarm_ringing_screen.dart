// lib/screens/alarm_ringing_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import '../models/alarm.dart';
import '../models/streak.dart';
import '../services/alarm_service.dart';
import '../services/audio_service.dart';
import '../services/database_service.dart';
import '../services/user_preferences.dart';
import '../theme.dart';
import 'task_screen.dart';

class AlarmRingingScreen extends StatefulWidget {
  final Alarm alarm;
  const AlarmRingingScreen({super.key, required this.alarm});

  @override
  State<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends State<AlarmRingingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late AnimationController _bellCtrl;
  late Animation<double> _pulseAnim;

  late Timer _clockTimer;
  String _timeStr = '';
  String _dateStr = '';

  Timer? _vibTimer;
  bool _canVibrate = false;

  // Guard — prevents any double-dismiss / double-cancel
  bool _dismissed = false;

  bool _soundEnabled = true;
  bool _vibrateEnabled = true;

  final _audio = AudioService();
  final _prefs = UserPreferences();

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.97, end: 1.03).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _bellCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..repeat(reverse: true);

    _updateClock();
    _clockTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _updateClock());

    _loadPrefsAndStart();
  }

  Future<void> _loadPrefsAndStart() async {
    _soundEnabled = await _prefs.soundEnabled;
    _vibrateEnabled = await _prefs.vibrateEnabled;
    if (_soundEnabled) await _audio.startAlarm();
    if (_vibrateEnabled) await _startVibration();
  }

  void _updateClock() {
    if (!mounted) return;
    final now = DateTime.now();
    const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const mo = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    setState(() {
      _timeStr =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      _dateStr = '${wd[now.weekday - 1]}, ${mo[now.month - 1]} ${now.day}';
    });
  }

  Future<void> _startVibration() async {
    _canVibrate = (await Vibration.hasVibrator()) ?? false;
    if (!_canVibrate) return;
    _doVibrate();
    _vibTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      if (mounted && !_dismissed) _doVibrate();
    });
  }

  void _doVibrate() => Vibration.vibrate(
      pattern: [0, 500, 200, 500, 200, 500],
      intensities: [0, 255, 0, 200, 0, 180]);

  /// Stop ALL alarm activity immediately
  void _stopAll() {
    _vibTimer?.cancel();
    _vibTimer = null;
    if (_canVibrate) Vibration.cancel();
    _audio.stopAlarm();
  }

  @override
  void dispose() {
    _stopAll();
    _pulseCtrl.dispose();
    _bellCtrl.dispose();
    _clockTimer.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ── Task flow ─────────────────────────────────────────────────────

  Future<void> _goToTask() async {
    // Mute sound during task, keep gentle vibration
    if (_soundEnabled) await _audio.pauseSound();
    if (_vibrateEnabled && _canVibrate) {
      _vibTimer?.cancel();
      _vibTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (mounted && !_dismissed) Vibration.vibrate(duration: 200, amplitude: 80);
      });
    }

    // TaskScreen handles its OWN streak increment internally — do NOT
    // increment again in _dismissAlarm. Pass alarm so task knows which alarm.
    final completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TaskScreen(alarm: widget.alarm)),
    );

    if (completed == true) {
      await _dismissAlarm();
    } else {
      // User cancelled — fully resume alarm
      if (_soundEnabled) await _audio.resumeSound();
      if (_vibrateEnabled && _canVibrate) {
        _vibTimer?.cancel();
        await _startVibration();
      }
    }
  }

  /// THE definitive dismiss — called exactly once after task success.
  Future<void> _dismissAlarm() async {
    if (_dismissed) return; // Guard against double-call
    _dismissed = true;

    // 1. Stop audio + vibration immediately
    _stopAll();

    // 2. Cancel ALL notifications for this alarm ID so none reappear
    await AlarmService().cancelAlarm(widget.alarm.id!);

    // 3. Update DB state
    if (!widget.alarm.repeatDays.any((d) => d)) {
      // One-shot → disable
      await DatabaseService()
          .updateAlarm(widget.alarm.copyWith(isEnabled: false));
    } else {
      // Repeating → schedule NEXT occurrence only (not re-fire current)
      await AlarmService().rescheduleIfRepeating(widget.alarm);
    }

    // 4. Load updated streak and show celebration
    final streak = await DatabaseService().getStreak();
    if (mounted) { _showStreakCelebration(streak); }
  }

  void _showStreakCelebration(StreakData streak) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _StreakCelebrationDialog(
        streak: streak,
        onContinue: () {
          Navigator.of(ctx).pop(); // close dialog
          Navigator.of(context).pop(true); // return to home
        },
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: NoozeTheme.background,
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    return Column(children: [
      const Spacer(flex: 2),

      Text(_dateStr,
          style: const TextStyle(
              color: NoozeTheme.textSecondary,
              fontSize: 13,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w500)),

      const SizedBox(height: 10),

      AnimatedBuilder(
        animation: _pulseAnim,
        builder: (_, child) =>
            Transform.scale(scale: _pulseAnim.value, child: child),
        child: Text(_timeStr,
            style: const TextStyle(
              color: NoozeTheme.accent,
              fontSize: 92,
              fontWeight: FontWeight.w800,
              letterSpacing: -5,
              height: 1,
            )),
      ),

      const SizedBox(height: 8),

      if (widget.alarm.label.isNotEmpty)
        Text(widget.alarm.label,
            style: const TextStyle(
                color: NoozeTheme.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.w500)),

      const Spacer(flex: 2),

      // Animated bell
      AnimatedBuilder(
        animation: _bellCtrl,
        builder: (_, child) {
          final t = _bellCtrl.value;
          final angle = (t < 0.5 ? t * 2 - 0.5 : (1 - t) * 2 - 0.5) * 0.45;
          return Transform.rotate(angle: angle, child: child);
        },
        child: Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            color: NoozeTheme.coralLight,
            shape: BoxShape.circle,
            border: Border.all(color: NoozeTheme.coral, width: 2),
          ),
          child: const Icon(Icons.alarm_rounded,
              color: NoozeTheme.coral, size: 36),
        ),
      ),

      const SizedBox(height: 20),

      const Text('Time to wake up',
          style: TextStyle(
              color: NoozeTheme.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5)),

      const SizedBox(height: 6),

      const Text('Complete your task to dismiss the alarm',
          style: TextStyle(
              color: NoozeTheme.textSecondary, fontSize: 14)),

      const SizedBox(height: 12),

      // Mode pills
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (_soundEnabled) _modePill(Icons.volume_up_rounded, 'Sound'),
        if (_soundEnabled && _vibrateEnabled) const SizedBox(width: 8),
        if (_vibrateEnabled) _modePill(Icons.vibration_rounded, 'Vibration'),
      ]),

      const Spacer(flex: 2),

      _buildTaskBadge(),

      const SizedBox(height: 20),

      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: GestureDetector(
          onTap: _goToTask,
          child: Container(
            width: double.infinity, height: 64,
            decoration: BoxDecoration(
              color: NoozeTheme.coral,
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.center,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_open_rounded, color: Colors.white, size: 22),
                SizedBox(width: 10),
                Text('Complete Task to Dismiss',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    )),
              ],
            ),
          ),
        ),
      ),

      const SizedBox(height: 40),
    ]);
  }

  Widget _modePill(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: NoozeTheme.accentLight,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: NoozeTheme.accent, size: 13),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(
                  color: NoozeTheme.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ]),
      );

  Widget _buildTaskBadge() => Container(
        margin: const EdgeInsets.symmetric(horizontal: 32),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        decoration: BoxDecoration(
          color: NoozeTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: NoozeTheme.divider),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(_taskEmoji(widget.alarm.taskType),
              style: const TextStyle(fontSize: 26)),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.alarm.taskName,
                style: const TextStyle(
                    color: NoozeTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            Text(widget.alarm.taskDescription,
                style: const TextStyle(
                    color: NoozeTheme.textSecondary, fontSize: 13)),
          ]),
        ]),
      );

  String _taskEmoji(TaskType t) {
    switch (t) {
      case TaskType.shake:  return '📳';
      case TaskType.steps:  return '👣';
      case TaskType.typing: return '⌨️';
      case TaskType.qr:     return '📷';
    }
  }
}

// ── Streak celebration dialog ─────────────────────────────────────────────────

class _StreakCelebrationDialog extends StatefulWidget {
  final StreakData streak;
  final VoidCallback onContinue;
  const _StreakCelebrationDialog(
      {required this.streak, required this.onContinue});

  @override
  State<_StreakCelebrationDialog> createState() =>
      _StreakCelebrationDialogState();
}

class _StreakCelebrationDialogState extends State<_StreakCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _scaleAnim = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.streak;
    final isNew = s.currentStreak > 1;

    return FadeTransition(
      opacity: _fadeAnim,
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: ScaleTransition(
          scale: _scaleAnim,
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: NoozeTheme.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                    color: NoozeTheme.accent.withValues(alpha: 0.2),
                    blurRadius: 30,
                    offset: const Offset(0, 10)),
              ],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // Big emoji
              Text(s.streakEmoji,
                  style: const TextStyle(fontSize: 64)),
              const SizedBox(height: 12),

              // Headline
              Text(
                isNew ? 'Alarm dismissed! 🎉' : 'Good morning! ☀️',
                style: const TextStyle(
                    color: NoozeTheme.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 8),

              // Streak count — big
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: NoozeTheme.accent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                  const Text('🔥',
                      style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 10),
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('${s.currentStreak} day streak',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5)),
                    Text('${s.totalDismissals} total alarms dismissed',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  ]),
                ]),
              ),

              // Message
              Text(
                s.currentStreak == 1
                    ? 'You\'ve started your streak! Come back tomorrow.'
                    : s.currentStreak < 7
                        ? 'Keep it up — you\'re building a habit!'
                        : s.currentStreak < 30
                            ? 'You\'re on fire! Don\'t break it.'
                            : 'You are absolutely legendary. 👑',
                style: const TextStyle(
                    color: NoozeTheme.textSecondary,
                    fontSize: 13,
                    height: 1.5),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              // CTA
              GestureDetector(
                onTap: widget.onContinue,
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    color: NoozeTheme.accent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Text('Start my day →',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
