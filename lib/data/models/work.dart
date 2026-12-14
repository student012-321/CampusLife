/// Assignments, checklist, deadline extensions and multi-phase projects
/// (tables 2.4 - 2.8 of the schema + the extension history table).
library;

class Assignment {
  const Assignment({
    required this.id,
    required this.courseId,
    required this.title,
    this.description,
    required this.originalDeadline,
    this.extendedDeadline,
    this.extensionReason,
    this.isCompleted = false,
    required this.createdAt,
  });

  final int id;
  final int courseId;
  final String title;
  final String? description;
  final int originalDeadline;
  final int? extendedDeadline;
  final String? extensionReason;
  final bool isCompleted;
  final int createdAt;

  /// The deadline that currently counts (extension wins over the original).
  int get effectiveDeadline => extendedDeadline ?? originalDeadline;

  Assignment copyWith({
    String? title,
    String? description,
    int? originalDeadline,
    int? extendedDeadline,
    String? extensionReason,
    bool? isCompleted,
  }) =>
      Assignment(
        id: id,
        courseId: courseId,
        title: title ?? this.title,
        description: description ?? this.description,
        originalDeadline: originalDeadline ?? this.originalDeadline,
        extendedDeadline: extendedDeadline ?? this.extendedDeadline,
        extensionReason: extensionReason ?? this.extensionReason,
        isCompleted: isCompleted ?? this.isCompleted,
        createdAt: createdAt,
      );

  /// Copy with a freshly allocated primary key.
  Assignment withId(int newId) =>
      Assignment.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'description': description,
        'originalDeadline': originalDeadline,
        'extendedDeadline': extendedDeadline,
        'extensionReason': extensionReason,
        'isCompleted': isCompleted,
        'createdAt': createdAt,
      };

  factory Assignment.fromJson(Map<String, dynamic> j) => Assignment(
        id: j['id'] as int,
        courseId: j['courseId'] as int,
        title: j['title'] as String,
        description: j['description'] as String?,
        originalDeadline: j['originalDeadline'] as int,
        extendedDeadline: j['extendedDeadline'] as int?,
        extensionReason: j['extensionReason'] as String?,
        isCompleted: j['isCompleted'] as bool? ?? false,
        createdAt: j['createdAt'] as int? ?? 0,
      );
}

class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.assignmentId,
    required this.title,
    this.isDone = false,
    this.sortOrder = 0,
  });

  final int id;
  final int assignmentId;
  final String title;
  final bool isDone;
  final int sortOrder;

  ChecklistItem copyWith({String? title, bool? isDone}) => ChecklistItem(
        id: id,
        assignmentId: assignmentId,
        title: title ?? this.title,
        isDone: isDone ?? this.isDone,
        sortOrder: sortOrder,
      );

  /// Copy with a freshly allocated primary key.
  ChecklistItem withId(int newId) =>
      ChecklistItem.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'assignmentId': assignmentId,
        'title': title,
        'isDone': isDone,
        'sortOrder': sortOrder,
      };

  factory ChecklistItem.fromJson(Map<String, dynamic> j) => ChecklistItem(
        id: j['id'] as int,
        assignmentId: j['assignmentId'] as int,
        title: j['title'] as String,
        isDone: j['isDone'] as bool? ?? false,
        sortOrder: j['sortOrder'] as int? ?? 0,
      );
}

/// One entry of the extension history. The overview document (9.2) requires
/// that the original deadline and every extension are kept; the base schema
/// only has a single `extended_deadline`, so this table is an addition.
class DeadlineExtension {
  const DeadlineExtension({
    required this.id,
    required this.assignmentId,
    required this.previousDeadline,
    required this.newDeadline,
    this.reason,
    required this.createdAt,
  });

  final int id;
  final int assignmentId;
  final int previousDeadline;
  final int newDeadline;
  final String? reason;
  final int createdAt;

