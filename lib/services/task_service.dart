// lib/services/task_service.dart
import 'dart:math';
import '../models/alarm.dart';

class StepTask {
  final int requiredSteps;
  const StepTask({required this.requiredSteps});
}

class TypingTask {
  final String phrase;
  const TypingTask({required this.phrase});
}

class TaskService {
  static final _rng = Random();

  // 30 steps for everyone — simple, consistent
  static StepTask generateStepTask() => const StepTask(requiredSteps: 30);

  // Shake count
  static int get requiredShakes => 20;

  // Tongue twisters — must be typed perfectly
  static const _phrases = [
    'She sells seashells by the seashore',
    'Red lorry yellow lorry red lorry yellow lorry',
    'How much wood would a woodchuck chuck',
    'Peter Piper picked a peck of pickled peppers',
    'I scream you scream we all scream for ice cream',
    'Unique New York unique New York you know you need unique New York',
    'Fuzzy Wuzzy was a bear Fuzzy Wuzzy had no hair',
    'Betty Botter bought some butter but the butter was bitter',
    'Six slippery snails slid slowly seaward',
    'I saw Susie sitting in a shoe shine shop',
  ];

  static TypingTask generateTypingTask() {
    return TypingTask(phrase: _phrases[_rng.nextInt(_phrases.length)]);
  }

  static String taskDescription(TaskType type) {
    switch (type) {
      case TaskType.steps:  return 'Walk 30 steps to dismiss';
      case TaskType.qr:     return 'Scan any QR code or barcode';
      case TaskType.shake:  return 'Shake your phone 20 times';
      case TaskType.typing: return 'Type a tongue twister correctly';
    }
  }
}
