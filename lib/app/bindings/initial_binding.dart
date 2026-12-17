import 'package:get/get.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../../core/network/connectivity_service.dart';
import '../../core/network/network_simulator.dart';
import '../../core/sync/sync_service.dart';
import '../../data/datasources/local/photo_store.dart';
import '../../data/datasources/local/visit_local_data_source.dart';
import '../../data/datasources/remote/fake_visit_api.dart';
import '../../data/repositories/visit_repository_impl.dart';
import '../../domain/repositories/visit_repository.dart';
import '../../domain/sync/visit_sync_engine.dart';
import '../../domain/sync/visit_sync_gateway.dart';

/// Builds the app-wide object graph before the first frame.
///
/// This is the composition root: the only place that knows which concrete
/// class backs each abstraction. To use a real API instead of the stub,
/// change the [VisitSyncGateway] registration below and nothing else.
abstract final class InitialBinding {
  static Future<void> init() async {
    // Storage
    await Hive.initFlutter();
    final local = await HiveVisitLocalDataSource.open();
    Get.put<PhotoStore>(await PhotoStore.open(), permanent: true);
    Get.put<VisitRepository>(VisitRepositoryImpl(local: local), permanent: true);

    // Network
    final simulator = Get.put(NetworkSimulator(), permanent: true);
    final connectivity = await Get.putAsync(() => ConnectivityService(simulator: simulator).init(), permanent: true);

    // Sync
    Get.put<VisitSyncGateway>(FakeVisitApi(network: connectivity, simulator: simulator), permanent: true);
    final engine = Get.put(VisitSyncEngine(repository: Get.find(), gateway: Get.find()), permanent: true);
    await Get.putAsync(() => SyncService(engine: engine, connectivity: connectivity).init(), permanent: true);
  }
}
