// lib/providers/alarm_provider.dart
import 'package:flutter/foundation.dart';
import '../models/alarm.dart';
import '../models/streak.dart';
import '../services/alarm_service.dart';
import '../services/database_service.dart';

class AlarmProvider extends ChangeNotifier {
  final _db = DatabaseService();
  final _alarmService = AlarmService();

  List<Alarm> _alarms = [];
  StreakData _streak = const StreakData();
  bool _loading = false;

  List<Alarm> get alarms => _alarms;
  StreakData get streak => _streak;
  bool get loading => _loading;

  Future<void> loadAll() async {
    _loading = true;
    notifyListeners();
    _alarms = await _db.getAllAlarms();
    _streak = await _db.getStreak();
    _loading = false;
    notifyListeners();
  }

  Future<void> addAlarm(Alarm alarm) async {
    final id = await _db.insertAlarm(alarm);
    await _alarmService.scheduleAlarm(alarm.copyWith(id: id));
    await loadAll();
  }

  Future<void> updateAlarm(Alarm alarm) async {
    await _db.updateAlarm(alarm);
    await _alarmService.cancelAlarm(alarm.id!);
    if (alarm.isEnabled) await _alarmService.scheduleAlarm(alarm);
    await loadAll();
  }

  Future<void> deleteAlarm(Alarm alarm) async {
    await _db.deleteAlarm(alarm.id!);
    await _alarmService.cancelAlarm(alarm.id!);
    await loadAll();
  }

  Future<void> toggleAlarm(Alarm alarm) async {
    final updated = alarm.copyWith(isEnabled: !alarm.isEnabled);
    await _db.updateAlarm(updated);
    if (updated.isEnabled) {
      await _alarmService.scheduleAlarm(updated);
    } else {
      await _alarmService.cancelAlarm(updated.id!);
    }
    await loadAll();
  }

  Future<StreakData> completeTask(Alarm alarm) async {
    final updated = await _db.incrementStreak();
    await _alarmService.cancelAlarm(alarm.id!);
    await _alarmService.rescheduleIfRepeating(alarm);
    _streak = updated;
    notifyListeners();
    return updated;
  }
}
