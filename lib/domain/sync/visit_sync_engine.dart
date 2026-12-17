import 'dart:async';

import '../entities/sync_status.dart';
import '../entities/visit.dart';
import '../repositories/visit_repository.dart';
import 'retry_policy.dart';
import 'visit_sync_gateway.dart';

/// Totals from one sync run.
class SyncReport {
  const SyncReport({this.synced = 0, this.failed = 0, this.deferred = 0, this.stoppedOffline = false});

  final int synced;
  final int failed;

  /// Unsynced visits not attempted this run: still backing off, or left
  /// waiting after the connection dropped.
  final int deferred;

  /// The run stopped early because the device lost its connection.
  final bool stoppedOffline;

  @override
  String toString() =>
      'SyncReport(synced: $synced, failed: $failed, deferred: $deferred, stoppedOffline: $stoppedOffline)';
}

/// Pushes unsynced visits from the phone to the server.
///
/// Plain Dart, with no Flutter or GetX dependency, so its behavior is fully
/// covered by unit tests. When to run it (timers, connectivity, app resume)
/// is decided elsewhere, by `SyncService`.
///
/// Guarantees:
/// * **Single flight.** Overlapping calls share one run. A call made during a
///   run schedules exactly one follow-up run, so a visit saved mid-sync is
///   never skipped.
/// * **Oldest first.** Visits upload in the order they were logged.
/// * **Nothing is lost.** Every outcome is written to the repository before
///   the next visit starts, so a crash at any point leaves a state the next
///   run can pick up from.
class VisitSyncEngine {
  VisitSyncEngine({
    required VisitRepository repository,
    required VisitSyncGateway gateway,
    RetryPolicy retryPolicy = const RetryPolicy(),
    DateTime Function()? clock,
  }) : _repository = repository,
       _gateway = gateway,
       _retryPolicy = retryPolicy,
       _clock = clock ?? DateTime.now;

  final VisitRepository _repository;
  final VisitSyncGateway _gateway;
  final RetryPolicy _retryPolicy;
  final DateTime Function() _clock;

  Future<SyncReport>? _inFlight;
  bool _rerunRequested = false;

  bool get isRunning => _inFlight != null;

  /// Uploads every visit that is due. Safe to call as often as you like.
  Future<SyncReport> sync() {
    if (_inFlight != null) {
      _rerunRequested = true;
      return _inFlight!;
    }
    final run = _runUntilSettled();
    _inFlight = run;
    return run.whenComplete(() => _inFlight = null);
  }

  /// Retries one visit right away, skipping its backoff.
  Future<SyncReport> retryNow(String visitId) async {
    final visit = await _repository.getVisit(visitId);
    if (visit != null && !visit.syncStatus.isSynced) {
      await _repository.saveVisit(visit.markPending());
    }
    return sync();
  }

  /// Cancels the backoff on every failed visit so the next run retries them.
  ///
  /// Call this when the network comes back: most failures in the field are
  /// lost signal, so waiting out a backoff of up to several minutes after
  /// the signal has returned only delays the agent's data.
  Future<void> expediteRetries() async {
    final visits = await _repository.getVisits();
    for (final visit in visits) {
      if (visit.syncStatus == SyncStatus.failed && visit.nextRetryAt != null) {
        await _repository.saveVisit(visit.dueNow());
      }
    }
  }

  /// Returns visits stuck in [SyncStatus.syncing] to the queue.
  ///
  /// Call this once at startup. A visit can only still be "syncing" if the
  /// app died mid-upload, and since uploads are idempotent, sending it again
  /// is safe.
  Future<void> recoverInterruptedUploads() async {
    final visits = await _repository.getVisits();
    for (final visit in visits) {
      if (visit.syncStatus == SyncStatus.syncing) {
        await _repository.saveVisit(visit.markPending());
      }
    }
  }

  /// The earliest scheduled retry, or null when nothing is waiting.
  Future<DateTime?> nextScheduledRetry() async {
    final visits = await _repository.getVisits();
    DateTime? earliest;
    for (final visit in visits) {
      final at = visit.nextRetryAt;
      if (visit.syncStatus.isSynced || at == null) continue;
      if (earliest == null || at.isBefore(earliest)) earliest = at;
    }
    return earliest;
  }

  Future<SyncReport> _runUntilSettled() async {
    SyncReport report;
    do {
      _rerunRequested = false;
      report = await _runOnce();
    } while (_rerunRequested && !report.stoppedOffline);
    _rerunRequested = false;
    return report;
  }

  Future<SyncReport> _runOnce() async {
    final now = _clock();
    final unsynced = (await _repository.getVisits()).where((visit) => !visit.syncStatus.isSynced).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final due = unsynced.where((visit) => visit.isDueForSync(now)).toList();
    var deferred = unsynced.length - due.length;
    var synced = 0;
    var failed = 0;

    for (var i = 0; i < due.length; i++) {
      final result = await _attempt(due[i]);
      switch (result) {
        case _AttemptResult.synced:
          synced++;
        case _AttemptResult.failed:
          failed++;
        case _AttemptResult.offline:
          failed++;
          deferred += due.length - i - 1;
          return SyncReport(synced: synced, failed: failed, deferred: deferred, stoppedOffline: true);
      }
    }

    return SyncReport(synced: synced, failed: failed, deferred: deferred);
  }

  Future<_AttemptResult> _attempt(Visit visit) async {
    final syncing = visit.markSyncing();
    await _repository.saveVisit(syncing);

    try {
      await _gateway.upload(syncing);
      await _repository.saveVisit(syncing.markSynced(_clock()));
      return _AttemptResult.synced;
    } on SyncException catch (error) {
      await _recordFailure(syncing, error.message);
      return error.isConnectivityIssue ? _AttemptResult.offline : _AttemptResult.failed;
    } catch (error) {
      // Any unexpected error still counts as a failed attempt. Otherwise the
      // visit would stay stuck in `syncing` and never be retried.
      await _recordFailure(syncing, 'Unexpected error');
      return _AttemptResult.failed;
    }
  }

  Future<void> _recordFailure(Visit visit, String message) {
    final attempt = visit.syncAttempts + 1;
    final retryAt = _clock().add(_retryPolicy.delayFor(attempt));
    return _repository.saveVisit(visit.markFailed(error: message, retryAt: retryAt));
  }
}

enum _AttemptResult { synced, failed, offline }
