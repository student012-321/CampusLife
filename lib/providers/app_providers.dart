import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/fmt.dart';
import '../data/app_data.dart';
import '../data/app_store.dart';
import '../data/models/academic.dart';
import '../data/models/exam_event.dart';
import '../data/models/settings.dart';
import '../data/models/work.dart';
import '../data/seed_data.dart';
import '../data/semester_title.dart';

/// Overridden in main() once SharedPreferences is ready.
final storeProvider = Provider<AppStore>((ref) {
  throw UnimplementedError('storeProvider must be overridden');
});

/// Current time, refreshed every 30 seconds (drives the "now" line of the
/// timetable, countdowns and overdue detection).
class ClockNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final timer = Timer.periodic(const Duration(seconds: 30), (_) {
      state = DateTime.now();
    });
    ref.onDispose(timer.cancel);
    return DateTime.now();
  }
}

final clockProvider =
    NotifierProvider<ClockNotifier, DateTime>(ClockNotifier.new);

/// Single source of truth for all user data. Every mutation goes through this
/// notifier, which persists the result immediately.
class AppDataNotifier extends Notifier<AppData> {
  late final AppStore _store = ref.read(storeProvider);

  @override
  AppData build() {
    final stored = _store.load();
    if (stored != null) return stored;
    // First launch: start with sample data (onboarding is still shown).
    final seed = buildSeedData(DateTime.now());
    final first =
        seed.copyWith(settings: seed.settings.copyWith(onboardingDone: false));
    unawaited(_store.save(first));
    return first;
  }

  void _commit(AppData next) {
    state = next;
    unawaited(_store.save(next));
  }

  int _newId(List<int> out) {
    final id = state.nextId + out.length;
    out.add(id);
    return id;
  }

  // ----------------------------------------------------------------- settings
  void updateSettings(AppSettings Function(AppSettings s) change) =>
      _commit(state.copyWith(settings: change(state.settings)));

  void updateProfile(UserProfile profile) =>
      _commit(state.copyWith(profile: profile));

  void completeOnboarding({required String language, required String theme}) {
    _commit(state.copyWith(
      settings: state.settings.copyWith(
        languageCode: language,
        themeMode: theme,
        onboardingDone: true,
      ),
    ));
  }

  // ---------------------------------------------------------------- semesters
  void renameSemester(int id, String title) =>
      _commit(state.copyWith(semesters: [
        for (final s in state.semesters)
          s.id == id ? s.copyWith(title: title) : s
      ]));

  void updateSemesterDates(int id, DateTime start, DateTime end) =>
      _commit(state.copyWith(semesters: [
        for (final s in state.semesters)
          s.id == id
              ? s.copyWith(
                  startDate: start.millisecondsSinceEpoch,
                  endDate: end.millisecondsSinceEpoch)
              : s
      ]));

  /// Archives the active semester (keeping its data) and opens a new empty one.
  void endSemester({double? gpa, required String newTitle}) {
    final active = state.activeSemester;
    final now = DateTime.now();
    final credits = state.activeCredits;
    final range = defaultSemesterRange(now);
    final ids = <int>[];
    final fresh = Semester(
      id: _newId(ids),
      title: newTitle,
      startDate: range.$1.millisecondsSinceEpoch,
      endDate: range.$2.millisecondsSinceEpoch,
      createdAt: now.millisecondsSinceEpoch,
    );
    _commit(state.copyWith(
      semesters: [
        for (final s in state.semesters)
          if (active != null && s.id == active.id)
            s.copyWith(isArchived: true, gpa: gpa, totalCredits: credits)
          else
            s,
        fresh,
      ],
      nextId: state.nextId + ids.length,
    ));
  }

  void deleteSemester(int id) {
    final courseIds = state.coursesOfSemester(id).map((c) => c.id).toList();
    var next = _withoutCourses(state, courseIds);
    next = next.copyWith(
        semesters: next.semesters.where((s) => s.id != id).toList());
    _commit(next);
  }

  /// Makes sure a semester exists (after the last one was deleted/cleared).
  void ensureActiveSemester(String lang) {
    if (state.activeSemester != null) return;
    final now = DateTime.now();
    final range = defaultSemesterRange(now);
    final ids = <int>[];
    _commit(state.copyWith(
      semesters: [
        ...state.semesters,
        Semester(
          id: _newId(ids),
          title: defaultSemesterTitle(now, lang),
          startDate: range.$1.millisecondsSinceEpoch,
          endDate: range.$2.millisecondsSinceEpoch,
          createdAt: now.millisecondsSinceEpoch,
        ),
      ],
      nextId: state.nextId + ids.length,
    ));
  }

  // ------------------------------------------------------------------ courses
  int addCourse(Course draft) {
    final semester = state.activeSemester;
    if (semester == null) return -1;
    final c = Course.fromJson(
        {...draft.toJson(), 'id': state.nextId, 'semesterId': semester.id});
    _commit(state
        .copyWith(courses: [...state.courses, c], nextId: state.nextId + 1));
    return c.id;
  }

