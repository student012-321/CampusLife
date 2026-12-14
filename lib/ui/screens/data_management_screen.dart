import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/backup_codec.dart';
import '../../providers/app_providers.dart';
import '../widgets/common.dart';

/// Local data management: JSON export / import, sample data and reset.
class DataManagementScreen extends ConsumerWidget {
  const DataManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final p = context.pal;
    final f = context.fmt;
    final n = ref.read(appDataProvider.notifier);

    final lastBackup = data.activity.where((a) => a.kind == 'backup').toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    Widget action(
        IconData icon, String title, String subtitle, VoidCallback onTap,
        {Color? color}) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: [
            IconBox(icon: icon, color: color ?? p.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.of(13, w: FontWeight.w700)),
                  Text(subtitle,
                      style:
                          AppText.of(11).copyWith(color: p.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: PageAppBar(title: context.tr('data_management')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              children: [
                InfoRow(
                    icon: Icons.storage_outlined,
                    label: context.tr('storage'),
                    value: context.tr('local_only')),
                InfoRow(
                    icon: Icons.format_list_numbered,
                    label: context.tr('records'),
                    value: f.digits(data.recordCount)),
                InfoRow(
                    icon: Icons.backup_outlined,
                    label: context.tr('last_backup'),
                    value: lastBackup.isEmpty
                        ? context.tr('never')
                        : f.dateTime(DateTime.fromMillisecondsSinceEpoch(
                            lastBackup.first.createdAt))),
              ],
            ),
          ),
          const SizedBox(height: 14),
          action(Icons.file_download_outlined, context.tr('export_json'),
              context.tr('export_json_hint'), () => _export(context, ref)),
          const SizedBox(height: 10),
          action(Icons.file_upload_outlined, context.tr('import_json'),
              context.tr('import_json_hint'), () => _import(context, ref),
              color: p.secondary),
          const SizedBox(height: 10),
          action(Icons.dataset_outlined, context.tr('load_sample'),
              context.tr('load_sample_hint'), () async {
            final ok = await confirmDialog(context,
                title: context.tr('load_sample'),
                message: context.tr('replace_all_msg'),
                confirmLabel: context.tr('confirm'));
            if (ok) {
              n.loadSampleData();
              if (context.mounted)
                showSnack(context, context.tr('sample_loaded'));
            }
          }, color: p.tertiary),
          const SizedBox(height: 10),
          action(Icons.delete_forever_outlined, context.tr('clear_all'),
              context.tr('clear_all_hint'), () async {
            final ok = await confirmDialog(context,
                title: context.tr('clear_all'),
                message: context.tr('clear_all_msg'),
                confirmLabel: context.tr('delete'),
                destructive: true);
            if (ok) {
              n.clearAll();
              if (context.mounted)
                showSnack(context, context.tr('all_cleared'));
            }
          }, color: p.error),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final data = ref.read(appDataProvider);
    final text = BackupCodec.encodeString(data);
    final stamp = DateTime.now();
    final name =
        'campuslife_backup_${stamp.year}${stamp.month.toString().padLeft(2, '0')}${stamp.day.toString().padLeft(2, '0')}.json';
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: context.tr('export_json'),
        fileName: name,
        type: FileType.custom,
        allowedExtensions: const ['json'],
        bytes: Uint8List.fromList(utf8.encode(text)),
      );
      if (path == null) return; // cancelled
      ref.read(appDataProvider.notifier).logActivity('backup', 'backup_ok');
      if (context.mounted) showSnack(context, context.tr('export_done'));
    } catch (_) {
      if (context.mounted) showSnack(context, context.tr('export_failed'));
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final bytes = result.files.first.bytes;
      if (bytes == null) throw const FormatException('empty');
      final imported = BackupCodec.decode(utf8.decode(bytes));
      if (!context.mounted) return;
      final ok = await confirmDialog(
        context,
        title: context.tr('import_json'),
        message: context.tr('import_confirm', {
          'n': context.fmt.digits(imported.recordCount),
        }),
        confirmLabel: context.tr('import_action'),
        destructive: true,
      );
      if (!ok) return;
      final n = ref.read(appDataProvider.notifier);
      n.replaceAll(imported);
      n.logActivity('restore', 'restore_ok');
      if (context.mounted) showSnack(context, context.tr('import_done'));
    } on FormatException {
      if (context.mounted) showSnack(context, context.tr('import_invalid'));
    } catch (_) {
      if (context.mounted) showSnack(context, context.tr('import_failed'));
    }
  }
}
