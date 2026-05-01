// lib/models/alarm.dart
// Tasks: steps, qr, shake, typing (difficulty removed)
enum TaskType { steps, qr, shake, typing }

class Alarm {
  final int? id;
  final String label;
  final int hour;
  final int minute;
  final List<bool> repeatDays;
  final bool isEnabled;
  final TaskType taskType;

  const Alarm({
    this.id, required this.label, required this.hour, required this.minute,
    required this.repeatDays, this.isEnabled = true,
    this.taskType = TaskType.shake,
  });

  String get amPm => hour < 12 ? 'AM' : 'PM';
  int get hour12 { if (hour == 0) return 12; if (hour > 12) return hour - 12; return hour; }

  String get repeatSummary {
    const names = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    final active = <String>[];
    for (int i = 0; i < repeatDays.length; i++) { if (repeatDays[i]) active.add(names[i]); }
    if (active.isEmpty) return 'Once';
    if (active.length == 7) return 'Every day';
    if (active.length == 5 && repeatDays[0] && repeatDays[1] && repeatDays[2] && repeatDays[3] && repeatDays[4]) return 'Weekdays';
    if (active.length == 2 && repeatDays[5] && repeatDays[6]) return 'Weekends';
    return active.join(', ');
  }

  String get taskName {
    switch (taskType) {
      case TaskType.steps:  return 'Walk Steps';
      case TaskType.qr:     return 'Scan Barcode';
      case TaskType.shake:  return 'Shake It';
      case TaskType.typing: return 'Type It Out';
    }
  }

  String get taskDescription {
    switch (taskType) {
      case TaskType.steps:  return 'Walk 30 steps to dismiss';
      case TaskType.qr:     return 'Scan any QR or barcode';
      case TaskType.shake:  return 'Shake your phone 20 times';
      case TaskType.typing: return 'Type a tongue twister perfectly';
    }
  }

  Map<String, dynamic> toMap() => {
    'id': id, 'label': label, 'hour': hour, 'minute': minute,
    'repeat_days': repeatDays.map((d) => d ? '1' : '0').join(','),
    'is_enabled': isEnabled ? 1 : 0,
    'task_type': taskType.index,
    'task_difficulty': 2, // kept in DB for backward compat, unused
  };

  factory Alarm.fromMap(Map<String, dynamic> m) => Alarm(
    id: m['id'] as int?, label: m['label'] as String,
    hour: m['hour'] as int, minute: m['minute'] as int,
    repeatDays: (m['repeat_days'] as String).split(',').map((s) => s == '1').toList(),
    isEnabled: (m['is_enabled'] as int) == 1,
    taskType: TaskType.values[m['task_type'] as int],
  );

  Alarm copyWith({int? id, String? label, int? hour, int? minute,
      List<bool>? repeatDays, bool? isEnabled, TaskType? taskType}) =>
    Alarm(id: id ?? this.id, label: label ?? this.label, hour: hour ?? this.hour,
      minute: minute ?? this.minute, repeatDays: repeatDays ?? this.repeatDays,
      isEnabled: isEnabled ?? this.isEnabled, taskType: taskType ?? this.taskType);
}
