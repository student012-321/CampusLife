/// Exams / quizzes and events (tables 2.9 - 2.10 of the schema).
library;

enum ExamType { midterm, finalExam, quiz }

ExamType examTypeFromString(String s) => switch (s) {
      'midterm' => ExamType.midterm,
      'final' => ExamType.finalExam,
      _ => ExamType.quiz,
    };

String examTypeToString(ExamType t) => switch (t) {
      ExamType.midterm => 'midterm',
      ExamType.finalExam => 'final',
      ExamType.quiz => 'quiz',
    };

class Exam {
  const Exam({
    required this.id,
    required this.courseId,
    required this.title,
    required this.examType,
    required this.examDate,
    required this.classroom,
    this.seatNumber,
    this.topics,
    this.notes,
    this.prepPercent = 0,
  });

  final int id;
  final int courseId;
  final String title; // overview: "عنوان" (missing in the schema)
  final ExamType examType;
  final int examDate;
  final String classroom;
  final String? seatNumber;
  final String? topics;
  final String? notes; // overview: "توضیحات" (missing in the schema)
  final int prepPercent; // 0..100

  Exam copyWith({
    String? title,
    ExamType? examType,
    int? examDate,
    String? classroom,
    String? seatNumber,
    String? topics,
    String? notes,
    int? prepPercent,
  }) =>
      Exam(
        id: id,
        courseId: courseId,
        title: title ?? this.title,
        examType: examType ?? this.examType,
        examDate: examDate ?? this.examDate,
        classroom: classroom ?? this.classroom,
        seatNumber: seatNumber ?? this.seatNumber,
        topics: topics ?? this.topics,
        notes: notes ?? this.notes,
        prepPercent: prepPercent ?? this.prepPercent,
      );

  /// Copy with a freshly allocated primary key.
  Exam withId(int newId) => Exam.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'examType': examTypeToString(examType),
        'examDate': examDate,
        'classroom': classroom,
        'seatNumber': seatNumber,
        'topics': topics,
        'notes': notes,
        'prepPercent': prepPercent,
      };

  factory Exam.fromJson(Map<String, dynamic> j) => Exam(
        id: j['id'] as int,
        courseId: j['courseId'] as int,
        title: j['title'] as String? ?? '',
        examType: examTypeFromString(j['examType'] as String? ?? 'quiz'),
        examDate: j['examDate'] as int,
        classroom: j['classroom'] as String? ?? '',
        seatNumber: j['seatNumber'] as String?,
        topics: j['topics'] as String?,
        notes: j['notes'] as String?,
        prepPercent: j['prepPercent'] as int? ?? 0,
      );
}

enum EventCategory {
  academic,
  workshop,
  seminar,
  cultural,
  sports,
  personal,
  other
}

EventCategory eventCategoryFromString(String s) => EventCategory.values
    .firstWhere((c) => c.name == s, orElse: () => EventCategory.other);

class AppEvent {
  const AppEvent({
    required this.id,
    required this.title,
    this.description,
    required this.category,
    required this.eventDate,
    required this.location,
    this.hasReminder = false,
    this.organizer,
  });

  final int id;
  final String title;
  final String? description; // overview 5: events have a description
  final EventCategory category;
  final int eventDate;
  final String location;
  final bool hasReminder;
  final String? organizer;

  AppEvent copyWith({
    String? title,
    String? description,
    EventCategory? category,
    int? eventDate,
    String? location,
    bool? hasReminder,
    String? organizer,
  }) =>
      AppEvent(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        category: category ?? this.category,
        eventDate: eventDate ?? this.eventDate,
        location: location ?? this.location,
        hasReminder: hasReminder ?? this.hasReminder,
        organizer: organizer ?? this.organizer,
      );

  /// Copy with a freshly allocated primary key.
  AppEvent withId(int newId) => AppEvent.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.name,
        'eventDate': eventDate,
        'location': location,
        'hasReminder': hasReminder,
        'organizer': organizer,
      };

  factory AppEvent.fromJson(Map<String, dynamic> j) => AppEvent(
        id: j['id'] as int,
        title: j['title'] as String,
        description: j['description'] as String?,
        category: eventCategoryFromString(j['category'] as String? ?? 'other'),
        eventDate: j['eventDate'] as int,
        location: j['location'] as String? ?? '',
        hasReminder: j['hasReminder'] as bool? ?? false,
        organizer: j['organizer'] as String?,
      );
}
