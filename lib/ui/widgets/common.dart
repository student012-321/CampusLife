import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fmt.dart';
import '../../providers/app_providers.dart';

/// Shortcuts used by every screen.
extension AppContext on BuildContext {
  String get lang => Localizations.localeOf(this).languageCode;
  bool get isFa => lang == 'fa';
  Fmt get fmt => Fmt(lang);
  String tr(String key, [Map<String, Object?> params = const {}]) =>
      AppStrings.get(lang, key, params);
  AppPalette get pal => Theme.of(this).brightness == Brightness.dark
      ? AppPalette.dark
      : AppPalette.light;
  Brightness get brightness => Theme.of(this).brightness;

  /// First day of the week (1 = Saturday) chosen in the settings.
  int get weekStart => ProviderScope.containerOf(this)
      .read(settingsProvider.select((s) => s.weekStartDay));

  /// Course accent colour adjusted for the current theme.
  Color courseColor(String hex) =>
      CourseColors.forBrightness(CourseColors.parse(hex), brightness);
}

void showSnack(BuildContext context, String message,
    {String? actionLabel, VoidCallback? onAction}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    action: actionLabel == null
        ? null
        : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
  ));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final p = context.pal;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: AppText.of(16, w: FontWeight.w700)),
      content: Text(message,
          style: AppText.of(13).copyWith(color: p.onSurfaceVariant)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(context.tr('cancel')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            backgroundColor: destructive ? p.error : p.primary,
            foregroundColor: destructive ? Colors.white : p.onPrimary,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// White (surface container) rounded card with the 1px outline of the design.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.color,
    this.borderColor,
    this.radius = AppRadius.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final shape = BorderRadius.circular(radius);
    return Material(
      color: color ?? p.container,
      shape: RoundedRectangleBorder(
        borderRadius: shape,
        side: BorderSide(color: borderColor ?? p.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Coloured pill showing an [AcademicStatus] (never colour only: it has text).
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});
  final AcademicStatus status;

  static const _keys = {
    AcademicStatus.notStarted: 'status_not_started',
    AcademicStatus.inProgress: 'status_in_progress',
    AcademicStatus.completed: 'status_completed',
    AcademicStatus.overdue: 'status_overdue',
    AcademicStatus.extended: 'status_extended',
  };

  @override
  Widget build(BuildContext context) {
    final st = StatusPalette.of(status, context.brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: st.bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: st.border),
      ),
      child: Text(
        context.tr(_keys[status]!),
        style: AppText.of(10, w: FontWeight.w700).copyWith(color: st.fg),
      ),
    );
  }
}

/// Small coloured tag with the course name (tinted background).
class CourseTag extends StatelessWidget {
  const CourseTag({super.key, required this.title, required this.colorHex});
  final String title;
  final String colorHex;

  @override
  Widget build(BuildContext context) {
    final c = context.courseColor(colorHex);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.o(context.pal.isDark ? 0.22 : 0.10),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.of(10, w: FontWeight.w700).copyWith(color: c)),
    );
  }
}

class AppProgressBar extends StatelessWidget {
  const AppProgressBar(
      {super.key, required this.value, this.color, this.height = 6});
  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor: p.containerHighest,
        valueColor: AlwaysStoppedAnimation(color ?? p.primary),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
      {super.key, required this.title, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      children: [
        Expanded(
          child: Text(title, style: AppText.of(14, w: FontWeight.w700)),
        ),
        if (actionLabel != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(actionLabel!,
                  style: AppText.of(11, w: FontWeight.w700)
                      .copyWith(color: p.primary)),
            ),
          ),
      ],
    );
  }
}

/// Empty state block (Phase 4 of the design: icon + title + text + button).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Center(
      child: Padding(
        padding:
            EdgeInsets.symmetric(horizontal: 24, vertical: compact ? 18 : 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 52 : 72,
              height: compact ? 52 : 72,
              decoration: BoxDecoration(
                  color: p.primaryContainer, shape: BoxShape.circle),
              child: Icon(icon,
                  size: compact ? 26 : 34, color: p.onPrimaryContainer),
            ),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center,
                style: AppText.of(14, w: FontWeight.w700)),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(message!,
                  textAlign: TextAlign.center,
                  style: AppText.of(12).copyWith(color: p.onSurfaceVariant)),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Top bar used by inner screens: back button, title, subtitle, actions.
class PageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PageAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Material(
      color: p.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.outlineVariant)),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 64,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.of(16, w: FontWeight.w700)),
                        if (subtitle != null)
                          Text(subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.of(11)
                                  .copyWith(color: p.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  ...actions,
                  if (showBack) ...[
                    const SizedBox(width: 8),
                    IconSquare(
                      icon: Icons.chevron_left,
                      tooltip: context.tr('back'),
                      onTap: () => Navigator.maybePop(context),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 38x38 rounded square icon button (back button / app bar actions).
class IconSquare extends StatelessWidget {
  const IconSquare({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color,
    this.badge = false,
    this.circle = false,
    this.size = 38,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? color;
  final bool badge;
  final bool circle;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final shape = circle
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    final button = Material(
      color: p.isDark ? p.containerHigh : p.surfaceVariant,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 20, color: color ?? p.onSurface),
              if (badge)
                PositionedDirectional(
                  top: 8,
                  end: 9,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: p.error,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.surface, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// Small coloured square holding an icon (list leading icons).
class IconBox extends StatelessWidget {
  const IconBox(
      {super.key, required this.icon, required this.color, this.size = 36});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.o(context.pal.isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: size * 0.52, color: color),
    );
  }
}

/// Selectable pill used for filters and tabs.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Material(
      color: selected ? p.primary : p.container,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? p.primary : p.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: AppText.of(12, w: FontWeight.w700).copyWith(
                      color: selected ? p.onPrimary : p.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Key-value row used inside detail cards.
class InfoRow extends StatelessWidget {
  const InfoRow(
      {super.key,
      required this.icon,
      required this.label,
      required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: p.onSurfaceVariant),
          const SizedBox(width: 8),
          Text('$label: ',
              style: AppText.of(11).copyWith(color: p.onSurfaceVariant)),
          Expanded(
            child: Text(value, style: AppText.of(12, w: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
