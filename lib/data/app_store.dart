import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_data.dart';
import 'backup_codec.dart';
import 'models/settings.dart';

/// Local persistence. The whole data set is stored as one JSON document (the
/// same nested format as the export) in SharedPreferences. Settings are kept
/// in their own key because they contain the PIN hash, which is never part of
/// a backup file.
///
/// The rest of the app only talks to [AppData] so this class can be replaced
/// by a Drift / SQLite implementation without touching the UI.
class AppStore {
  AppStore(this._prefs);

  final SharedPreferences _prefs;

  static const _dataKey = 'campuslife.data.v1';
  static const _settingsKey = 'campuslife.settings.v1';

  static Future<AppStore> open() async =>
      AppStore(await SharedPreferences.getInstance());

  /// Returns null on first launch (or when the stored data is unreadable).
  AppData? load() {
    final raw = _prefs.getString(_dataKey);
    if (raw == null) return null;
    try {
      final settingsRaw = _prefs.getString(_settingsKey);
      final settings = settingsRaw == null
          ? const AppSettings()
          : AppSettings.fromJson(
              jsonDecode(settingsRaw) as Map<String, dynamic>);
      final data = BackupCodec.decode(raw, keepSettings: settings);
      return data.copyWith(settings: settings);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(AppData data) async {
    await _prefs.setString(_dataKey, BackupCodec.encodeString(data));
    await _prefs.setString(_settingsKey, jsonEncode(data.settings.toJson()));
  }
}
