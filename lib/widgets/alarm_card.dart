// lib/widgets/alarm_card.dart
import 'package:flutter/material.dart';
import '../models/alarm.dart';
import '../theme.dart';

class AlarmCard extends StatelessWidget {
  final Alarm alarm;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onTest;

  const AlarmCard({super.key, required this.alarm, required this.onToggle,
      required this.onEdit, required this.onDelete, this.onTest});

  @override
  Widget build(BuildContext context) {
    final enabled = alarm.isEnabled;
    return GestureDetector(
      onTap: onEdit,
      onLongPress: onDelete,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: enabled ? NoozeTheme.surface : NoozeTheme.surfaceVariant,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: enabled ? NoozeTheme.divider : NoozeTheme.divider,
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Time
                Row(crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic, children: [
                  Text(
                    '${alarm.hour12}:${alarm.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: enabled
                          ? NoozeTheme.textPrimary
                          : NoozeTheme.textSecondary,
                      fontSize: 42, fontWeight: FontWeight.w800, letterSpacing: -2,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(alarm.amPm,
                      style: TextStyle(
                        color: enabled
                            ? NoozeTheme.textSecondary
                            : NoozeTheme.textSecondary.withOpacity(0.5),
                        fontSize: 14, fontWeight: FontWeight.w600,
                      )),
                ]),
                // Label
                if (alarm.label.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(alarm.label,
                      style: TextStyle(
                        color: enabled ? NoozeTheme.textPrimary : NoozeTheme.textSecondary,
                        fontSize: 15, fontWeight: FontWeight.w500,
                      ), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 8),
                // Tags row
                Wrap(spacing: 6, runSpacing: 4, children: [
                  _chip(alarm.repeatSummary, Icons.repeat_rounded, false),
                  _chip(alarm.taskName, _taskIcon(alarm.taskType), true),
                ]),
              ]),
            ),
            // Toggle + test
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Switch(
                value: enabled,
                onChanged: (_) => onToggle(),
                activeColor: NoozeTheme.accent,
                inactiveThumbColor: NoozeTheme.textSecondary,
                inactiveTrackColor: NoozeTheme.divider,
              ),
              if (onTest != null)
                GestureDetector(
                  onTap: onTest,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: NoozeTheme.accentLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('Test',
                        style: TextStyle(
                            color: NoozeTheme.accent,
                            fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _chip(String text, IconData icon, bool isTask) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isTask ? NoozeTheme.accentLight : NoozeTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11,
            color: isTask ? NoozeTheme.accent : NoozeTheme.textSecondary),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(
            color: isTask ? NoozeTheme.accent : NoozeTheme.textSecondary,
            fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  IconData _taskIcon(TaskType t) {
    switch (t) {
      case TaskType.shake:  return Icons.vibration_rounded;
      case TaskType.steps:  return Icons.directions_walk_rounded;
      case TaskType.typing: return Icons.keyboard_alt_outlined;
      case TaskType.qr:     return Icons.qr_code_scanner;
    }
  }
}
