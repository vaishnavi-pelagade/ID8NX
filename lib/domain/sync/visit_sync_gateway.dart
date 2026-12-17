import '../entities/visit.dart';

/// The server side of sync, as the domain sees it.
///
/// Implementations must treat [Visit.id] as an idempotency key: uploading the
/// same visit twice has the same effect as uploading it once.
abstract interface class VisitSyncGateway {
  /// Uploads [visit]. Completes when the server has acknowledged it.
  ///
  /// Throws a [SyncException] when the upload fails.
  Future<void> upload(Visit visit);
}

/// A failed upload attempt.
class SyncException implements Exception {
  const SyncException(this.message, {this.isConnectivityIssue = false});

  /// No connection at all, so the server was never reached.
  ///
  /// The engine stops the current batch on these, because the other visits
  /// would fail the same way. Server errors only fail the visit at hand.
  const SyncException.noConnection([this.message = 'No connection']) : isConnectivityIssue = true;

  final String message;
  final bool isConnectivityIssue;

  @override
  String toString() => 'SyncException: $message';
}
