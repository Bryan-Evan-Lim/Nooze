// lib/screens/settings_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/alarm.dart';
import '../services/task_service.dart';
import '../services/user_preferences.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _prefs = UserPreferences();
  bool _loaded = false;

  // Values
  String _userName = '';
  TaskType _defaultTask = TaskType.shake;
  int _defaultDiff = 2;
  bool _soundEnabled = true;
  bool _vibrateEnabled = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final name    = await _prefs.userName;
    final task    = await _prefs.defaultTask;
    final diff    = await _prefs.defaultDifficulty;
    final sound   = await _prefs.soundEnabled;
    final vibrate = await _prefs.vibrateEnabled;
    if (mounted) setState(() {
      _userName      = name;
      _defaultTask   = task;
      _defaultDiff   = diff;
      _soundEnabled  = sound;
      _vibrateEnabled = vibrate;
      _loaded        = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Scaffold(
        backgroundColor: NoozeTheme.background,
        body: Center(child: CircularProgressIndicator(color: NoozeTheme.accent)));

    return Scaffold(
      backgroundColor: NoozeTheme.background,
      appBar: AppBar(backgroundColor: NoozeTheme.background, title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.symmetric(vertical: 12), children: [

        // ── Profile ─────────────────────────────────────────────────
        if (_userName.isNotEmpty) ...[
          _header('Profile'),
          _card(Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: NoozeTheme.accentLight,
                  shape: BoxShape.circle,
                ),
                child: Center(child: Text(
                  _userName[0].toUpperCase(),
                  style: const TextStyle(
                      color: NoozeTheme.accent,
                      fontSize: 20, fontWeight: FontWeight.w800),
                )),
              ),
              const SizedBox(width: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_userName, style: const TextStyle(
                    color: NoozeTheme.textPrimary,
                    fontSize: 16, fontWeight: FontWeight.w700)),
                const Text('Nooze user',
                    style: TextStyle(color: NoozeTheme.textSecondary, fontSize: 13)),
              ]),
            ]),
          )),
        ],

        // ── Alarm Behaviour ──────────────────────────────────────────
        _header('Alarm Behaviour'),
        _card(Column(children: [
          // Sound toggle
          _toggle(
            icon: Icons.volume_up_rounded,
            iconBg: _soundEnabled ? NoozeTheme.accent : NoozeTheme.surfaceVariant,
            iconColor: _soundEnabled ? Colors.white : NoozeTheme.textSecondary,
            title: 'Alarm Sound',
            subtitle: 'Play ringtone when the alarm fires',
            value: _soundEnabled,
            onChanged: (v) async {
              setState(() => _soundEnabled = v);
              await _prefs.setSoundEnabled(v);
            },
          ),
          const Divider(color: NoozeTheme.divider, height: 1),
          // Vibration toggle
          _toggle(
            icon: Icons.vibration_rounded,
            iconBg: _vibrateEnabled ? NoozeTheme.accent : NoozeTheme.surfaceVariant,
            iconColor: _vibrateEnabled ? Colors.white : NoozeTheme.textSecondary,
            title: 'Vibration',
            subtitle: 'Vibrate when the alarm fires',
            value: _vibrateEnabled,
            onChanged: (v) async {
              setState(() => _vibrateEnabled = v);
              await _prefs.setVibrateEnabled(v);
            },
          ),
          // Warning banner
          if (!_soundEnabled && !_vibrateEnabled)
            Container(
              margin: const EdgeInsets.only(top: 8, bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: NoozeTheme.coralLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(children: [
                Icon(Icons.warning_amber_rounded,
                    color: NoozeTheme.coral, size: 16),
                SizedBox(width: 8),
                Expanded(child: Text(
                  'Both sound and vibration are off — you may sleep through the alarm!',
                  style: TextStyle(color: NoozeTheme.coral,
                      fontSize: 12, fontWeight: FontWeight.w600),
                )),
              ]),
            ),
        ])),

        // ── Default Task ─────────────────────────────────────────────
        _header('Default Task'),
        _card(Column(children: TaskType.values.map((t) => RadioListTile<TaskType>(
          value: t, groupValue: _defaultTask,
          onChanged: (v) async {
            setState(() => _defaultTask = v!);
            await _prefs.setDefaultTask(v!);
          },
          activeColor: NoozeTheme.accent,
          title: Text(_taskLabel(t), style: const TextStyle(
              color: NoozeTheme.textPrimary, fontWeight: FontWeight.w500, fontSize: 15)),
          subtitle: Text(TaskService.taskDescription(t),
              style: const TextStyle(color: NoozeTheme.textSecondary, fontSize: 12)),
          contentPadding: EdgeInsets.zero,
        )).toList())),

        // ── Difficulty ───────────────────────────────────────────────
        _header('Default Difficulty'),
        _card(Column(children: [
          (1, 'Easy', 'Simple one-step problems'),
          (2, 'Medium', 'Two-digit or multi-step operations'),
          (3, 'Hard', 'Complex arithmetic, large numbers'),
        ].map((r) {
          final (level, label, desc) = r;
          return RadioListTile<int>(
            value: level, groupValue: _defaultDiff,
            onChanged: (v) async {
              setState(() => _defaultDiff = v!);
              await _prefs.setDefaultDifficulty(v!);
            },
            activeColor: NoozeTheme.accent,
            title: Text(label, style: const TextStyle(
                color: NoozeTheme.textPrimary, fontWeight: FontWeight.w500, fontSize: 15)),
            subtitle: Text(desc, style: const TextStyle(
                color: NoozeTheme.textSecondary, fontSize: 12)),
            contentPadding: EdgeInsets.zero,
          );
        }).toList())),

        // ── Permissions ──────────────────────────────────────────────
        _header('Permissions'),
        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _permRow(Icons.notifications_active_outlined, 'Notifications', 'Required to fire alarms'),
          const Divider(color: NoozeTheme.divider, height: 1),
          _permRow(Icons.camera_alt_outlined, 'Camera', 'Required for QR scan task'),
          const Divider(color: NoozeTheme.divider, height: 1),
          _permRow(Icons.directions_walk_rounded, 'Activity Recognition', 'Required for step task'),
          if (Platform.isAndroid) ...[
            const Divider(color: NoozeTheme.divider, height: 1),
            _permRow(Icons.access_alarm_rounded, 'Exact Alarms (Android 12+)',
                'Grant in System → Battery settings'),
          ],
        ])),

        // ── About ────────────────────────────────────────────────────
        _header('About'),
        _card(Column(children: [
          _infoRow('App', 'Nooze'),
          const Divider(color: NoozeTheme.divider, height: 1),
          _infoRow('Version', '1.0.0'),
          const Divider(color: NoozeTheme.divider, height: 1),
          _infoRow('Cloud required', 'None — fully offline'),
          const Divider(color: NoozeTheme.divider, height: 1),
          _infoRow('Monthly cost', '\$0'),
        ])),

        const SizedBox(height: 40),
      ]),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────

  Widget _header(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
    child: Text(t.toUpperCase(), style: const TextStyle(
        color: NoozeTheme.textSecondary,
        fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.8)),
  );

  Widget _card(Widget child) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    decoration: BoxDecoration(
      color: NoozeTheme.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: NoozeTheme.divider),
    ),
    child: child,
  );

  Widget _toggle({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(
              color: NoozeTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
          Text(subtitle, style: const TextStyle(
              color: NoozeTheme.textSecondary, fontSize: 12)),
        ])),
        Switch(value: value, onChanged: onChanged, activeColor: NoozeTheme.accent),
      ]),
    );
  }

  Widget _permRow(IconData icon, String title, String desc) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(children: [
      Icon(icon, color: NoozeTheme.accent, size: 22),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(
            color: NoozeTheme.textPrimary, fontWeight: FontWeight.w500)),
        Text(desc, style: const TextStyle(
            color: NoozeTheme.textSecondary, fontSize: 12)),
      ])),
    ]),
  );

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: NoozeTheme.textSecondary)),
      Text(value, style: const TextStyle(
          color: NoozeTheme.textPrimary, fontWeight: FontWeight.w600)),
    ]),
  );

  String _taskLabel(TaskType t) {
    switch (t) {
      case TaskType.shake:  return '📳  Shake It';
      case TaskType.steps:  return '👣  Walk Steps';
      case TaskType.typing: return '⌨️  Type It Out';
      case TaskType.qr:     return '📷  Scan QR / Barcode';
    }
  }
}
