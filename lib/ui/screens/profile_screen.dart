import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/fmt.dart';
import '../../data/models/settings.dart';
import '../../providers/app_providers.dart';
import '../../services/auth_service.dart';
import '../widgets/common.dart';
import '../widgets/form_widgets.dart';
import 'data_management_screen.dart';
import 'notifications_screen.dart';
import 'semester_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final s = data.settings;
    final profile = data.profile;
    final p = context.pal;
    final f = context.fmt;
    final n = ref.read(appDataProvider.notifier);

    final initials = profile.name.trim().isEmpty
        ? '؟'
        : profile.name
            .trim()
            .split(' ')
            .take(2)
            .map((w) => w.characters.first)
            .join();
    final subtitle = [
      profile.major,
      if (profile.entryYear.isNotEmpty)
        context.tr('entry_year_x', {'y': f.digits(profile.entryYear)}),
    ].where((e) => e.isNotEmpty).join(' • ');

    Widget tile(IconData icon, String title,
        {String? value, VoidCallback? onTap, Widget? trailing, Color? color}) {
      return ListTile(
        onTap: onTap,
        leading: IconBox(icon: icon, color: color ?? p.primary, size: 34),
        title: Text(title, style: AppText.of(13, w: FontWeight.w700)),
        subtitle: value == null
            ? null
            : Text(value,
                style: AppText.of(11).copyWith(color: p.onSurfaceVariant)),
        trailing: trailing ??
            (onTap == null
                ? null
                : Icon(Icons.chevron_right, color: p.onSurfaceVariant)),
      );
    }

    return Scaffold(
      appBar: PageAppBar(
        showBack: false,
        title: context.tr('profile_title'),
        actions: [
          IconSquare(
            icon: Icons.edit_outlined,
            tooltip: context.tr('edit'),
            onTap: () =>
                showFormSheet(context, (_) => const _EditProfileSheet()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: p.primaryContainer,
                  child: Text(initials,
                      style: AppText.of(20, w: FontWeight.w700)
                          .copyWith(color: p.onPrimaryContainer)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          profile.name.isEmpty
                              ? context.tr('no_name')
                              : profile.name,
                          style: AppText.of(16, w: FontWeight.w700)),
                      if (subtitle.isNotEmpty)
                        Text(subtitle,
                            style: AppText.of(11)
                                .copyWith(color: p.onSurfaceVariant)),
                      if (profile.studentId.isNotEmpty)
                        Text(
                            '${context.tr('student_id')}: ${f.digits(profile.studentId)}',
                            style: AppText.of(11)
                                .copyWith(color: p.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat(
                  label: context.tr('kpi_gpa'),
                  value: profile.gpa == null
                      ? '—'
                      : f.number(profile.gpa!, decimals: 2),
                  color: p.primary),
              const SizedBox(width: 8),
              _Stat(
                  label: context.tr('kpi_units'),
                  value: f.digits(data.activeCredits),
                  color: p.secondary),
              const SizedBox(width: 8),
              _Stat(
                  label: context.tr('courses_title'),
                  value: f.digits(data.activeCourses.length),
                  color: p.tertiary),
            ],
          ),
          const SizedBox(height: 18),
          _Group(title: context.tr('academic'), children: [
            tile(Icons.school_outlined, context.tr('semester_management'),
                value: data.activeSemester?.title,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SemesterScreen()))),
            tile(Icons.notifications_none_rounded, context.tr('notifications'),
                color: p.warning,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationsScreen()))),
          ]),
          const SizedBox(height: 12),
          _Group(title: context.tr('appearance'), children: [
            tile(Icons.language, context.tr('language'),
                color: p.secondary,
                trailing: SegmentedButton<String>(
                  showSelectedIcon: false,
                  style:
                      const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: const [
                    ButtonSegment(value: 'fa', label: Text('فارسی')),
                    ButtonSegment(value: 'en', label: Text('English')),
                  ],
                  selected: {s.languageCode},
                  onSelectionChanged: (v) => n
                      .updateSettings((x) => x.copyWith(languageCode: v.first)),
                )),
            tile(Icons.dark_mode_outlined, context.tr('theme'),
                color: p.tertiary,
                trailing: DropdownButton<String>(
                  value: s.themeMode,
                  underline: const SizedBox.shrink(),
                  style: AppText.of(12, w: FontWeight.w700)
                      .copyWith(color: p.primary),
                  items: [
                    for (final m in const ['system', 'light', 'dark'])
                      DropdownMenuItem(
                          value: m, child: Text(context.tr('theme_$m')))
                  ],
                  onChanged: (v) =>
                      n.updateSettings((x) => x.copyWith(themeMode: v)),
                )),
            tile(Icons.view_week_outlined, context.tr('week_start'),
                trailing: DropdownButton<int>(
                  value: s.weekStartDay,
                  underline: const SizedBox.shrink(),
                  style: AppText.of(12, w: FontWeight.w700)
                      .copyWith(color: p.primary),
                  items: [
                    for (final d in const [1, 2, 3])
                      DropdownMenuItem(value: d, child: Text(f.weekdayName(d)))
                  ],
                  onChanged: (v) =>
                      n.updateSettings((x) => x.copyWith(weekStartDay: v)),
                )),
          ]),
          const SizedBox(height: 12),
          _Group(title: context.tr('security'), children: [
            SwitchListTile(
              secondary:
                  IconBox(icon: Icons.lock_outline, color: p.error, size: 34),
              title: Text(context.tr('pin_lock'),
                  style: AppText.of(13, w: FontWeight.w700)),
              subtitle: Text(context.tr('pin_lock_hint'),
                  style: AppText.of(11).copyWith(color: p.onSurfaceVariant)),
              value: s.pinEnabled,
              onChanged: (v) =>
                  v ? _setupPin(context, ref) : _disablePin(context, ref),
            ),
            if (s.pinEnabled)
              SwitchListTile(
                secondary:
                    IconBox(icon: Icons.fingerprint, color: p.error, size: 34),
                title: Text(context.tr('biometric'),
                    style: AppText.of(13, w: FontWeight.w700)),
                value: s.biometricEnabled,
                onChanged: (v) async {
                  if (v) {
                    final auth = AuthService();
                    if (!await auth.biometricAvailable()) {
                      if (context.mounted)
                        showSnack(context, context.tr('biometric_unavailable'));
                      return;
                    }
                    final ok =
                        await auth.authenticate(context.tr('biometric_reason'));
                    if (!ok) return;
                  }
                  n.updateSettings((x) => x.copyWith(biometricEnabled: v));
                },
              ),
          ]),
          const SizedBox(height: 12),
          _Group(title: context.tr('data'), children: [
            tile(Icons.storage_outlined, context.tr('data_management'),
                value:
                    context.tr('n_records', {'n': f.digits(data.recordCount)}),
                color: p.secondary,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const DataManagementScreen()))),
            tile(Icons.info_outline, context.tr('about'),
                value: 'CampusLife 1.0.0',
                color: p.onSurfaceVariant,
                onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'CampusLife',
                      applicationVersion: '1.0.0',
                      applicationIcon:
                          Image.asset('assets/images/logo.png', width: 48),
                      children: [Text(context.tr('about_text'))],
                    )),
          ]),
        ],
      ),
    );
  }

  Future<void> _setupPin(BuildContext context, WidgetRef ref) async {
    final pin = await showDialog<String>(
        context: context, builder: (_) => const _PinSetupDialog());
    if (pin == null) return;
    ref.read(appDataProvider.notifier).updateSettings(
        (x) => x.copyWith(pinEnabled: true, pinHash: AuthService.hashPin(pin)));
    if (context.mounted) showSnack(context, context.tr('pin_enabled'));
  }

  Future<void> _disablePin(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: context.tr('disable_pin'),
      message: context.tr('disable_pin_msg'),
      confirmLabel: context.tr('disable'),
    );
    if (ok) {
      ref
          .read(appDataProvider.notifier)
          .updateSettings((x) => x.copyWith(clearPin: true));
    }
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
          child: Text(title,
              style: AppText.of(12, w: FontWeight.w700)
                  .copyWith(color: p.onSurfaceVariant)),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Expanded(
      child: AppCard(
        radius: AppRadius.md,
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Text(value,
                style:
                    AppText.of(16, w: FontWeight.w700).copyWith(color: color)),
            const SizedBox(height: 2),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.of(10, w: FontWeight.w700)
                    .copyWith(color: p.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet();

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final UserProfile _p = ref.read(appDataProvider).profile;
  late final _name = TextEditingController(text: _p.name);
  late final _major = TextEditingController(text: _p.major);
  late final _faculty = TextEditingController(text: _p.faculty);
  late final _id = TextEditingController(text: _p.studentId);
  late final _year = TextEditingController(text: _p.entryYear);
  late final _gpa = TextEditingController(text: _p.gpa?.toString() ?? '');

  @override
  void dispose() {
    for (final c in [_name, _major, _faculty, _id, _year, _gpa]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: context.tr('edit_profile'),
      onSubmit: () {
        final gpaText = Fmt.toAscii(_gpa.text.trim());
        final gpa = double.tryParse(gpaText);
        if (gpaText.isNotEmpty && (gpa == null || gpa < 0 || gpa > 20)) {
          showSnack(context, context.tr('gpa_invalid'));
          return;
        }
        ref.read(appDataProvider.notifier).updateProfile(UserProfile(
              name: _name.text.trim(),
              major: _major.text.trim(),
              faculty: _faculty.text.trim(),
              studentId: Fmt.toAscii(_id.text.trim()),
              entryYear: Fmt.toAscii(_year.text.trim()),
              gpa: gpa,
            ));
        Navigator.pop(context);
      },
      children: [
        AppTextField(controller: _name, label: context.tr('full_name')),
        AppTextField(controller: _major, label: context.tr('major')),
        AppTextField(controller: _faculty, label: context.tr('faculty')),
        Row(
          children: [
            Expanded(
                child: AppTextField(
                    controller: _id,
                    label: context.tr('student_id'),
                    keyboardType: TextInputType.number)),
            const SizedBox(width: 10),
            Expanded(
                child: AppTextField(
                    controller: _year,
                    label: context.tr('entry_year'),
                    keyboardType: TextInputType.number)),
          ],
        ),
        AppTextField(
            controller: _gpa,
            label: context.tr('kpi_gpa'),
            hint: '0 – 20',
            keyboardType: const TextInputType.numberWithOptions(decimal: true)),
      ],
    );
  }
}

class _PinSetupDialog extends StatefulWidget {
  const _PinSetupDialog();

  @override
  State<_PinSetupDialog> createState() => _PinSetupDialogState();
}

class _PinSetupDialogState extends State<_PinSetupDialog> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('set_pin'),
          style: AppText.of(15, w: FontWeight.w700)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _a,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: InputDecoration(
                labelText: context.tr('new_pin'), counterText: ''),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _b,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: InputDecoration(
                labelText: context.tr('repeat_pin'),
                counterText: '',
                errorText: _error),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
          onPressed: () {
            final a = Fmt.toAscii(_a.text);
            final b = Fmt.toAscii(_b.text);
            if (!RegExp(r'^\d{4}$').hasMatch(a)) {
              setState(() => _error = context.tr('pin_4_digits'));
            } else if (a != b) {
              setState(() => _error = context.tr('pin_mismatch'));
            } else {
              Navigator.pop(context, a);
            }
          },
          child: Text(context.tr('save')),
        ),
      ],
    );
  }
}
