/// Semester, course and timetable entities (tables 2.1 - 2.3 of the schema).
library;

class Semester {
  const Semester({
    required this.id,
    required this.title,
    required this.startDate,
    required this.endDate,
    this.isArchived = false,
    this.gpa,
    this.totalCredits = 0,
    required this.createdAt,
  });

  final int id;
  final String title;
  final int startDate; // epoch ms
  final int endDate; // epoch ms
  final bool isArchived;
  final double? gpa;
  final int totalCredits;
  final int createdAt;

  Semester copyWith({
    String? title,
    int? startDate,
    int? endDate,
    bool? isArchived,
    double? gpa,
    bool clearGpa = false,
    int? totalCredits,
  }) =>
      Semester(
        id: id,
        title: title ?? this.title,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        isArchived: isArchived ?? this.isArchived,
        gpa: clearGpa ? null : (gpa ?? this.gpa),
        totalCredits: totalCredits ?? this.totalCredits,
        createdAt: createdAt,
      );

  /// Copy with a freshly allocated primary key.
  Semester withId(int newId) => Semester.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'startDate': startDate,
        'endDate': endDate,
        'isArchived': isArchived,
        'gpa': gpa,
        'totalCredits': totalCredits,
        'createdAt': createdAt,
      };

  factory Semester.fromJson(Map<String, dynamic> j) => Semester(
        id: j['id'] as int,
        title: j['title'] as String,
        startDate: j['startDate'] as int,
        endDate: j['endDate'] as int,
        isArchived: j['isArchived'] as bool? ?? false,
        gpa: (j['gpa'] as num?)?.toDouble(),
        totalCredits: j['totalCredits'] as int? ?? 0,
        createdAt: j['createdAt'] as int? ?? 0,
      );
}

class Course {
  const Course({
    required this.id,
    required this.semesterId,
    required this.title,
    required this.code,
    required this.instructor,
    this.credits = 3,
    required this.colorHex,
    this.defaultRoom,
    required this.createdAt,
  });

  final int id;
  final int semesterId;
  final String title;
  final String code;
  final String instructor;
  final int credits;
  final String colorHex;
  final String? defaultRoom;
  final int createdAt;

  Course copyWith({
    String? title,
    String? code,
    String? instructor,
    int? credits,
    String? colorHex,
    String? defaultRoom,
  }) =>
      Course(
        id: id,
        semesterId: semesterId,
        title: title ?? this.title,
        code: code ?? this.code,
        instructor: instructor ?? this.instructor,
        credits: credits ?? this.credits,
        colorHex: colorHex ?? this.colorHex,
        defaultRoom: defaultRoom ?? this.defaultRoom,
        createdAt: createdAt,
      );

  /// Copy with a freshly allocated primary key.
  Course withId(int newId) => Course.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'semesterId': semesterId,
        'title': title,
        'code': code,
        'instructor': instructor,
        'credits': credits,
        'colorHex': colorHex,
        'defaultRoom': defaultRoom,
        'createdAt': createdAt,
      };

  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: j['id'] as int,
        semesterId: j['semesterId'] as int,
        title: j['title'] as String,
        code: j['code'] as String? ?? '',
        instructor: j['instructor'] as String? ?? '',
        credits: j['credits'] as int? ?? 3,
        colorHex: j['colorHex'] as String? ?? '#2563EB',
        defaultRoom: j['defaultRoom'] as String?,
        createdAt: j['createdAt'] as int? ?? 0,
      );
}

/// Weekly recurring class meeting. [dayOfWeek]: 1 = Saturday ... 7 = Friday.
class TimetableSession {
  const TimetableSession({
    required this.id,
    required this.courseId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.classroom,
    this.repeatWeekly = true,
    this.topic,
  });

  final int id;
  final int courseId;
  final int dayOfWeek;
  final String startTime; // "08:00"
  final String endTime; // "10:00"
  final String classroom;
  final bool repeatWeekly;
  final String? topic; // "مبحث" shown on the dashboard card

  int get startMinutes => parseHm(startTime);
  int get endMinutes => parseHm(endTime);

  TimetableSession copyWith({
    int? dayOfWeek,
    String? startTime,
    String? endTime,
    String? classroom,
    bool? repeatWeekly,
    String? topic,
  }) =>
      TimetableSession(
        id: id,
        courseId: courseId,
        dayOfWeek: dayOfWeek ?? this.dayOfWeek,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        classroom: classroom ?? this.classroom,
        repeatWeekly: repeatWeekly ?? this.repeatWeekly,
        topic: topic ?? this.topic,
      );

  /// Copy with a freshly allocated primary key.
  TimetableSession withId(int newId) =>
      TimetableSession.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'dayOfWeek': dayOfWeek,
        'startTime': startTime,
        'endTime': endTime,
        'classroom': classroom,
        'repeatWeekly': repeatWeekly,
        'topic': topic,
      };

  factory TimetableSession.fromJson(Map<String, dynamic> j) => TimetableSession(
        id: j['id'] as int,
        courseId: j['courseId'] as int,
        dayOfWeek: j['dayOfWeek'] as int,
        startTime: j['startTime'] as String,
        endTime: j['endTime'] as String,
        classroom: j['classroom'] as String? ?? '',
        repeatWeekly: j['repeatWeekly'] as bool? ?? true,
        topic: j['topic'] as String?,
      );
}

/// "08:00" -> minutes since midnight.
int parseHm(String hm) {
  final parts = hm.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

/// minutes since midnight -> "08:00".
String formatHm(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}
