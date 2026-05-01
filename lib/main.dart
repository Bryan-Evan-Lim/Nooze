// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/alarm_ringing_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/alarm_service.dart';
import 'services/database_service.dart';
import 'services/user_preferences.dart';
import 'services/pro_service.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp, DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: NoozeTheme.background,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  await AlarmService().initialize();
  await ProService().initialize();
  final onboardingDone = await UserPreferences().isOnboardingDone;
  runApp(NoozeApp(showOnboarding: !onboardingDone));
}

class NoozeApp extends StatelessWidget {
  final bool showOnboarding;
  const NoozeApp({super.key, required this.showOnboarding});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nooze',
      debugShowCheckedModeBanner: false,
      theme: NoozeTheme.theme,
      navigatorKey: navigatorKey,
      onGenerateRoute: _onGenerateRoute,
      home: showOnboarding
          ? OnboardingScreen(onComplete: _navigateToMain)
          : const RootShell(),
    );
  }

  void _navigateToMain() {
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RootShell()),
      (route) => false,
    );
  }

  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    if (settings.name == '/ringing') {
      final alarmId = settings.arguments as int?;
      return MaterialPageRoute(
        builder: (_) => _RingingLoader(alarmId: alarmId),
        fullscreenDialog: true,
      );
    }
    return null;
  }
}

class _RingingLoader extends StatefulWidget {
  final int? alarmId;
  const _RingingLoader({this.alarmId});
  @override
  State<_RingingLoader> createState() => _RingingLoaderState();
}

class _RingingLoaderState extends State<_RingingLoader> {
  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (widget.alarmId == null) { if (mounted) Navigator.pop(context); return; }
    final alarms = await DatabaseService().getAllAlarms();
    final alarm = alarms.where((a) => a.id == widget.alarmId).firstOrNull;
    if (!mounted) return;
    if (alarm == null) { Navigator.pop(context); return; }
    Navigator.pushReplacement(context, MaterialPageRoute(
      builder: (_) => AlarmRingingScreen(alarm: alarm), fullscreenDialog: true));
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
      backgroundColor: NoozeTheme.background,
      body: Center(child: CircularProgressIndicator(color: NoozeTheme.accent)));
}

// ── Root shell with 3 tabs ────────────────────────────────────────────────────

class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> with WidgetsBindingObserver {
  int _index = 0;
  static const _tabs = [HomeScreen(), ProgressScreen(), SettingsScreen()];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkLaunchAlarm());
  }

  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkLaunchAlarm();
  }

  Future<void> _checkLaunchAlarm() async {
    final alarmId = await AlarmService().getLaunchAlarmId();
    if (alarmId != null && mounted) {
      Navigator.of(context).pushNamed('/ringing', arguments: alarmId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NoozeTheme.background,
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: _buildNav(),
    );
  }

  Widget _buildNav() {
    return Container(
      decoration: const BoxDecoration(
        color: NoozeTheme.surface,
        border: Border(top: BorderSide(color: NoozeTheme.divider)),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(icon: Icons.alarm_rounded, label: 'Alarms',
                  selected: _index == 0, onTap: () => setState(() => _index = 0)),
              _NavItem(icon: Icons.bar_chart_rounded, label: 'Progress',
                  selected: _index == 1, onTap: () => setState(() => _index = 1)),
              _NavItem(icon: Icons.settings_outlined, label: 'Settings',
                  selected: _index == 2, onTap: () => setState(() => _index = 2)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label,
      required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? NoozeTheme.accent : NoozeTheme.textSecondary;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 80,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: selected ? NoozeTheme.accentLight : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(
            color: color, fontSize: 10,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
          )),
        ]),
      ),
    );
  }
}
