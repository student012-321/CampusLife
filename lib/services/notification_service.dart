import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logic/reminder_planner.dart';
import '../logic/reminder_text.dart';

/// Device reminders through a tiny native Android implementation
/// (MainActivity.kt + Reminders.kt), so no extra plugin is needed.
class NotificationService {
  static const _channel = MethodChannel('campuslife/notifications');

  Future<void> init() async {}

  /// Returns true if the app may already show notifications; otherwise asks
  /// Android for the permission.
  Future<bool> requestPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      debugPrint('Notification permission failed: $e');
      return false;
    }
  }

  /// Replaces every scheduled reminder with [plan].
  Future<void> sync(List<PlannedReminder> plan, String lang) async {
    final items = [
      for (var i = 0; i < plan.length; i++)
        {
          'id': i,
          'at': plan[i].fireAt.millisecondsSinceEpoch,
          'title': composeReminder(plan[i], lang).title,
          'body': composeReminder(plan[i], lang).body,
        },
    ];
    try {
      await _channel.invokeMethod<void>('sync', items);
    } on MissingPluginException {
      // Not running on Android (e.g. tests).
    } on PlatformException catch (e) {
      debugPrint('Scheduling reminders failed: $e');
    }
  }
}

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService());
