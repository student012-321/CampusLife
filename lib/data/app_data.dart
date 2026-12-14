import 'models/academic.dart';
import 'models/exam_event.dart';
import 'models/settings.dart';
import 'models/work.dart';

/// Immutable snapshot of everything the app stores locally.
///
/// The structure mirrors DATABASE_SCHEMA.md; each list is one "table".
class AppData {
  const AppData({
    this.semesters = const [],
    this.courses = const [],
    this.sessions = const [],
    this.assignments = const [],
    this.checklist = const [],
    this.extensions = const [],
    this.projects = const [],
    this.phases = const [],
    this.tasks = const [],
    this.exams = const [],
    this.events = const [],
    this.activity = const [],
    this.profile = const UserProfile(),
    this.settings = const AppSettings(),
    this.nextId = 1,
  });

  final List<Semester> semesters;
  final List<Course> courses;
  final List<TimetableSession> sessions;
  final List<Assignment> assignments;
  final List<ChecklistItem> checklist;
  final List<DeadlineExtension> extensions;
  final List<Project> projects;
  final List<ProjectPhase> phases;
  final List<ProjectTask> tasks;
  final List<Exam> exams;
  final List<AppEvent> events;
  final List<ActivityLog> activity;
  final UserProfile profile;
  final AppSettings settings;
  final int nextId;

  AppData copyWith({
    List<Semester>? semesters,
    List<Course>? courses,
    List<TimetableSession>? sessions,
    List<Assignment>? assignments,
    List<ChecklistItem>? checklist,
    List<DeadlineExtension>? extensions,
    List<Project>? projects,
    List<ProjectPhase>? phases,
    List<ProjectTask>? tasks,
    List<Exam>? exams,
    List<AppEvent>? events,
    List<ActivityLog>? activity,
    UserProfile? profile,
    AppSettings? settings,
    int? nextId,
  }) =>
      AppData(
        semesters: semesters ?? this.semesters,
        courses: courses ?? this.courses,
        sessions: sessions ?? this.sessions,
        assignments: assignments ?? this.assignments,
        checklist: checklist ?? this.checklist,
        extensions: extensions ?? this.extensions,
        projects: projects ?? this.projects,
        phases: phases ?? this.phases,
        tasks: tasks ?? this.tasks,
        exams: exams ?? this.exams,
        events: events ?? this.events,
        activity: activity ?? this.activity,
        profile: profile ?? this.profile,
        settings: settings ?? this.settings,
        nextId: nextId ?? this.nextId,
      );

  // ---------------------------------------------------------------------
  // Active semester scoped views. Archived semesters keep their rows but
  // they are hidden from every screen except the semester archive.
  // ---------------------------------------------------------------------

  Semester? get activeSemester {
    for (final s in semesters.reversed) {
      if (!s.isArchived) return s;
    }
    return null;
  }

  List<Course> coursesOfSemester(int semesterId) =>
      courses.where((c) => c.semesterId == semesterId).toList();

  List<Course> get activeCourses {
    final s = activeSemester;
    if (s == null) return const [];
    return coursesOfSemester(s.id);
  }

  Set<int> get activeCourseIds => activeCourses.map((c) => c.id).toSet();

  List<TimetableSession> get activeSessions {
    final ids = activeCourseIds;
    return sessions.where((s) => ids.contains(s.courseId)).toList();
  }

  List<Assignment> get activeAssignments {
    final ids = activeCourseIds;
    return assignments.where((a) => ids.contains(a.courseId)).toList();
  }

  List<Project> get activeProjects {
    final ids = activeCourseIds;
    return projects.where((p) => ids.contains(p.courseId)).toList();
  }

  List<ProjectPhase> get activePhases {
    final ids = activeProjects.map((p) => p.id).toSet();
    return phases.where((p) => ids.contains(p.projectId)).toList();
  }

  List<Exam> get activeExams {
    final ids = activeCourseIds;
    return exams.where((e) => ids.contains(e.courseId)).toList();
  }

  int get activeCredits => activeCourses.fold(0, (sum, c) => sum + c.credits);

  Course? courseById(int id) {
    for (final c in courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  Assignment? assignmentById(int id) {
    for (final a in assignments) {
      if (a.id == id) return a;
    }
    return null;
  }

  List<ChecklistItem> checklistOf(int assignmentId) =>
      checklist.where((c) => c.assignmentId == assignmentId).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  List<DeadlineExtension> extensionsOf(int assignmentId) =>
      extensions.where((e) => e.assignmentId == assignmentId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  List<ProjectPhase> phasesOf(int projectId) =>
      phases.where((p) => p.projectId == projectId).toList()
        ..sort((a, b) => a.phaseNumber.compareTo(b.phaseNumber));

  List<ProjectTask> tasksOf(int phaseId) =>
      tasks.where((t) => t.phaseId == phaseId).toList();

  /// Total number of stored rows (shown in the data management screen).
  int get recordCount =>
      semesters.length +
      courses.length +
      sessions.length +
      assignments.length +
      checklist.length +
      extensions.length +
      projects.length +
      phases.length +
      tasks.length +
      exams.length +
      events.length;
}
