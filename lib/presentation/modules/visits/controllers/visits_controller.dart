import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/network/network_simulator.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../data/datasources/local/photo_store.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../../../domain/entities/visit.dart';
import '../../../../domain/entities/visit_outcome.dart';
import '../../../../domain/repositories/visit_repository.dart';
import '../../../shared/widgets/app_snack.dart';

class VisitsController extends GetxController {
  VisitsController({
    required VisitRepository repository,
    required SyncService syncService,
    required NetworkSimulator simulator,
    required PhotoStore photoStore,
  }) : _repository = repository,
       _sync = syncService,
       _simulator = simulator,
       _photoStore = photoStore;

  final VisitRepository _repository;
  final SyncService _sync;
  final NetworkSimulator _simulator;
  final PhotoStore _photoStore;

  /// Today's visits, newest first.
  final RxList<Visit> todayVisits = <Visit>[].obs;

  /// Unsynced visits from earlier days. They are still uploaded in the
  /// background, but they aren't part of today's list.
  final RxInt olderUnsyncedCount = 0.obs;

  /// Ticks every second so retry countdowns stay current.
  final Rx<DateTime> now = DateTime.now().obs;

  final Rx<NetworkMode> networkMode = NetworkMode.online.obs;

  StreamSubscription<List<Visit>>? _visitsSub;
  StreamSubscription<NetworkMode>? _modeSub;
  Timer? _ticker;

  RxBool get isOnline => _sync.isOnline;
  RxBool get isSyncing => _sync.isSyncing;
  Rxn<DateTime> get nextRetryAt => _sync.nextRetryAt;

  int get syncedCount => todayVisits.where((v) => v.syncStatus.isSynced).length;
  int get unsyncedCount => todayVisits.length - syncedCount + olderUnsyncedCount.value;
  int get ordersCount => todayVisits.where((v) => v.outcome == VisitOutcome.orderPlaced).length;

  @override
  void onInit() {
    super.onInit();
    networkMode.value = _simulator.mode;
    _modeSub = _simulator.changes.listen(networkMode.call);
    _visitsSub = _repository.watchVisits().listen(_onVisits);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      // Rebuilding every second is only worth it while something is waiting.
      if (unsyncedCount > 0) now.value = DateTime.now();
    });
  }

  void _onVisits(List<Visit> visits) {
    final today = DateTime.now();
    final todays = <Visit>[];
    var olderUnsynced = 0;
    for (final visit in visits) {
      if (DateFormatter.isSameDay(visit.createdAt, today)) {
        todays.add(visit);
      } else if (!visit.syncStatus.isSynced) {
        olderUnsynced++;
      }
    }
    todays.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    todayVisits.assignAll(todays);
    olderUnsyncedCount.value = olderUnsynced;
    now.value = DateTime.now();
  }

  File? photoFor(Visit visit) => _photoStore.resolve(visit.photoFileName);

  Future<void> openLogVisit() async {
    // Routes are registered untyped, so a typed toNamed<Visit> fails its
    // route cast at runtime. Read the result loosely and check it instead.
    final saved = await Get.toNamed<dynamic>(AppRoutes.logVisit);
    if (saved is! Visit) return;
    _showSnack(
      icon: isOnline.value ? Icons.check_circle_rounded : Icons.save_rounded,
      message: isOnline.value
          ? '${saved.shopName} saved. Syncing now.'
          : '${saved.shopName} saved on this phone. It will sync when you are back online.',
    );
  }

  Future<void> syncNow() async {
    if (!isOnline.value) {
      _showSnack(
        icon: Icons.cloud_off_rounded,
        message: "You're offline. Visits are safe on this phone and will sync automatically.",
      );
      return;
    }
    await _sync.requestSync();
  }

  Future<void> retry(Visit visit) async {
    if (!isOnline.value) {
      _showSnack(icon: Icons.cloud_off_rounded, message: 'Still offline. This visit will retry automatically.');
      return;
    }
    await _sync.retryVisit(visit.id);
  }

  void setNetworkMode(NetworkMode mode) => _simulator.mode = mode;

  /// Footer text for a visit that hasn't synced yet.
  String? retryLabelFor(Visit visit) {
    if (visit.syncStatus != SyncStatus.failed) return null;
    if (!isOnline.value) return 'Will retry when back online';
    final at = visit.nextRetryAt;
    if (at == null) return 'Retrying soon';
    return 'Retrying ${DateFormatter.countdown(at, now.value)}';
  }

  void _showSnack({required IconData icon, required String message}) => AppSnack.show(message, icon: icon);

  @override
  void onClose() {
    _visitsSub?.cancel();
    _modeSub?.cancel();
    _ticker?.cancel();
    super.onClose();
  }
}
