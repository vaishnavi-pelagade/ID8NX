import '../../domain/entities/sync_status.dart';
import '../../domain/entities/visit.dart';
import '../../domain/entities/visit_outcome.dart';

/// Converts a [Visit] to and from its persisted and wire form.
///
/// Plain maps with primitive values, versioned through [schemaVersion]. That
/// keeps storage free of code generation, and leaves a clear place to migrate
/// old records if the shape ever changes.
abstract final class VisitModel {
  static const int schemaVersion = 1;

  static Map<String, Object?> toMap(Visit visit) => {
    'v': schemaVersion,
    'id': visit.id,
    'shopName': visit.shopName,
    'outcome': visit.outcome.code,
    'note': visit.note,
    'createdAt': visit.createdAt.toUtc().toIso8601String(),
    'photoFileName': visit.photoFileName,
    'syncStatus': visit.syncStatus.name,
    'syncAttempts': visit.syncAttempts,
    'lastSyncError': visit.lastSyncError,
    'nextRetryAt': visit.nextRetryAt?.toUtc().toIso8601String(),
    'syncedAt': visit.syncedAt?.toUtc().toIso8601String(),
  };

  static Visit fromMap(Map<dynamic, dynamic> map) => Visit(
    id: map['id'] as String,
    shopName: map['shopName'] as String,
    outcome: VisitOutcome.fromCode(map['outcome'] as String),
    note: (map['note'] as String?) ?? '',
    createdAt: DateTime.parse(map['createdAt'] as String).toLocal(),
    photoFileName: map['photoFileName'] as String?,
    syncStatus: SyncStatus.fromName(map['syncStatus'] as String),
    syncAttempts: (map['syncAttempts'] as int?) ?? 0,
    lastSyncError: map['lastSyncError'] as String?,
    nextRetryAt: _parseDate(map['nextRetryAt']),
    syncedAt: _parseDate(map['syncedAt']),
  );

  /// Only the fields the server needs. Sync bookkeeping stays on the phone.
  static Map<String, Object?> toPayload(Visit visit) => {
    'id': visit.id,
    'shopName': visit.shopName,
    'outcome': visit.outcome.code,
    'note': visit.note,
    'visitedAt': visit.createdAt.toUtc().toIso8601String(),
    'hasPhoto': visit.hasPhoto,
  };

  static DateTime? _parseDate(Object? value) => value is String ? DateTime.parse(value).toLocal() : null;
}
