// lib/services/audio_service.dart
// Plays the alarm sound in a loop while the ringing screen is active.
// Uses audioplayers — no background service required.
// The notification itself (flutter_local_notifications) handles waking the
// device; once the user taps it and the app is foregrounded, this plays audio.

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;

  /// Start looping the alarm sound
  Future<void> startAlarm() async {
    if (_playing) return;
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(1.0);
      await _player.play(AssetSource('sounds/alarm.mp3'));
      _playing = true;
      debugPrint('[Audio] Alarm started');
    } catch (e) {
      debugPrint('[Audio] Error starting alarm: $e');
    }
  }

  /// Pause sound (during task — vibration continues)
  Future<void> pauseSound() async {
    try {
      await _player.pause();
      debugPrint('[Audio] Sound paused');
    } catch (e) {
      debugPrint('[Audio] Error pausing: $e');
    }
  }

  /// Resume sound (user cancelled task)
  Future<void> resumeSound() async {
    try {
      await _player.resume();
      debugPrint('[Audio] Sound resumed');
    } catch (e) {
      debugPrint('[Audio] Error resuming: $e');
    }
  }

  /// Stop and release — call after task is completed
  Future<void> stopAlarm() async {
    try {
      await _player.stop();
      _playing = false;
      debugPrint('[Audio] Alarm stopped');
    } catch (e) {
      debugPrint('[Audio] Error stopping: $e');
    }
  }
}
