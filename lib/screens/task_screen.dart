// lib/screens/task_screen.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../models/alarm.dart';
import '../services/database_service.dart';
import '../services/task_service.dart';
import '../theme.dart';

class TaskScreen extends StatefulWidget {
  final Alarm alarm;
  const TaskScreen({super.key, required this.alarm});
  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: NoozeTheme.background,
        appBar: AppBar(
          title: Text(widget.alarm.taskName),
          automaticallyImplyLeading: false,
          backgroundColor: NoozeTheme.background,
        ),
        body: _buildTask(),
      ),
    );
  }

  Widget _buildTask() {
    switch (widget.alarm.taskType) {
      case TaskType.steps:
        return StepTaskWidget(onCompleted: _done);
      case TaskType.qr:
        return QrScanTaskWidget(onCompleted: _done);
      case TaskType.shake:
        return ShakeTaskWidget(onCompleted: _done);
      case TaskType.typing:
        return TypingTaskWidget(onCompleted: _done);
    }
  }

  Future<void> _done() async {
    // Increment streak here — single source of truth
    await DatabaseService().incrementStreak();
    if (mounted) Navigator.pop(context, true);
  }
}

// ══════════════════════════════════════════════════════
// SHAKE TASK — shake phone 20 times
// ══════════════════════════════════════════════════════

class ShakeTaskWidget extends StatefulWidget {
  final VoidCallback onCompleted;
  const ShakeTaskWidget({super.key, required this.onCompleted});
  @override
  State<ShakeTaskWidget> createState() => _ShakeTaskWidgetState();
}

