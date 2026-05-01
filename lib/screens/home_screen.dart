// lib/screens/home_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/alarm.dart';
import '../models/streak.dart';
import '../services/alarm_service.dart';
import '../services/database_service.dart';
import '../services/pro_service.dart';
import '../theme.dart';
import 'add_edit_alarm_screen.dart';
import 'alarm_ringing_screen.dart';
import 'pro_screen.dart';
import '../widgets/alarm_card.dart';
import '../widgets/streak_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _db = DatabaseService();
  final _alarmSvc = AlarmService();

  List<Alarm> _alarms = [];
  StreakData _streak = const StreakData();
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _alarmSvc.initialize();
    _loadData();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadData();
  }

  Future<void> _loadData() async {
    final alarms = await _db.getAllAlarms();
    final streak = await _db.getStreak();
    if (mounted) { setState(() { _alarms = alarms; _streak = streak; _loading = false; }); }
  }

  String _nextLabel() {
    final enabled = _alarms.where((a) => a.isEnabled).toList();
    if (enabled.isEmpty) return '';
    final now = DateTime.now();
    Duration? soonest;
    Alarm? next;
    for (final a in enabled) {
      var c = DateTime(now.year, now.month, now.day, a.hour, a.minute);
      if (!c.isAfter(now)) c = c.add(const Duration(days: 1));
      if (a.repeatDays.any((d) => d)) {
        for (int i = 0; i < 7; i++) {
          if (a.repeatDays[(c.weekday - 1) % 7]) break;
          c = c.add(const Duration(days: 1));
        }
      }
      final diff = c.difference(now);
      if (soonest == null || diff < soonest) { soonest = diff; next = a; }
    }
    if (next == null || soonest == null) return '';
    final h = soonest.inHours; final m = soonest.inMinutes % 60;
    final lbl = next.label.isNotEmpty ? next.label : 'Alarm';
    return h == 0 ? 'Next: $lbl in ${m}m' : 'Next: $lbl in ${h}h ${m}m';
  }

  Future<void> _addAlarm() async {
    final ok = await Navigator.push<bool>(
      context, MaterialPageRoute(builder: (_) => const AddEditAlarmScreen()));
    if (ok == true) _loadData();
  }

  Future<void> _editAlarm(Alarm alarm) async {
    final ok = await Navigator.push<bool>(
      context, MaterialPageRoute(builder: (_) => AddEditAlarmScreen(alarm: alarm)));
    if (ok == true) _loadData();
  }

  Future<void> _toggleAlarm(Alarm alarm) async {
    final updated = alarm.copyWith(isEnabled: !alarm.isEnabled);
    await _db.updateAlarm(updated);
    if (updated.isEnabled) {
      await _alarmSvc.scheduleAlarm(updated);
      if (mounted) _snack(_countdownFor(updated));
    } else {
      await _alarmSvc.cancelAlarm(updated.id!);
    }
    _loadData();
  }

  String _countdownFor(Alarm a) {
    final now = DateTime.now();
    var c = DateTime(now.year, now.month, now.day, a.hour, a.minute);
    if (!c.isAfter(now)) c = c.add(const Duration(days: 1));
    final diff = c.difference(now);
    final h = diff.inHours; final m = diff.inMinutes % 60;
    return h == 0 ? 'Alarm set — rings in ${m}m' : 'Alarm set — rings in ${h}h ${m}m';
  }

  Future<void> _deleteAlarm(Alarm alarm) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete alarm?'),
        content: Text('Remove "${alarm.label.isNotEmpty ? alarm.label : "Alarm"}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: NoozeTheme.coral))),
        ],
      ),
    );
    if (ok == true) {
      await _db.deleteAlarm(alarm.id!);
      await _alarmSvc.cancelAlarm(alarm.id!);
      _loadData();
    }
  }

  void _testRinging(Alarm alarm) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => AlarmRingingScreen(alarm: alarm),
            fullscreenDialog: true)).then((_) => _loadData());
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: NoozeTheme.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));

  @override
  Widget build(BuildContext context) {
    final nextLabel = _nextLabel();
    return Scaffold(
      backgroundColor: NoozeTheme.background,
      appBar: AppBar(
        backgroundColor: NoozeTheme.background,
        title: const Text('Nooze'),
        actions: [
          if (!ProService().isPro)
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProScreen())),
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: NoozeTheme.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('PRO ⚡',
                    style: TextStyle(color: Colors.white,
                        fontSize: 11, fontWeight: FontWeight.w900)),
              ),
            ),
        ],
        bottom: nextLabel.isEmpty ? null : PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(nextLabel,
                style: const TextStyle(
                    color: NoozeTheme.accentMid,
                    fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: NoozeTheme.accent))
          : RefreshIndicator(
              onRefresh: _loadData,
              color: NoozeTheme.accent,
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: StreakWidget(streak: _streak),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('ALARMS', style: TextStyle(
                            color: NoozeTheme.textSecondary,
                            fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.8)),
                        Text('${_alarms.length} alarm${_alarms.length != 1 ? "s" : ""}',
                            style: const TextStyle(
                                color: NoozeTheme.textSecondary, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
                if (_alarms.isEmpty)
                  SliverFillRemaining(child: _emptyState())
                else
                  SliverList(delegate: SliverChildBuilderDelegate(
                    (ctx, i) {
                      final alarm = _alarms[i];
                      return AlarmCard(
                        alarm: alarm,
                        onToggle: () => _toggleAlarm(alarm),
                        onEdit: () => _editAlarm(alarm),
                        onDelete: () => _deleteAlarm(alarm),
                        onTest: () => _testRinging(alarm),
                      );
                    },
                    childCount: _alarms.length,
                  )),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ]),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAlarm,
        icon: const Icon(Icons.add),
        label: const Text('New Alarm', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: NoozeTheme.accent,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _emptyState() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 80, height: 80,
        decoration: BoxDecoration(
          color: NoozeTheme.accentLight,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.alarm_add_rounded,
            color: NoozeTheme.accent, size: 40),
      ),
      const SizedBox(height: 20),
      const Text('No alarms yet',
          style: TextStyle(color: NoozeTheme.textPrimary,
              fontSize: 20, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text('Tap the button below to add one',
          style: TextStyle(color: NoozeTheme.textSecondary, fontSize: 14)),
    ]),
  );
}
