import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'logic/reminder_planner.dart';
import 'providers/app_providers.dart';
import 'services/notification_service.dart';
import 'ui/screens/auth_screens.dart';
import 'ui/screens/home_shell.dart';

class CampusLifeApp extends ConsumerWidget {
  const CampusLifeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CampusLife',
      locale: locale,
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      builder: (context, child) => ClampedTextScale(child: child!),
      home: const AppGate(),
    );
  }
}

/// Decides what to show: splash -> onboarding -> lock -> app. It also keeps
/// the device reminders in sync with the data and re-locks the app when it
/// returns from the background after a while.
class AppGate extends ConsumerStatefulWidget {
  const AppGate({super.key});

  @override
  ConsumerState<AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<AppGate> with WidgetsBindingObserver {
  static const _relockAfter = Duration(seconds: 30);

  bool _splashDone = false;
  bool _unlocked = false;
  DateTime? _pausedAt;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _splashDone = true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleSync());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final at = _pausedAt;
      if (at != null && DateTime.now().difference(at) > _relockAfter) {
        if (ref.read(settingsProvider).pinEnabled) {
          setState(() => _unlocked = false);
        }
      }
      _scheduleSync();
    }
  }

  void _scheduleSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(milliseconds: 800), () async {
      final data = ref.read(appDataProvider);
      await ref.read(notificationServiceProvider).sync(
          planReminders(data, DateTime.now()), data.settings.languageCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Any data / settings change re-plans the reminders.
    ref.listen(appDataProvider, (_, __) => _scheduleSync());
    final settings = ref.watch(settingsProvider);

    if (!_splashDone) return const SplashScreen();
    if (!settings.onboardingDone) return const OnboardingScreen();
    if (settings.pinEnabled && !_unlocked) {
      return LockScreen(onUnlocked: () => setState(() => _unlocked = true));
    }
    return const HomeShell();
  }
}

/// Caps the system font scale so layouts stay usable (accessibility vs. layout).
class ClampedTextScale extends StatelessWidget {
  const ClampedTextScale({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
      child: child,
    );
  }
}
