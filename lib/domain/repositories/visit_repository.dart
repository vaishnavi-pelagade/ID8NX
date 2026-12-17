import '../entities/visit.dart';
import '../entities/visit_outcome.dart';

/// The phone's own record of visits: the source of truth for the UI.
///
/// Everything is written here first, and the sync engine pushes from here to
/// the server. Nothing the agent logs depends on the network being up.
abstract interface class VisitRepository {
  /// Emits the current visits right away, then again on every change.
  Stream<List<Visit>> watchVisits();

  Future<List<Visit>> getVisits();

  Future<Visit?> getVisit(String id);

  /// Creates a new visit, saved as [SyncStatus.pending].
  Future<Visit> logVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
    String? photoFileName,
  });

  /// Inserts or replaces a visit, matched by id.
  Future<void> saveVisit(Visit visit);
}
