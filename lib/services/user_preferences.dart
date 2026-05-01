// lib/services/user_preferences.dart
// Single source of truth for all user-configurable settings.
// Uses SharedPreferences — no external dependency beyond what's already in pubspec.

import 'package:shared_preferences/shared_preferences.dart';
import '../models/alarm.dart';

class UserPreferences {
  static final UserPreferences _instance = UserPreferences._internal();
  factory UserPreferences() => _instance;
  UserPreferences._internal();

  // ── Keys ──────────────────────────────────────────────────────────
  static const _kOnboardingDone  = 'onboarding_done';
  static const _kUserName        = 'user_name';
  static const _kSoundEnabled    = 'sound_enabled';
  static const _kVibrateEnabled  = 'vibrate_enabled';
  static const _kDefaultTask     = 'default_task_type';
  static const _kDefaultDiff     = 'default_difficulty';
  static const _kWakeGoal        = 'wake_goal'; // wake-up goal string

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _p async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ── Onboarding ────────────────────────────────────────────────────

  Future<bool> get isOnboardingDone async =>
      (await _p).getBool(_kOnboardingDone) ?? false;

  Future<void> setOnboardingDone() async =>
      (await _p).setBool(_kOnboardingDone, true);

  // ── User profile ──────────────────────────────────────────────────

  Future<String> get userName async =>
      (await _p).getString(_kUserName) ?? '';

  Future<void> setUserName(String name) async =>
      (await _p).setString(_kUserName, name);

  Future<String> get wakeGoal async =>
      (await _p).getString(_kWakeGoal) ?? '';

  Future<void> setWakeGoal(String goal) async =>
      (await _p).setString(_kWakeGoal, goal);

  // ── Sound ─────────────────────────────────────────────────────────

  Future<bool> get soundEnabled async =>
      (await _p).getBool(_kSoundEnabled) ?? true;

  Future<void> setSoundEnabled(bool v) async =>
      (await _p).setBool(_kSoundEnabled, v);

  // ── Vibration ─────────────────────────────────────────────────────

  Future<bool> get vibrateEnabled async =>
      (await _p).getBool(_kVibrateEnabled) ?? true;

  Future<void> setVibrateEnabled(bool v) async =>
      (await _p).setBool(_kVibrateEnabled, v);

  // ── Default task & difficulty ─────────────────────────────────────

  Future<TaskType> get defaultTask async {
    final idx = (await _p).getInt(_kDefaultTask) ?? TaskType.shake.index;
    return TaskType.values[idx.clamp(0, TaskType.values.length - 1)];
  }

  Future<void> setDefaultTask(TaskType t) async =>
      (await _p).setInt(_kDefaultTask, t.index);

  Future<int> get defaultDifficulty async =>
      (await _p).getInt(_kDefaultDiff) ?? 2;

  Future<void> setDefaultDifficulty(int d) async =>
      (await _p).setInt(_kDefaultDiff, d);
}