class _ShakeTaskWidgetState extends State<ShakeTaskWidget>
    with SingleTickerProviderStateMixin {
  int _shakes = 0;
  final int _required = TaskService.requiredShakes;
  StreamSubscription? _sub;
  double _lastMag = 0;
  bool _inShake = false;
  static const double _threshold = 18.0;

  late AnimationController _bounceCtrl;
  late Animation<double> _bounceAnim;

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _bounceAnim = Tween<double>(
      begin: 1.0,
      end: 1.25,
    ).animate(CurvedAnimation(parent: _bounceCtrl, curve: Curves.elasticOut));

    _sub = accelerometerEventStream().listen((e) {
      final mag = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      final delta = (mag - _lastMag).abs();
      _lastMag = mag;
      if (delta > _threshold && !_inShake) {
        _inShake = true;
        if (mounted) {
          _bounceCtrl.forward(from: 0);
          HapticFeedback.mediumImpact();
          setState(() => _shakes++);
          if (_shakes >= _required) {
            _sub?.cancel();
            Future.delayed(
              const Duration(milliseconds: 300),
              widget.onCompleted,
            );
          }
        }
      } else if (delta < _threshold / 3) {
        _inShake = false;
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _bounceCtrl.dispose();
    super.dispose();
  }

  double get _progress => (_shakes / _required).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final remaining = _required - _shakes;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Bouncing phone icon
          ScaleTransition(
            scale: _bounceAnim,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: NoozeTheme.accentLight,
                shape: BoxShape.circle,
                border: Border.all(color: NoozeTheme.accent, width: 3),
              ),
              child: const Icon(
                Icons.phone_android_rounded,
                color: NoozeTheme.accent,
                size: 60,
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text('SHAKE TO WAKE', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 16),
          // Big shake count
          Text(
            '$_shakes',
            style: const TextStyle(
              color: NoozeTheme.accent,
              fontSize: 72,
              fontWeight: FontWeight.w800,
              letterSpacing: -3,
            ),
          ),
          Text(
            'of $_required shakes',
            style: const TextStyle(
              color: NoozeTheme.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 28),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 10,
              backgroundColor: NoozeTheme.divider,
              valueColor: const AlwaysStoppedAnimation(NoozeTheme.accent),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            remaining > 0 ? '$remaining more to go! 💪' : 'Done! 🎉',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Shake your phone vigorously',
            style: TextStyle(color: NoozeTheme.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
// TYPING TASK — type tongue twister perfectly
// ══════════════════════════════════════════════════════

class TypingTaskWidget extends StatefulWidget {
  final VoidCallback onCompleted;
  const TypingTaskWidget({super.key, required this.onCompleted});
  @override
  State<TypingTaskWidget> createState() => _TypingTaskWidgetState();
}

class _TypingTaskWidgetState extends State<TypingTaskWidget> {
  late TypingTask _task;
  final _ctrl = TextEditingController();
  int _attempts = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _task = TaskService.generateTypingTask();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _check() {
    final input = _ctrl.text.trim().toLowerCase();
    final target = _task.phrase.toLowerCase();
    if (input == target) {
      widget.onCompleted();
    } else {
      _attempts++;
      setState(() {
        _error = 'Not quite! Try again (attempt $_attempts)';
        _ctrl.clear();
        // New phrase after 3 failures
        if (_attempts >= 3) {
          _task = TaskService.generateTypingTask();
          _attempts = 0;
          _error = 'New phrase! You\'ve got this 💪';
        }
      });
      HapticFeedback.lightImpact();
    }
  }

  // Live character-by-character match highlight
  Widget _buildPhrase() {
    final typed = _ctrl.text;
    final target = _task.phrase;
    final spans = <TextSpan>[];
    for (int i = 0; i < target.length; i++) {
      Color color;
      if (i >= typed.length) {
        color = NoozeTheme.textSecondary;
      } else if (typed[i].toLowerCase() == target[i].toLowerCase()) {
        color = NoozeTheme.success;
      } else {
        color = NoozeTheme.coral;
      }
      spans.add(
        TextSpan(
          text: target[i],
          style: TextStyle(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.6,
          ),
        ),
      );
    }
    return RichText(
      text: TextSpan(children: spans),
      textAlign: TextAlign.center,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('⌨️', style: TextStyle(fontSize: 52)),
          const SizedBox(height: 16),
          Text('TYPE IT OUT', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          const Text(
            'Type this phrase exactly to dismiss:',
            style: TextStyle(color: NoozeTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 24),

          // Phrase display with live highlighting
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: NoozeTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: NoozeTheme.divider),
            ),
            child: ListenableBuilder(
              listenable: _ctrl,
              builder: (_, __) => _buildPhrase(),
            ),
          ),

          const SizedBox(height: 24),

          TextField(
            controller: _ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.none,
            style: const TextStyle(
              color: NoozeTheme.textPrimary,
              fontSize: 16,
            ),
            decoration: InputDecoration(
              hintText: 'Start typing here...',
              errorText: _error,
              suffixIcon: IconButton(
                icon: const Icon(Icons.check_circle_outline),
                color: NoozeTheme.accent,
                onPressed: _check,
              ),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _check(),
          ),

          const SizedBox(height: 20),
          FilledButton(onPressed: _check, child: const Text('Submit')),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.info_outline,
                size: 13,
                color: NoozeTheme.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                'Case insensitive — punctuation matters',
                style: const TextStyle(
                  color: NoozeTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
// STEP TASK — 30 steps
// ══════════════════════════════════════════════════════

class StepTaskWidget extends StatefulWidget {
  final VoidCallback onCompleted;
  const StepTaskWidget({super.key, required this.onCompleted});
  @override
  State<StepTaskWidget> createState() => _StepTaskWidgetState();
}

class _StepTaskWidgetState extends State<StepTaskWidget> {
  final _task = TaskService.generateStepTask();
  int _steps = 0;
  StreamSubscription? _sub;
  double _lastMag = 0;
  bool _inStep = false;
  static const _threshold = 12.0;

  @override
  void initState() {
    super.initState();
    _sub = accelerometerEventStream().listen((e) {
      final mag = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      final delta = (mag - _lastMag).abs();
      _lastMag = mag;
      if (delta > _threshold && !_inStep) {
        _inStep = true;
        if (mounted) {
          setState(() => _steps++);
          if (_steps >= _task.requiredSteps) {
            _sub?.cancel();
            widget.onCompleted();
          }
        }
      } else if (delta < _threshold / 2) {
        _inStep = false;
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  double get _progress => (_steps / _task.requiredSteps).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('👣', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 20),
          Text('WALK TO WAKE', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 40),
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 200,
                  height: 200,
                  child: CircularProgressIndicator(
                    value: _progress,
                    strokeWidth: 14,
                    backgroundColor: NoozeTheme.divider,
                    valueColor: const AlwaysStoppedAnimation(
                      NoozeTheme.accent,
                    ),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$_steps',
                      style: const TextStyle(
                        color: NoozeTheme.accent,
                        fontSize: 52,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -2,
                      ),
                    ),
                    Text(
                      'of ${_task.requiredSteps}',
                      style: const TextStyle(
                        color: NoozeTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(
            _steps < _task.requiredSteps
                ? '${_task.requiredSteps - _steps} steps to go!'
                : '🎉 Done!',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Walk around with your phone',
            style: TextStyle(color: NoozeTheme.textSecondary, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
// QR SCAN TASK
// ══════════════════════════════════════════════════════

class QrScanTaskWidget extends StatefulWidget {
  final VoidCallback onCompleted;
  const QrScanTaskWidget({super.key, required this.onCompleted});
  @override
  State<QrScanTaskWidget> createState() => _QrScanTaskWidgetState();
}

class _QrScanTaskWidgetState extends State<QrScanTaskWidget> {
  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );
  bool _scanned = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scanned) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;
    setState(() {
      _scanned = true;
    });
    Future.delayed(const Duration(milliseconds: 700), widget.onCompleted);
  }

  Future<void> _toggleTorch() async {
    await _scanner.toggleTorch();
    setState(() => _torchOn = !_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: _scanned
              ? const Color(0xFFEBF5F0)
              : NoozeTheme.accentLight,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
          child: Text(
            _scanned
                ? '✅ Scanned! Waking up...'
                : 'Point at ANY barcode or QR code',
            style: TextStyle(
              color: _scanned ? NoozeTheme.success : NoozeTheme.accent,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              MobileScanner(controller: _scanner, onDetect: _onDetect),
              Center(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _scanned
                          ? NoozeTheme.success
                          : NoozeTheme.accent,
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _scanned
                      ? const Center(
                          child: Icon(
                            Icons.check_circle,
                            color: NoozeTheme.success,
                            size: 80,
                          ),
                        )
                      : null,
                ),
              ),
              Positioned(
                bottom: 24,
                right: 24,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: Icon(
                      _torchOn ? Icons.flash_on : Icons.flash_off,
                      color: _torchOn ? Colors.amber : Colors.white,
                    ),
                    onPressed: _toggleTorch,
                  ),
                ),
              ),
              Positioned(
                bottom: 24,
                left: 24,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.flip_camera_ios,
                      color: Colors.white,
                    ),
                    onPressed: _scanner.switchCamera,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          color: NoozeTheme.background,
          padding: const EdgeInsets.all(16),
          child: const Text(
            'Scan any QR code or barcode to dismiss',
            style: TextStyle(color: NoozeTheme.textSecondary, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
