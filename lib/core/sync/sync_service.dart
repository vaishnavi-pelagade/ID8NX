import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../domain/sync/visit_sync_engine.dart';
import '../network/connectivity_service.dart';

/// Decides when the [VisitSyncEngine] runs.
///
/// A sync runs:
/// * at startup, after recovering uploads cut off by a crash or kill
/// * when the phone comes back online, with any backoff cancelled
/// * when the app returns to the foreground
/// * when the next backoff retry falls due (one precise timer, not polling)
/// * when the agent logs a visit, pulls to refresh, or taps retry
class SyncService extends GetxService with WidgetsBindingObserver {
  SyncService({required VisitSyncEngine engine, required ConnectivityService connectivity})
    : _engine = engine,
      _connectivity = connectivity;

  final VisitSyncEngine _engine;
  final ConnectivityService _connectivity;

  final RxBool isSyncing = false.obs;
  final Rxn<DateTime> lastSyncAt = Rxn<DateTime>();
  final Rxn<DateTime> nextRetryAt = Rxn<DateTime>();

  Worker? _onlineWorker;
  Timer? _retryTimer;

  RxBool get isOnline => _connectivity.online;

  Future<SyncService> init() async {
    await _engine.recoverInterruptedUploads();
    WidgetsBinding.instance.addObserver(this);
    _onlineWorker = ever<bool>(_connectivity.online, (online) {
      if (online) unawaited(_onReconnect());
    });
    unawaited(requestSync());
    return this;
  }

  /// Uploads whatever is due. Returns quietly when offline: the visits stay
  /// queued, and coming back online triggers a sync anyway.
  Future<void> requestSync() async {
    if (!_connectivity.isOnline) {
      await _refreshNextRetry();
      return;
    }
    isSyncing.value = true;
    try {
      final report = await _engine.sync();
      if (report.synced > 0) lastSyncAt.value = DateTime.now();
    } finally {
      isSyncing.value = _engine.isRunning;
      await _scheduleNextRetry();
    }
  }

  Future<void> _onReconnect() async {
    await _engine.expediteRetries();
    await requestSync();
  }

  /// Retries one visit now, skipping its backoff (the "Retry" button).
  Future<void> retryVisit(String visitId) async {
    if (!_connectivity.isOnline) return;
    isSyncing.value = true;
    try {
      await _engine.retryNow(visitId);
    } finally {
      isSyncing.value = _engine.isRunning;
      await _scheduleNextRetry();
    }
  }

  Future<void> _scheduleNextRetry() async {
    _retryTimer?.cancel();
    final next = await _refreshNextRetry();
    if (next == null || !_connectivity.isOnline) return;

    final wait = next.difference(DateTime.now());
    _retryTimer = Timer(wait.isNegative ? Duration.zero : wait, requestSync);
  }

  Future<DateTime?> _refreshNextRetry() async {
    final next = await _engine.nextScheduledRetry();
    nextRetryAt.value = next;
    return next;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) requestSync();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _onlineWorker?.dispose();
    _retryTimer?.cancel();
    super.onClose();
  }
}
