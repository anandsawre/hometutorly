import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Session-scoped IDs of approved teachers selected for side-by-side
/// comparison on the Matched Tutors / Tutor Comparison screens (max 3).
///
/// NOTE: The frozen V1.6.3 database schema (30 public tables) does not include
/// a `saved_comparisons` or `saved_tutors` table. Selection state is held in
/// memory for the active session without modifying the database schema.
class CompareTutorIdsNotifier extends StateNotifier<List<String>> {
  /// Creates a [CompareTutorIdsNotifier].
  CompareTutorIdsNotifier([super.initial = const <String>[]]);

  /// Maximum tutors compared side-by-side at once.
  static const int maxSelected = 3;

  /// Toggles [teacherId] in the comparison list. Returns `false` if [maxSelected]
  /// would be exceeded.
  bool toggle(String teacherId) {
    final id = teacherId.trim();
    if (id.isEmpty) return false;
    if (state.contains(id)) {
      state = state.where((item) => item != id).toList(growable: false);
      return true;
    }
    if (state.length >= maxSelected) {
      return false;
    }
    state = <String>[...state, id];
    return true;
  }

  /// Removes [teacherId] from the comparison list.
  void remove(String teacherId) {
    state = state.where((item) => item != teacherId).toList(growable: false);
  }

  /// Clears all selected comparison tutors.
  void clear() {
    state = const <String>[];
  }
}

/// Provider holding up to 3 session-selected tutor IDs for comparison.
final compareTutorIdsProvider =
    StateNotifierProvider<CompareTutorIdsNotifier, List<String>>(
  (ref) => CompareTutorIdsNotifier(),
);

/// Session-scoped shortlisted/saved teacher IDs.
///
/// IMPORTANT: Persistent server-side bookmarking requires a dedicated
/// `saved_tutors` table which is not part of the frozen V1.6.3 schema.
/// This notifier keeps bookmarks in memory for the current session only.
class SavedTutorIdsNotifier extends StateNotifier<Set<String>> {
  /// Creates a [SavedTutorIdsNotifier].
  SavedTutorIdsNotifier([super.initial = const <String>{}]);

  /// Toggles [teacherId] in the session shortlist.
  void toggle(String teacherId) {
    final id = teacherId.trim();
    if (id.isEmpty) return;
    final next = <String>{...state};
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = next;
  }

  /// Removes [teacherId] from the session shortlist.
  void remove(String teacherId) {
    if (!state.contains(teacherId)) return;
    final next = <String>{...state}..remove(teacherId);
    state = next;
  }
}

/// Provider holding session-scoped saved/shortlisted teacher IDs.
final savedTutorIdsProvider =
    StateNotifierProvider<SavedTutorIdsNotifier, Set<String>>(
  (ref) => SavedTutorIdsNotifier(),
);
