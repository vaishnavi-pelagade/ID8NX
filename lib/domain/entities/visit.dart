import 'sync_status.dart';
import 'visit_outcome.dart';

/// A single shop visit logged by a field agent.
///
/// Immutable. State changes go through the named transitions
/// ([markSyncing], [markSynced], [markFailed], [markPending]), so a visit can
/// only reach a valid sync state.
class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.photoFileName,
    this.syncStatus = SyncStatus.pending,
    this.syncAttempts = 0,
    this.lastSyncError,
    this.nextRetryAt,
    this.syncedAt,
  });

  /// Client-generated UUID. Doubles as the idempotency key on upload, so a
  /// retry after a lost response never creates a duplicate on the server.
  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;

  /// File name only, not a full path. The app's documents directory can move
  /// between installs on iOS, so the path is resolved at runtime.
  final String? photoFileName;

  final SyncStatus syncStatus;
  final int syncAttempts;
  final String? lastSyncError;
  final DateTime? nextRetryAt;
  final DateTime? syncedAt;

  bool get hasPhoto => photoFileName != null;

  /// Whether the sync engine should attempt this visit at [now].
  bool isDueForSync(DateTime now) =>
      !syncStatus.isSynced && syncStatus != SyncStatus.syncing && (nextRetryAt == null || !nextRetryAt!.isAfter(now));

  Visit markSyncing() => _copy(syncStatus: SyncStatus.syncing);

  Visit markSynced(DateTime at) =>
      _copy(syncStatus: SyncStatus.synced, syncedAt: at, lastSyncError: null, nextRetryAt: null);

  Visit markFailed({required String error, required DateTime retryAt}) =>
      _copy(syncStatus: SyncStatus.failed, syncAttempts: syncAttempts + 1, lastSyncError: error, nextRetryAt: retryAt);

  /// Back to the queue, due immediately. Used for a manual retry, and for
  /// recovering uploads cut off when the app was killed.
  Visit markPending() => _copy(syncStatus: SyncStatus.pending, nextRetryAt: null);

  /// Keeps the current status but drops any backoff, so the next sync run
  /// attempts it. The attempt count is kept, so backoff still grows if it
  /// keeps failing.
  Visit dueNow() => _copy(syncStatus: syncStatus, nextRetryAt: null);

  // Nullable fields are always passed explicitly, so `null` here really means
  // "clear it" rather than "keep the old value".
  Visit _copy({
    required SyncStatus syncStatus,
    int? syncAttempts,
    Object? lastSyncError = _keep,
    Object? nextRetryAt = _keep,
    Object? syncedAt = _keep,
  }) {
    return Visit(
      id: id,
      shopName: shopName,
      outcome: outcome,
      note: note,
      createdAt: createdAt,
      photoFileName: photoFileName,
      syncStatus: syncStatus,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      lastSyncError: identical(lastSyncError, _keep) ? this.lastSyncError : lastSyncError as String?,
      nextRetryAt: identical(nextRetryAt, _keep) ? this.nextRetryAt : nextRetryAt as DateTime?,
      syncedAt: identical(syncedAt, _keep) ? this.syncedAt : syncedAt as DateTime?,
    );
  }

  static const Object _keep = Object();
}
