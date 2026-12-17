/// Where a visit stands with the server.
///
/// ```
/// pending ──► syncing ──► synced
///    ▲           │
///    │           ▼
///    └─────── failed   (retried automatically with backoff)
/// ```
enum SyncStatus {
  /// Saved on the phone and waiting for its first upload attempt.
  pending,

  /// An upload is in flight right now.
  syncing,

  /// The server has acknowledged the visit. Terminal state.
  synced,

  /// The last attempt failed. Another one is scheduled.
  failed;

  bool get isSynced => this == SyncStatus.synced;

  static SyncStatus fromName(String name) =>
      SyncStatus.values.firstWhere((status) => status.name == name, orElse: () => SyncStatus.pending);
}
