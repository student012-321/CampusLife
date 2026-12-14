import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/auth_service.dart';
import '../widgets/common.dart';

/// Splash: logo + name for a moment.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      backgroundColor: p.isDark ? p.background : Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo.png', width: 140, height: 140),
            const SizedBox(height: 16),
            Text(context.tr('app_name'),
                style: AppText.of(26, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(context.tr('app_tagline'),
                style: AppText.of(12).copyWith(color: p.onSurfaceVariant)),
            const SizedBox(height: 28),
            SizedBox(
              width: 120,
              child: LinearProgressIndicator(
                minHeight: 4,
                borderRadius: BorderRadius.circular(4),
                backgroundColor: p.containerHighest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two-step first launch flow: welcome, then language and theme.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  late String _lang = ref.read(languageProvider);
  String _theme = 'system';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    // Language is applied live so the person sees the change immediately.
    final tr = (String k) => context.tr(k);

    Widget option(String value, String groupValue, String text,
        ValueChanged<String> onTap) {
      final sel = value == groupValue;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppCard(
          onTap: () => onTap(value),
          borderColor: sel ? p.primary : null,
          color: sel ? p.primaryContainer : null,
          child: Row(
            children: [
              Expanded(
                  child: Text(text, style: AppText.of(14, w: FontWeight.w700))),
              Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: sel ? p.primary : p.onSurfaceVariant),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: _step == 0
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset('assets/images/logo.png', width: 150),
                          const SizedBox(height: 20),
                          Text(tr('onb_title'),
                              textAlign: TextAlign.center,
                              style: AppText.of(22, w: FontWeight.w700)),
                          const SizedBox(height: 10),
                          Text(tr('onb_text'),
                              textAlign: TextAlign.center,
                              style: AppText.of(13)
                                  .copyWith(color: p.onSurfaceVariant)),
                        ],
                      )
                    : ListView(
                        children: [
                          const SizedBox(height: 24),
                          Text(tr('onb_prefs_title'),
                              style: AppText.of(20, w: FontWeight.w700)),
                          const SizedBox(height: 20),
                          Text(tr('language'),
                              style: AppText.of(12, w: FontWeight.w700)),
                          const SizedBox(height: 8),
                          option('fa', _lang, 'فارسی', (v) {
                            setState(() => _lang = v);
                            ref.read(appDataProvider.notifier).updateSettings(
                                (s) => s.copyWith(languageCode: v));
                          }),
                          option('en', _lang, 'English', (v) {
                            setState(() => _lang = v);
                            ref.read(appDataProvider.notifier).updateSettings(
                                (s) => s.copyWith(languageCode: v));
                          }),
                          const SizedBox(height: 12),
                          Text(tr('theme'),
                              style: AppText.of(12, w: FontWeight.w700)),
                          const SizedBox(height: 8),
                          for (final t in const ['system', 'light', 'dark'])
                            option(t, _theme, tr('theme_$t'), (v) {
                              setState(() => _theme = v);
                              ref.read(appDataProvider.notifier).updateSettings(
                                  (s) => s.copyWith(themeMode: v));
                            }),
                        ],
                      ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 2; i++)
                    Container(
                      width: i == _step ? 22 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i == _step ? p.primary : p.outline,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (_step == 0) {
                      setState(() => _step = 1);
                    } else {
                      ref
                          .read(appDataProvider.notifier)
                          .completeOnboarding(language: _lang, theme: _theme);
                    }
                  },
                  child: Text(tr(_step == 0 ? 'start' : 'enter_app')),
                ),
              ),
              if (_step == 0)
                TextButton(
                  onPressed: () => ref
                      .read(appDataProvider.notifier)
                      .completeOnboarding(language: _lang, theme: _theme),
                  child: Text(tr('skip')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// PIN / biometric lock screen.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});
  final VoidCallback onUnlocked;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _pin = '';
  bool _error = false;
  final _auth = AuthService();

  @override
  void initState() {
    super.initState();
    if (ref.read(settingsProvider).biometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
    }
  }

  Future<void> _biometric() async {
    final ok = await _auth.authenticate(context.tr('biometric_reason'));
    if (ok && mounted) widget.onUnlocked();
  }

  void _press(String d) {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += d;
      _error = false;
    });
    if (_pin.length == 4) {
      final stored = ref.read(settingsProvider).pinHash;
      if (AuthService.verifyPin(_pin, stored)) {
        widget.onUnlocked();
      } else {
        setState(() {
          _error = true;
          _pin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = context.fmt;
    final bio = ref.watch(settingsProvider.select((s) => s.biometricEnabled));

    Widget key(String label, {VoidCallback? onTap, IconData? icon}) => Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            width: 72,
            height: 72,
            child: Material(
              color: p.container,
              shape: CircleBorder(side: BorderSide(color: p.outlineVariant)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: Center(
                  child: icon != null
                      ? Icon(icon, color: p.onSurface)
                      : Text(label, style: AppText.of(24, w: FontWeight.w500)),
                ),
              ),
            ),
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/logo.png', width: 72),
              const SizedBox(height: 14),
              Text(context.tr('enter_pin'),
                  style: AppText.of(16, w: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(_error ? context.tr('wrong_pin') : context.tr('app_locked'),
                  style: AppText.of(12)
                      .copyWith(color: _error ? p.error : p.onSurfaceVariant)),
              const SizedBox(height: 20),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 4; i++)
                    Container(
                      width: 14,
                      height: 14,
                      margin: const EdgeInsets.symmetric(horizontal: 7),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _pin.length ? p.primary : Colors.transparent,
                        border: Border.all(
                            color: _error ? p.error : p.primary, width: 1.5),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              for (final row in const [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9']
              ])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final d in row)
                      key(f.digits(d), onTap: () => _press(d))
                  ],
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  bio
                      ? key('', icon: Icons.fingerprint, onTap: _biometric)
                      : const SizedBox(width: 84, height: 84),
                  key(f.digits('0'), onTap: () => _press('0')),
                  key('', icon: Icons.backspace_outlined, onTap: () {
                    if (_pin.isNotEmpty)
                      setState(() => _pin = _pin.substring(0, _pin.length - 1));
                  }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