  /// Copy with a freshly allocated primary key.
  DeadlineExtension withId(int newId) =>
      DeadlineExtension.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'assignmentId': assignmentId,
        'previousDeadline': previousDeadline,
        'newDeadline': newDeadline,
        'reason': reason,
        'createdAt': createdAt,
      };

  factory DeadlineExtension.fromJson(Map<String, dynamic> j) =>
      DeadlineExtension(
        id: j['id'] as int,
        assignmentId: j['assignmentId'] as int,
        previousDeadline: j['previousDeadline'] as int,
        newDeadline: j['newDeadline'] as int,
        reason: j['reason'] as String?,
        createdAt: j['createdAt'] as int? ?? 0,
      );
}

class Project {
  const Project({
    required this.id,
    required this.courseId,
    required this.title,
    this.description,
    required this.createdAt,
  });

  final int id;
  final int courseId;
  final String title;
  final String? description;
  final int createdAt;

  Project copyWith({String? title, String? description}) => Project(
        id: id,
        courseId: courseId,
        title: title ?? this.title,
        description: description ?? this.description,
        createdAt: createdAt,
      );

  /// Copy with a freshly allocated primary key.
  Project withId(int newId) => Project.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'description': description,
        'createdAt': createdAt,
      };

  factory Project.fromJson(Map<String, dynamic> j) => Project(
        id: j['id'] as int,
        courseId: j['courseId'] as int,
        title: j['title'] as String,
        description: j['description'] as String?,
        createdAt: j['createdAt'] as int? ?? 0,
      );
}

class ProjectPhase {
  const ProjectPhase({
    required this.id,
    required this.projectId,
    required this.phaseNumber,
    required this.title,
    this.description,
    required this.deadline,
    this.isCompleted = false,
  });

  final int id;
  final int projectId;
  final int phaseNumber;
  final String title;
  final String? description; // overview 3.4.2: each phase has a description
  final int deadline;
  final bool isCompleted;

  ProjectPhase copyWith({
    String? title,
    String? description,
    int? deadline,
    bool? isCompleted,
    int? phaseNumber,
  }) =>
      ProjectPhase(
        id: id,
        projectId: projectId,
        phaseNumber: phaseNumber ?? this.phaseNumber,
        title: title ?? this.title,
        description: description ?? this.description,
        deadline: deadline ?? this.deadline,
        isCompleted: isCompleted ?? this.isCompleted,
      );

  /// Copy with a freshly allocated primary key.
  ProjectPhase withId(int newId) =>
      ProjectPhase.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'phaseNumber': phaseNumber,
        'title': title,
        'description': description,
        'deadline': deadline,
        'isCompleted': isCompleted,
      };

  factory ProjectPhase.fromJson(Map<String, dynamic> j) => ProjectPhase(
        id: j['id'] as int,
        projectId: j['projectId'] as int,
        phaseNumber: j['phaseNumber'] as int? ?? 1,
        title: j['title'] as String,
        description: j['description'] as String?,
        deadline: j['deadline'] as int,
        isCompleted: j['isCompleted'] as bool? ?? false,
      );
}

class ProjectTask {
  const ProjectTask({
    required this.id,
    required this.phaseId,
    required this.title,
    this.isCompleted = false,
  });

  final int id;
  final int phaseId;
  final String title;
  final bool isCompleted;

  ProjectTask copyWith({String? title, bool? isCompleted}) => ProjectTask(
        id: id,
        phaseId: phaseId,
        title: title ?? this.title,
        isCompleted: isCompleted ?? this.isCompleted,
      );

  /// Copy with a freshly allocated primary key.
  ProjectTask withId(int newId) =>
      ProjectTask.fromJson({...toJson(), 'id': newId});

  Map<String, dynamic> toJson() => {
        'id': id,
        'phaseId': phaseId,
        'title': title,
        'isCompleted': isCompleted,
      };

  factory ProjectTask.fromJson(Map<String, dynamic> j) => ProjectTask(
        id: j['id'] as int,
        phaseId: j['phaseId'] as int,
        title: j['title'] as String,
        isCompleted: j['isCompleted'] as bool? ?? false,
      );
}