  void updateCourse(Course c) => _commit(state.copyWith(
      courses: [for (final x in state.courses) x.id == c.id ? c : x]));

  void deleteCourse(int id) => _commit(_withoutCourses(state, [id]));

  AppData _withoutCourses(AppData d, List<int> courseIds) {
    final cs = courseIds.toSet();
    final assignmentIds = d.assignments
        .where((a) => cs.contains(a.courseId))
        .map((a) => a.id)
        .toSet();
    final projectIds = d.projects
        .where((p) => cs.contains(p.courseId))
        .map((p) => p.id)
        .toSet();
    final phaseIds = d.phases
        .where((p) => projectIds.contains(p.projectId))
        .map((p) => p.id)
        .toSet();
    return d.copyWith(
      courses: d.courses.where((c) => !cs.contains(c.id)).toList(),
      sessions: d.sessions.where((s) => !cs.contains(s.courseId)).toList(),
      assignments:
          d.assignments.where((a) => !cs.contains(a.courseId)).toList(),
      checklist: d.checklist
          .where((c) => !assignmentIds.contains(c.assignmentId))
          .toList(),
      extensions: d.extensions
          .where((e) => !assignmentIds.contains(e.assignmentId))
          .toList(),
      projects: d.projects.where((p) => !cs.contains(p.courseId)).toList(),
      phases: d.phases.where((p) => !projectIds.contains(p.projectId)).toList(),
      tasks: d.tasks.where((t) => !phaseIds.contains(t.phaseId)).toList(),
      exams: d.exams.where((e) => !cs.contains(e.courseId)).toList(),
    );
  }

  // ----------------------------------------------------------------- sessions
  void addSession(TimetableSession draft) => _commit(state.copyWith(
      sessions: [...state.sessions, draft.withId(state.nextId)],
      nextId: state.nextId + 1));

  void updateSession(TimetableSession s) => _commit(state.copyWith(
      sessions: [for (final x in state.sessions) x.id == s.id ? s : x]));

  void deleteSession(int id) => _commit(state.copyWith(
      sessions: state.sessions.where((s) => s.id != id).toList()));

  // -------------------------------------------------------------- assignments
  int addAssignment(Assignment draft, List<String> checklistTitles) {
    final ids = <int>[];
    final a = draft.withId(_newId(ids));
    final items = [
      for (var i = 0; i < checklistTitles.length; i++)
        ChecklistItem(
          id: _newId(ids),
          assignmentId: a.id,
          title: checklistTitles[i],
          sortOrder: i,
        ),
    ];
    _commit(state.copyWith(
      assignments: [...state.assignments, a],
      checklist: [...state.checklist, ...items],
      nextId: state.nextId + ids.length,
    ));
    return a.id;
  }

  void updateAssignment(Assignment a) => _commit(state.copyWith(
      assignments: [for (final x in state.assignments) x.id == a.id ? a : x]));

  void toggleAssignmentCompleted(int id) =>
      _commit(state.copyWith(assignments: [
        for (final a in state.assignments)
          a.id == id ? a.copyWith(isCompleted: !a.isCompleted) : a
      ]));

  void deleteAssignment(int id) => _commit(state.copyWith(
        assignments: state.assignments.where((a) => a.id != id).toList(),
        checklist: state.checklist.where((c) => c.assignmentId != id).toList(),
        extensions:
            state.extensions.where((e) => e.assignmentId != id).toList(),
      ));

