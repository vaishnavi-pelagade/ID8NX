import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:id8nx/data/datasources/local/visit_local_data_source.dart';
import 'package:id8nx/data/repositories/visit_repository_impl.dart';
import 'package:id8nx/domain/entities/sync_status.dart';
import 'package:id8nx/domain/entities/visit_outcome.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('id8nx_hive_test');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('visits survive an app restart with every field intact', () async {
    final repository = VisitRepositoryImpl(local: await HiveVisitLocalDataSource.open());
    final logged = await repository.logVisit(
      shopName: '  Patel Kirana ',
      outcome: VisitOutcome.followUp,
      note: 'Owner back on Monday',
      photoFileName: 'abc.jpg',
    );
    final retryAt = DateTime(2026, 12, 17, 11, 30);
    await repository.saveVisit(logged.markSyncing().markFailed(error: 'Timeout', retryAt: retryAt));

    // "Restart": close everything and reopen from disk.
    await Hive.close();
    Hive.init(dir.path);
    final reopened = VisitRepositoryImpl(local: await HiveVisitLocalDataSource.open());

    final visits = await reopened.getVisits();
    expect(visits, hasLength(1));
    final visit = visits.single;
    expect(visit.id, logged.id);
    expect(visit.shopName, 'Patel Kirana');
    expect(visit.outcome, VisitOutcome.followUp);
    expect(visit.note, 'Owner back on Monday');
    expect(visit.photoFileName, 'abc.jpg');
    expect(visit.createdAt, logged.createdAt);
    expect(visit.syncStatus, SyncStatus.failed);
    expect(visit.syncAttempts, 1);
    expect(visit.lastSyncError, 'Timeout');
    expect(visit.nextRetryAt, retryAt);
  });

  test('watchVisits emits the current list, then every change', () async {
    final repository = VisitRepositoryImpl(local: await HiveVisitLocalDataSource.open());
    final emissions = <int>[];
    final sub = repository.watchVisits().listen((visits) => emissions.add(visits.length));
    await pumpEventQueue();

    await repository.logVisit(shopName: 'A', outcome: VisitOutcome.noOrder, note: '');
    await repository.logVisit(shopName: 'B', outcome: VisitOutcome.noOrder, note: '');
    await pumpEventQueue();
    await sub.cancel();

    expect(emissions, [0, 1, 2]);
  });
}
