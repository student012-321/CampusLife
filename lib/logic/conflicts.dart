import '../data/models/academic.dart';

/// Two weekly sessions overlap when they are on the same day and their time
/// ranges intersect (touching ranges, 10:00-12:00 vs 12:00-14:00, are fine).
bool sessionsOverlap(TimetableSession a, TimetableSession b) =>
    a.dayOfWeek == b.dayOfWeek &&
    a.startMinutes < b.endMinutes &&
    b.startMinutes < a.endMinutes;

/// Sessions of [others] that clash with [candidate] (ignoring itself).
List<TimetableSession> conflictsFor(
  TimetableSession candidate,
  Iterable<TimetableSession> others,
) =>
    others
        .where((o) => o.id != candidate.id && sessionsOverlap(candidate, o))
        .toList();

/// Ids of every session that overlaps with at least one other session.
Set<int> conflictingSessionIds(List<TimetableSession> sessions) {
  final ids = <int>{};
  for (var i = 0; i < sessions.length; i++) {
    for (var j = i + 1; j < sessions.length; j++) {
      if (sessionsOverlap(sessions[i], sessions[j])) {
        ids
          ..add(sessions[i].id)
          ..add(sessions[j].id);
      }
    }
  }
  return ids;
}
