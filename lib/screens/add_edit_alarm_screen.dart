// lib/screens/add_edit_alarm_screen.dart — no difficulty, 4 new tasks
import 'package:flutter/material.dart';
import '../models/alarm.dart';
import '../services/alarm_service.dart';
import '../services/database_service.dart';
import '../services/task_service.dart';
import '../theme.dart';

class AddEditAlarmScreen extends StatefulWidget {
  final Alarm? alarm;
  const AddEditAlarmScreen({super.key, this.alarm});
  @override
  State<AddEditAlarmScreen> createState() => _AddEditAlarmScreenState();
}

class _AddEditAlarmScreenState extends State<AddEditAlarmScreen> {
  final _db = DatabaseService();
  final _alarmSvc = AlarmService();
  final _labelCtrl = TextEditingController();

  late int _hour, _minute;
  late List<bool> _repeatDays;
  late TaskType _taskType;

  bool get _isEditing => widget.alarm != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _labelCtrl.text = widget.alarm!.label;
      _hour = widget.alarm!.hour; _minute = widget.alarm!.minute;
      _repeatDays = List.from(widget.alarm!.repeatDays);
      _taskType = widget.alarm!.taskType;
    } else {
      final now = DateTime.now();
      _hour = now.hour; _minute = now.minute;
      _repeatDays = List.filled(7, false);
      _taskType = TaskType.shake;
    }
  }

  @override
  void dispose() { _labelCtrl.dispose(); super.dispose(); }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: _hour, minute: _minute));
    if (picked != null) setState(() { _hour = picked.hour; _minute = picked.minute; });
  }

  Future<void> _save() async {
    final alarm = Alarm(
      id: widget.alarm?.id, label: _labelCtrl.text.trim(),
      hour: _hour, minute: _minute, repeatDays: _repeatDays,
      isEnabled: true, taskType: _taskType,
    );
    int savedId;
    if (_isEditing) { await _db.updateAlarm(alarm); savedId = alarm.id!; }
    else { savedId = await _db.insertAlarm(alarm); }
    await _alarmSvc.scheduleAlarm(alarm.copyWith(id: savedId));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final timeStr = '${_hour.toString().padLeft(2,'0')}:${_minute.toString().padLeft(2,'0')}';
    return Scaffold(
      backgroundColor: NoozeTheme.background,
      appBar: AppBar(
        backgroundColor: NoozeTheme.background,
        title: Text(_isEditing ? 'Edit Alarm' : 'New Alarm'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Save',
              style: TextStyle(color: NoozeTheme.accent,
                  fontWeight: FontWeight.w700, fontSize: 16))),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Time picker
          GestureDetector(
            onTap: _pickTime,
            child: Container(
              width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: BoxDecoration(
                color: NoozeTheme.accent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(children: [
                Text(timeStr, style: const TextStyle(
                    color: Colors.white, fontSize: 56,
                    fontWeight: FontWeight.w800, letterSpacing: -3),
                    textAlign: TextAlign.center),
                const SizedBox(height: 4),
                const Text('Tap to change', style: TextStyle(color: Colors.white70, fontSize: 13)),
              ]),
            ),
          ),

          const SizedBox(height: 28),
          _sec('Label'),
          const SizedBox(height: 8),
          TextField(
            controller: _labelCtrl,
            decoration: const InputDecoration(
                hintText: 'e.g. Morning Workout',
                prefixIcon: Icon(Icons.label_outline, color: NoozeTheme.textSecondary)),
            maxLength: 40,
          ),

          const SizedBox(height: 24),
          _sec('Repeat'),
          const SizedBox(height: 12),
          _days(),

          const SizedBox(height: 28),
          _sec('Wake-up Challenge'),
          const SizedBox(height: 4),
          const Text('What you must do to dismiss the alarm',
              style: TextStyle(color: NoozeTheme.textSecondary, fontSize: 13)),
          const SizedBox(height: 14),
          _taskGrid(),

          // Task description hint
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: NoozeTheme.accentLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline, color: NoozeTheme.accent, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(
                TaskService.taskDescription(_taskType),
                style: const TextStyle(color: NoozeTheme.accent,
                    fontSize: 13, fontWeight: FontWeight.w500),
              )),
            ]),
          ),

          const SizedBox(height: 40),
          FilledButton(onPressed: _save,
              child: Text(_isEditing ? 'Update Alarm' : 'Set Alarm')),
        ]),
      ),
    );
  }

  Widget _sec(String t) => Text(t.toUpperCase(), style: const TextStyle(
      color: NoozeTheme.textSecondary,
      fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.8));

  Widget _days() {
    const short = ['M','T','W','T','F','S','S'];
    const full  = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final sel = _repeatDays[i];
        return GestureDetector(
          onTap: () => setState(() => _repeatDays[i] = !sel),
          child: Tooltip(
            message: full[i],
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: sel ? NoozeTheme.accent : NoozeTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: sel ? NoozeTheme.accent : NoozeTheme.divider),
              ),
              alignment: Alignment.center,
              child: Text(short[i], style: TextStyle(
                color: sel ? Colors.white : NoozeTheme.textSecondary,
                fontWeight: FontWeight.w700, fontSize: 13,
              )),
            ),
          ),
        );
      }),
    );
  }

  Widget _taskGrid() {
    final tasks = [
      (TaskType.shake,  '📳', 'Shake It',  'Shake phone 20×'),
      (TaskType.typing, '⌨️', 'Type It',   'Tongue twister'),
      (TaskType.steps,  '👣', 'Walk',      '30 steps'),
      (TaskType.qr,     '📷', 'Scan QR',   'Any barcode'),
    ];
    return GridView.count(
      crossAxisCount: 2, shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 2.2,
      children: tasks.map((t) {
        final (type, emoji, label, hint) = t;
        final sel = _taskType == type;
        return GestureDetector(
          onTap: () => setState(() => _taskType = type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: sel ? NoozeTheme.accent : NoozeTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: sel ? NoozeTheme.accent : NoozeTheme.divider),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(height: 2),
                Text(label, style: TextStyle(
                    color: sel ? Colors.white : NoozeTheme.textPrimary,
                    fontWeight: FontWeight.w700, fontSize: 13)),
                Text(hint, style: TextStyle(
                    color: sel ? Colors.white70 : NoozeTheme.textSecondary,
                    fontSize: 11)),
              ]),
            ),
          ),
        );
      }).toList(),
    );
  }
}
