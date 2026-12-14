/// Student profile + app settings + activity log entries.
library;

class UserProfile {
  const UserProfile({
    this.name = '',
    this.major = '',
    this.faculty = '',
    this.studentId = '',
    this.entryYear = '',
    this.gpa,
  });

  final String name;
  final String major;
  final String faculty;
  final String studentId; // optional per overview
  final String entryYear;
  final double? gpa; // cumulative GPA entered by the student (out of 20)

  UserProfile copyWith({
    String? name,
    String? major,
    String? faculty,
    String? studentId,
    String? entryYear,
    double? gpa,
    bool clearGpa = false,
  }) =>
      UserProfile(
        name: name ?? this.name,
        major: major ?? this.major,
        faculty: faculty ?? this.faculty,
        studentId: studentId ?? this.studentId,
        entryYear: entryYear ?? this.entryYear,
        gpa: clearGpa ? null : (gpa ?? this.gpa),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'major': major,
        'faculty': faculty,
        'studentId': studentId,
        'entryYear': entryYear,
        'gpa': gpa,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] as String? ?? '',
        major: j['major'] as String? ?? '',
        faculty: j['faculty'] as String? ?? '',
        studentId: j['studentId'] as String? ?? '',
        entryYear: j['entryYear'] as String? ?? '',
        gpa: (j['gpa'] as num?)?.toDouble(),
      );
}

/// 'system' | 'light' | 'dark'
class AppSettings {
  const AppSettings({
    this.languageCode = 'fa',
    this.themeMode = 'system',
    this.notificationsEnabled = true,
    this.classReminders = true,
    this.defaultReminderMinutes = 60,
    this.weekStartDay = 1,
    this.pinEnabled = false,
    this.pinHash,
    this.biometricEnabled = false,
    this.onboardingDone = false,
  });

  final String languageCode; // 'fa' | 'en'
  final String themeMode;
  final bool notificationsEnabled;
  final bool classReminders;
  final int defaultReminderMinutes;

  /// First day of the week in the *persian* numbering (1 = Saturday,
  /// 2 = Sunday, 3 = Monday).
  final int weekStartDay;
  final bool pinEnabled;
  final String? pinHash;
  final bool biometricEnabled;
  final bool onboardingDone;

  AppSettings copyWith({
    String? languageCode,
    String? themeMode,
    bool? notificationsEnabled,
    bool? classReminders,
    int? defaultReminderMinutes,
    int? weekStartDay,
    bool? pinEnabled,
    String? pinHash,
    bool clearPin = false,
    bool? biometricEnabled,
    bool? onboardingDone,
  }) =>
      AppSettings(
        languageCode: languageCode ?? this.languageCode,
        themeMode: themeMode ?? this.themeMode,
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        classReminders: classReminders ?? this.classReminders,
        defaultReminderMinutes:
            defaultReminderMinutes ?? this.defaultReminderMinutes,
        weekStartDay: weekStartDay ?? this.weekStartDay,
        pinEnabled: clearPin ? false : (pinEnabled ?? this.pinEnabled),
        pinHash: clearPin ? null : (pinHash ?? this.pinHash),
        biometricEnabled:
            clearPin ? false : (biometricEnabled ?? this.biometricEnabled),
        onboardingDone: onboardingDone ?? this.onboardingDone,
      );

  Map<String, dynamic> toJson() => {
        'languageCode': languageCode,
        'themeMode': themeMode,
        'notificationsEnabled': notificationsEnabled,
        'classReminders': classReminders,
        'defaultReminderMinutes': defaultReminderMinutes,
        'weekStartDay': weekStartDay,
        'pinEnabled': pinEnabled,
        'pinHash': pinHash,
        'biometricEnabled': biometricEnabled,
        'onboardingDone': onboardingDone,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        languageCode: j['languageCode'] as String? ?? 'fa',
        themeMode: j['themeMode'] as String? ?? 'system',
        notificationsEnabled: j['notificationsEnabled'] as bool? ?? true,
        classReminders: j['classReminders'] as bool? ?? true,
        defaultReminderMinutes: j['defaultReminderMinutes'] as int? ?? 60,
        weekStartDay: j['weekStartDay'] as int? ?? 1,
        pinEnabled: j['pinEnabled'] as bool? ?? false,
        pinHash: j['pinHash'] as String?,
        biometricEnabled: j['biometricEnabled'] as bool? ?? false,
        onboardingDone: j['onboardingDone'] as bool? ?? false,
      );
}

/// Entry of the notification centre history (e.g. "backup created").
class ActivityLog {
  const ActivityLog({
    required this.id,
    required this.kind,
    required this.title,
    this.body,
    required this.createdAt,
  });

  final int id;
  final String kind; // 'backup' | 'restore' | 'semester' ...
  final String title;
  final String? body;
  final int createdAt;

  /// Copy with a freshly allocated primary key.
  ActivityLog withId(int newId) =>
      ActivityLog.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'title': title,
        'body': body,
        'createdAt': createdAt,
      };

  factory ActivityLog.fromJson(Map<String, dynamic> j) => ActivityLog(
        id: j['id'] as int,
        kind: j['kind'] as String? ?? 'info',
        title: j['title'] as String,
        body: j['body'] as String?,
        createdAt: j['createdAt'] as int? ?? 0,
      );
}
