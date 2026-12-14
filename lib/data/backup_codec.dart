import 'dart:convert';

import 'app_data.dart';
import 'models/academic.dart';
import 'models/exam_event.dart';
import 'models/settings.dart';
import 'models/work.dart';

/// Converts [AppData] <-> the nested JSON format documented in
/// DATABASE_SCHEMA.md section 3 (semesters -> courses -> sessions /
/// assignments -> checklist ...). The same format is used for the on-device
/// storage and for the "Export JSON" backup, so a backup can always be
/// restored.
class BackupCodec {
  static const appName = 'CampusLife';
  static const version = '1.0.0';

  static Map<String, dynamic> encode(AppData d, {DateTime? now}) {
    List<Map<String, dynamic>> assignmentsOf(int courseId) => d.assignments
        .where((a) => a.courseId == courseId)
        .map((a) => {
              ...a.toJson(),
              'checklist': d.checklistOf(a.id).map((c) => c.toJson()).toList(),
              'extensions':
                  d.extensionsOf(a.id).map((e) => e.toJson()).toList(),
            })
        .toList();

    List<Map<String, dynamic>> projectsOf(int courseId) => d.projects
        .where((p) => p.courseId == courseId)
        .map((p) => {
              ...p.toJson(),
              'phases': d
                  .phasesOf(p.id)
                  .map((ph) => {
                        ...ph.toJson(),
                        'tasks':
                            d.tasksOf(ph.id).map((t) => t.toJson()).toList(),
                      })
                  .toList(),
            })
        .toList();

    final settings = d.settings.toJson()
      ..remove('pinHash')
      ..['pinEnabled'] = false
      ..['biometricEnabled'] = false;

    return {
      'app': appName,
      'version': version,
      'exportedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'profile': d.profile.toJson(),
      'settings': settings,
      'semesters': d.semesters
          .map((s) => {
                ...s.toJson(),
                'courses': d
                    .coursesOfSemester(s.id)
                    .map((c) => {
                          ...c.toJson(),
                          'sessions': d.sessions
                              .where((x) => x.courseId == c.id)
                              .map((x) => x.toJson())
                              .toList(),
                          'assignments': assignmentsOf(c.id),
                          'projects': projectsOf(c.id),
                          'exams': d.exams
                              .where((x) => x.courseId == c.id)
                              .map((x) => x.toJson())
                              .toList(),
                        })
                    .toList(),
              })
          .toList(),
      'events': d.events.map((e) => e.toJson()).toList(),
      'activity': d.activity.map((a) => a.toJson()).toList(),
    };
  }

  static String encodeString(AppData d, {DateTime? now}) =>
      const JsonEncoder.withIndent('  ').convert(encode(d, now: now));

  /// Parses a backup. Throws [FormatException] when the file is not a valid
  /// CampusLife backup. Missing ids are generated so hand written files (like
  /// the example in the schema document) can be imported too.
  static AppData decode(String source, {AppSettings? keepSettings}) {
    final Object? root;
    try {
      root = jsonDecode(source);
    } on FormatException {
      throw const FormatException('not-json');
    }
    if (root is! Map<String, dynamic> || root['app'] != appName) {
      throw const FormatException('not-campuslife');
    }
    try {
      return _decodeMap(root, keepSettings);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('invalid-structure');
    }
  }

  static AppData _decodeMap(Map<String, dynamic> root, AppSettings? keep) {
    var counter = 1;
    int maxSeen = 0;

    int idOf(Map<String, dynamic> m) {
      final v = m['id'];
      if (v is int) {
        if (v > maxSeen) maxSeen = v;
        return v;
      }
      return -1; // assigned later
    }

    // First pass: find the highest existing id so generated ids never clash.
    void scan(Object? node) {
      if (node is Map) {
        final id = node['id'];
        if (id is int && id > maxSeen) maxSeen = id;
        node.values.forEach(scan);
      } else if (node is List) {
        node.forEach(scan);
      }
    }

    scan(root);
    counter = maxSeen + 1;
    int fresh() => counter++;

    Map<String, dynamic> norm(Object? raw,
        {Map<String, dynamic> extra = const {}}) {
      final m = Map<String, dynamic>.from(raw as Map);
      if (idOf(m) == -1) m['id'] = fresh();
      m.addAll(extra);
      return m;
    }

    List<Map<String, dynamic>> list(Object? v) => (v as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    final semesters = <Semester>[];
    final courses = <Course>[];
    final sessions = <TimetableSession>[];
    final assignments = <Assignment>[];
    final checklist = <ChecklistItem>[];
    final extensions = <DeadlineExtension>[];
    final projects = <Project>[];
    final phases = <ProjectPhase>[];
    final tasks = <ProjectTask>[];
    final exams = <Exam>[];

    for (final rawSem in list(root['semesters'])) {
      final sm = norm(rawSem);
      semesters.add(Semester.fromJson(sm));
      for (final rawCourse in list(sm['courses'])) {
        final cm = norm(rawCourse, extra: {'semesterId': sm['id']});
        courses.add(Course.fromJson(cm));
        for (final r in list(cm['sessions'])) {
          sessions.add(TimetableSession.fromJson(
              norm(r, extra: {'courseId': cm['id']})));
        }
        for (final r in list(cm['assignments'])) {
          final am = norm(r, extra: {'courseId': cm['id']});
          assignments.add(Assignment.fromJson(am));
          var order = 0;
          for (final c in list(am['checklist'])) {
            checklist.add(ChecklistItem.fromJson(norm(c, extra: {
              'assignmentId': am['id'],
              'sortOrder': c['sortOrder'] ?? order,
            })));
            order++;
          }
          for (final e in list(am['extensions'])) {
            extensions.add(DeadlineExtension.fromJson(
                norm(e, extra: {'assignmentId': am['id']})));
          }
        }
        for (final r in list(cm['projects'])) {
          final pm = norm(r, extra: {'courseId': cm['id']});
          projects.add(Project.fromJson(pm));
          var n = 1;
          for (final ph in list(pm['phases'])) {
            final phm = norm(ph, extra: {
              'projectId': pm['id'],
              'phaseNumber': ph['phaseNumber'] ?? n,
            });
            phases.add(ProjectPhase.fromJson(phm));
            for (final t in list(phm['tasks'])) {
              tasks.add(
                  ProjectTask.fromJson(norm(t, extra: {'phaseId': phm['id']})));
            }
            n++;
          }
        }
        for (final r in list(cm['exams'])) {
          exams.add(Exam.fromJson(norm(r, extra: {'courseId': cm['id']})));
        }
      }
    }

    final events =
        list(root['events']).map((e) => AppEvent.fromJson(norm(e))).toList();
    final activity = list(root['activity'])
        .map((e) => ActivityLog.fromJson(norm(e)))
        .toList();

    final profile = root['profile'] is Map
        ? UserProfile.fromJson(
            Map<String, dynamic>.from(root['profile'] as Map))
        : const UserProfile();

    // Security related settings (PIN) are never restored from a file; the
    // current device settings are kept when available.
    final settings = keep ??
        (root['settings'] is Map
            ? AppSettings.fromJson(
                Map<String, dynamic>.from(root['settings'] as Map))
            : const AppSettings());

    return AppData(
      semesters: semesters,
      courses: courses,
      sessions: sessions,
      assignments: assignments,
      checklist: checklist,
      extensions: extensions,
      projects: projects,
      phases: phases,
      tasks: tasks,
      exams: exams,
      events: events,
      activity: activity,
      profile: profile,
      settings: settings.copyWith(onboardingDone: true),
      nextId: counter,
    );
  }
}
