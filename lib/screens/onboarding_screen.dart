// lib/screens/onboarding_screen.dart
//
// Multi-step onboarding shown only on first launch.
// Steps:
//   0 — Welcome splash
//   1 — Ask name
//   2 — Ask wake goal (motivational)
//   3 — Sound & vibration preferences
//   4 — Set your first alarm (reuses AddEditAlarmScreen)
//   5 — Done / enter app

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/alarm.dart';
import '../services/alarm_service.dart';
import '../services/database_service.dart';
import '../services/user_preferences.dart';
import '../theme.dart';
import 'add_edit_alarm_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final _prefs = UserPreferences();
  final _pageCtrl = PageController();
  final _nameCtrl = TextEditingController();

  int _page = 0;
  String _selectedGoal = '';
  bool _soundOn = true;
  bool _vibrateOn = true;
  bool _alarmCreated = false;

  // Animation controller for page transitions
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  static const _goals = [
    ('🏋️', 'Hit the gym', 'Build a consistent workout habit'),
    ('📚', 'Study & focus', 'Make the most of my mornings'),
    ('💼', 'Be more productive', 'Start the day with intention'),
    ('🧘', 'Morning routine', 'Meditate, journal, stretch'),
    ('😴', 'Stop oversleeping', 'Finally fix my sleep schedule'),
    ('✨', 'Just try it out', 'See how this app works'),
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _nameCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (_page < 4) {
      _fadeCtrl.reset();
      setState(() => _page++);
      _pageCtrl.animateToPage(_page,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut);
      _fadeCtrl.forward();
    }
  }

  Future<void> _saveAndFinish() async {
    await _prefs.setUserName(_nameCtrl.text.trim());
    await _prefs.setWakeGoal(_selectedGoal);
    await _prefs.setSoundEnabled(_soundOn);
    await _prefs.setVibrateEnabled(_vibrateOn);
    await _prefs.setOnboardingDone();
    widget.onComplete();
  }

  bool get _canProceedFromName =>
      _nameCtrl.text.trim().length >= 2;

  bool get _canProceedFromGoal => _selectedGoal.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NoozeTheme.background,
      body: Stack(children: [
        // Page content
        PageView(
          controller: _pageCtrl,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildWelcome(),
            _buildNameStep(),
            _buildGoalStep(),
            _buildPrefsStep(),
            _buildAlarmStep(),
          ],
        ),

        // Progress dots at top
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(children: [
              // Back button (except first page)
              if (_page > 0)
                GestureDetector(
                  onTap: () {
                    setState(() => _page--);
                    _pageCtrl.animateToPage(_page,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut);
                  },
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: NoozeTheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: NoozeTheme.divider),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        size: 16, color: NoozeTheme.textSecondary),
                  ),
                )
              else
                const SizedBox(width: 36),

              const Spacer(),

              // Step dots
              Row(children: List.generate(5, (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(left: 6),
                width: i == _page ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _page
                      ? NoozeTheme.accent
                      : NoozeTheme.divider,
                  borderRadius: BorderRadius.circular(3),
                ),
              ))),
            ]),
          ),
        ),
      ]),
    );
  }

  // ── STEP 0: Welcome ───────────────────────────────────────────────

  Widget _buildWelcome() {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          children: [
            const Spacer(flex: 3),

            // Icon
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                color: NoozeTheme.accent,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.alarm_rounded,
                  color: Colors.white, size: 52),
            ),

            const SizedBox(height: 32),

            const Text('Nooze',
                style: TextStyle(
                  color: NoozeTheme.accent,
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.5,
                )),

            const SizedBox(height: 12),

            const Text(
              'The alarm app that actually\ngets you out of bed.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: NoozeTheme.textSecondary,
                fontSize: 18,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: NoozeTheme.coralLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('Complete a challenge to dismiss any alarm',
                  style: TextStyle(
                    color: NoozeTheme.coral,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  )),
            ),

            const Spacer(flex: 3),

            _cta('Get Started', _next),
            const SizedBox(height: 16),

            Text('Takes less than 2 minutes to set up',
                style: TextStyle(
                    color: NoozeTheme.textSecondary.withOpacity(0.7),
                    fontSize: 12)),

            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  // ── STEP 1: Name ─────────────────────────────────────────────────

  Widget _buildNameStep() {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(children: [
          const Spacer(flex: 2),

          _stepLabel('STEP 1 OF 4'),
          const SizedBox(height: 16),

          const Text("What's your name?",
              style: TextStyle(
                color: NoozeTheme.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              )),

          const SizedBox(height: 8),
          const Text('We\'ll use this to personalise your experience.',
              style: TextStyle(
                  color: NoozeTheme.textSecondary, fontSize: 15)),

          const SizedBox(height: 40),

          // Name field
          TextField(
            controller: _nameCtrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(
                color: NoozeTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'Your first name',
              hintStyle: TextStyle(
                  color: NoozeTheme.textSecondary.withOpacity(0.5),
                  fontSize: 20,
                  fontWeight: FontWeight.w400),
              filled: true,
              fillColor: NoozeTheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: NoozeTheme.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: NoozeTheme.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: NoozeTheme.accent, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 18),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) { if (_canProceedFromName) _next(); },
          ),

          const Spacer(flex: 3),

          _cta('Continue', _canProceedFromName ? _next : null),
          const SizedBox(height: 48),
        ]),
      ),
    );
  }

  // ── STEP 2: Wake goal ─────────────────────────────────────────────

  Widget _buildGoalStep() {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Column(children: [
        const SizedBox(height: 100),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _stepLabel('STEP 2 OF 4'),
            const SizedBox(height: 12),
            Text(
              _nameCtrl.text.trim().isEmpty
                  ? 'What\'s your goal?'
                  : 'What\'s your goal,\n${_nameCtrl.text.trim()}?',
              style: const TextStyle(
                color: NoozeTheme.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 6),
            const Text('Pick the one that resonates most.',
                style: TextStyle(
                    color: NoozeTheme.textSecondary, fontSize: 15)),
          ]),
        ),

        const SizedBox(height: 24),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: _goals.length,
            itemBuilder: (_, i) {
              final (emoji, title, desc) = _goals[i];
              final selected = _selectedGoal == title;
              return GestureDetector(
                onTap: () => setState(() => _selectedGoal = title),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: selected
                        ? NoozeTheme.accent
                        : NoozeTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? NoozeTheme.accent
                          : NoozeTheme.divider,
                    ),
                  ),
                  child: Row(children: [
                    Text(emoji,
                        style: TextStyle(
                            fontSize: 26,
                            color: selected ? null : null)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : NoozeTheme.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                )),
                            const SizedBox(height: 2),
                            Text(desc,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white70
                                      : NoozeTheme.textSecondary,
                                  fontSize: 12,
                                )),
                          ]),
                    ),
                    if (selected)
                      const Icon(Icons.check_circle_rounded,
                          color: Colors.white, size: 22),
                  ]),
                ),
              );
            },
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(32, 12, 32, 48),
          child: _cta('Continue', _canProceedFromGoal ? _next : null),
        ),
      ]),
    );
  }

  // ── STEP 3: Sound & vibration prefs ──────────────────────────────

  Widget _buildPrefsStep() {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(children: [
          const Spacer(flex: 2),

          _stepLabel('STEP 3 OF 4'),
          const SizedBox(height: 16),

          const Text('How should we\nwake you up?',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: NoozeTheme.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              )),

          const SizedBox(height: 6),
          const Text('You can change these later in Settings.',
              style: TextStyle(
                  color: NoozeTheme.textSecondary, fontSize: 14)),

          const SizedBox(height: 36),

          // Sound toggle
          _prefToggle(
            icon: Icons.volume_up_rounded,
            title: 'Alarm Sound',
            subtitle: 'Play ringtone when alarm fires',
            value: _soundOn,
            onChanged: (v) => setState(() => _soundOn = v),
          ),

          const SizedBox(height: 12),

          // Vibration toggle
          _prefToggle(
            icon: Icons.vibration_rounded,
            title: 'Vibration',
            subtitle: 'Vibrate when alarm fires',
            value: _vibrateOn,
            onChanged: (v) => setState(() => _vibrateOn = v),
          ),

          const SizedBox(height: 12),

          // Warning if both off
          AnimatedOpacity(
            opacity: (!_soundOn && !_vibrateOn) ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: NoozeTheme.coralLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(children: [
                Icon(Icons.warning_amber_rounded,
                    color: NoozeTheme.coral, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Heads up — with both off, you may not wake up!',
                    style: TextStyle(
                        color: NoozeTheme.coral,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
            ),
          ),

          const Spacer(flex: 3),

          _cta('Continue', _next),
          const SizedBox(height: 48),
        ]),
      ),
    );
  }

  // ── STEP 4: Set first alarm ───────────────────────────────────────

  Widget _buildAlarmStep() {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(children: [
          const Spacer(flex: 2),

          _stepLabel('STEP 4 OF 4'),
          const SizedBox(height: 16),

          const Text('Set your\nfirst alarm',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: NoozeTheme.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              )),

          const SizedBox(height: 8),
          const Text(
            'Create an alarm to complete setup.\nYou can always edit or add more later.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: NoozeTheme.textSecondary, fontSize: 14,
                height: 1.5),
          ),

          const SizedBox(height: 36),

          // Alarm created success state
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _alarmCreated
                ? _alarmCreatedBadge()
                : _setAlarmButton(),
          ),

          const Spacer(flex: 3),

          _cta(
            _alarmCreated ? '🎉  Start Using Nooze' : 'Skip for now',
            _alarmCreated
                ? _saveAndFinish
                : () async {
                    await _saveAndFinish();
                  },
            filled: _alarmCreated,
            color: _alarmCreated ? NoozeTheme.accent : null,
          ),

          const SizedBox(height: 48),
        ]),
      ),
    );
  }

  Widget _setAlarmButton() {
    return GestureDetector(
      key: const ValueKey('set'),
      onTap: () async {
        final ok = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => const AddEditAlarmScreen()),
        );
        if (ok == true) setState(() => _alarmCreated = true);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: NoozeTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: NoozeTheme.accent.withOpacity(0.3), width: 2),
        ),
        child: Column(children: [
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: NoozeTheme.accentLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add_alarm_rounded,
                color: NoozeTheme.accent, size: 30),
          ),
          const SizedBox(height: 12),
          const Text('Tap to set your alarm',
              style: TextStyle(
                color: NoozeTheme.accent,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 4),
          const Text('Choose time, task & difficulty',
              style: TextStyle(
                  color: NoozeTheme.textSecondary, fontSize: 13)),
        ]),
      ),
    );
  }

  Widget _alarmCreatedBadge() {
    return Container(
      key: const ValueKey('done'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF5F0),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: NoozeTheme.success.withOpacity(0.4), width: 2),
      ),
      child: Column(children: [
        Container(
          width: 60, height: 60,
          decoration: const BoxDecoration(
            color: Color(0xFFD0EDE3),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded,
              color: NoozeTheme.success, size: 32),
        ),
        const SizedBox(height: 12),
        const Text('Alarm created! ✅',
            style: TextStyle(
              color: NoozeTheme.success,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            )),
        const SizedBox(height: 4),
        const Text('You\'re all set — let\'s go!',
            style: TextStyle(
                color: NoozeTheme.textSecondary, fontSize: 13)),
      ]),
    );
  }

  // ── Reusable widgets ──────────────────────────────────────────────

  Widget _stepLabel(String text) => Text(text,
      style: const TextStyle(
        color: NoozeTheme.accentMid,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
      ));

  Widget _cta(String label, VoidCallback? onTap,
      {bool filled = true, Color? color}) {
    final bg = color ?? NoozeTheme.accent;
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: filled
              ? (enabled ? bg : NoozeTheme.divider)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: filled
              ? null
              : Border.all(color: NoozeTheme.divider),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: filled
                ? (enabled ? Colors.white : NoozeTheme.textSecondary)
                : NoozeTheme.textSecondary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _prefToggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: value ? NoozeTheme.accentLight : NoozeTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: value ? NoozeTheme.accent.withOpacity(0.4) : NoozeTheme.divider,
          ),
        ),
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: value ? NoozeTheme.accent : NoozeTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon,
                color: value ? Colors.white : NoozeTheme.textSecondary,
                size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                    color: value
                        ? NoozeTheme.textPrimary
                        : NoozeTheme.textSecondary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  )),
              Text(subtitle,
                  style: const TextStyle(
                      color: NoozeTheme.textSecondary,
                      fontSize: 12)),
            ]),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: NoozeTheme.accent,
          ),
        ]),
      ),
    );
  }
}