  /// Extends a deadline and records it in the history.
  void extendDeadline(int assignmentId, DateTime newDeadline, String? reason) {
    final a = state.assignmentById(assignmentId);
    if (a == null) return;
    final ext = DeadlineExtension(
      id: state.nextId,
      assignmentId: assignmentId,
      previousDeadline: a.effectiveDeadline,
      newDeadline: newDeadline.millisecondsSinceEpoch,
      reason: (reason == null || reason.trim().isEmpty) ? null : reason.trim(),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _commit(state.copyWith(
      assignments: [
        for (final x in state.assignments)
          x.id == assignmentId
              ? Assignment.fromJson({
                  ...x.toJson(),
                  'extendedDeadline': ext.newDeadline,
                  'extensionReason': ext.reason,
                })
              : x
      ],
      extensions: [...state.extensions, ext],
      nextId: state.nextId + 1,
    ));
  }

  void addChecklistItem(int assignmentId, String title) {
    final order = state.checklistOf(assignmentId).length;
    _commit(state.copyWith(
      checklist: [
        ...state.checklist,
        ChecklistItem(
            id: state.nextId,
            assignmentId: assignmentId,
            title: title,
            sortOrder: order),
      ],
      nextId: state.nextId + 1,
    ));
  }

  void toggleChecklistItem(int id) => _commit(state.copyWith(checklist: [
        for (final c in state.checklist)
          c.id == id ? c.copyWith(isDone: !c.isDone) : c
      ]));

  void deleteChecklistItem(int id) => _commit(state.copyWith(
      checklist: state.checklist.where((c) => c.id != id).toList()));

  // ----------------------------------------------------------------- projects
  int addProject(Project draft) {
    final p = draft.withId(state.nextId);
    _commit(state
        .copyWith(projects: [...state.projects, p], nextId: state.nextId + 1));
    return p.id;
  }

  void updateProject(Project p) => _commit(state.copyWith(
      projects: [for (final x in state.projects) x.id == p.id ? p : x]));

  void deleteProject(int id) {
    final phaseIds =
        state.phases.where((p) => p.projectId == id).map((p) => p.id).toSet();
    _commit(state.copyWith(
      projects: state.projects.where((p) => p.id != id).toList(),
      phases: state.phases.where((p) => p.projectId != id).toList(),
      tasks: state.tasks.where((t) => !phaseIds.contains(t.phaseId)).toList(),
    ));
  }

  void addPhase(ProjectPhase draft, List<String> taskTitles) {
    final ids = <int>[];
    final number = state.phasesOf(draft.projectId).length + 1;
    final phase = ProjectPhase.fromJson(
        {...draft.toJson(), 'id': _newId(ids), 'phaseNumber': number});
    final newTasks = [
      for (final t in taskTitles)
        ProjectTask(id: _newId(ids), phaseId: phase.id, title: t),
    ];
    _commit(state.copyWith(
      phases: [...state.phases, phase],
      tasks: [...state.tasks, ...newTasks],
      nextId: state.nextId + ids.length,
    ));
  }

  void updatePhase(ProjectPhase p) => _commit(state
      .copyWith(phases: [for (final x in state.phases) x.id == p.id ? p : x]));

  void togglePhaseCompleted(int id) => _commit(state.copyWith(phases: [
        for (final p in state.phases)
          p.id == id ? p.copyWith(isCompleted: !p.isCompleted) : p
      ]));

  void deletePhase(int id) => _commit(state.copyWith(
        phases: state.phases.where((p) => p.id != id).toList(),
        tasks: state.tasks.where((t) => t.phaseId != id).toList(),
      ));

  void addTask(int phaseId, String title) => _commit(state.copyWith(tasks: [
        ...state.tasks,
        ProjectTask(id: state.nextId, phaseId: phaseId, title: title)
      ], nextId: state.nextId + 1));

  void toggleTask(int id) => _commit(state.copyWith(tasks: [
        for (final t in state.tasks)
          t.id == id ? t.copyWith(isCompleted: !t.isCompleted) : t
      ]));

  void deleteTask(int id) => _commit(
      state.copyWith(tasks: state.tasks.where((t) => t.id != id).toList()));

  // -------------------------------------------------------------------- exams
  void addExam(Exam draft) => _commit(state.copyWith(
      exams: [...state.exams, draft.withId(state.nextId)],
      nextId: state.nextId + 1));

  void updateExam(Exam e) => _commit(state
      .copyWith(exams: [for (final x in state.exams) x.id == e.id ? e : x]));

  void deleteExam(int id) => _commit(
      state.copyWith(exams: state.exams.where((e) => e.id != id).toList()));

  // ------------------------------------------------------------------- events
  void addEvent(AppEvent draft) => _commit(state.copyWith(
      events: [...state.events, draft.withId(state.nextId)],
      nextId: state.nextId + 1));

  void updateEvent(AppEvent e) => _commit(state
      .copyWith(events: [for (final x in state.events) x.id == e.id ? e : x]));

  void deleteEvent(int id) => _commit(
      state.copyWith(events: state.events.where((e) => e.id != id).toList()));

  // ------------------------------------------------------- backup / data mgmt
  void logActivity(String kind, String title, {String? body}) {
    _commit(state.copyWith(
      activity: [
        ...state.activity,
        ActivityLog(
          id: state.nextId,
          kind: kind,
          title: title,
          body: body,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      ],
      nextId: state.nextId + 1,
    ));
  }

  /// Replaces all data with an imported backup (settings stay as they are).
  void replaceAll(AppData imported) =>
      _commit(imported.copyWith(settings: state.settings));

  void loadSampleData() {
    final seed = buildSeedData(DateTime.now(), settings: state.settings);
    _commit(seed.copyWith(
        profile: state.profile.name.isEmpty ? seed.profile : state.profile));
  }

  void clearAll() =>
      _commit(buildEmptyData(DateTime.now(), state.settings.languageCode,
          settings: state.settings));
}

final appDataProvider =
    NotifierProvider<AppDataNotifier, AppData>(AppDataNotifier.new);

// ---------------------------------------------------------------- derived ---

final settingsProvider = Provider<AppSettings>(
    (ref) => ref.watch(appDataProvider.select((d) => d.settings)));

final languageProvider = Provider<String>(
    (ref) => ref.watch(settingsProvider.select((s) => s.languageCode)));

final fmtProvider = Provider<Fmt>((ref) => Fmt(ref.watch(languageProvider)));

final localeProvider =
    Provider<Locale>((ref) => Locale(ref.watch(languageProvider)));

final themeModeProvider = Provider<ThemeMode>((ref) {
  switch (ref.watch(settingsProvider.select((s) => s.themeMode))) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
});

final activeSemesterProvider = Provider<Semester?>(
    (ref) => ref.watch(appDataProvider.select((d) => d.activeSemester)));
