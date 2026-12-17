import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:id8nx/domain/entities/sync_status.dart';
import 'package:id8nx/domain/entities/visit.dart';
import 'package:id8nx/domain/entities/visit_outcome.dart';
import 'package:id8nx/domain/sync/retry_policy.dart';
import 'package:id8nx/domain/sync/visit_sync_engine.dart';

import '../../helpers/fakes.dart';

void main() {
  late TestClock clock;
  late InMemoryVisitRepository repository;
  late ScriptedGateway gateway;
  late VisitSyncEngine engine;

  const policy = RetryPolicy(baseDelay: Duration(seconds: 5), maxDelay: Duration(minutes: 1), jitter: 0);

  setUp(() {
    clock = TestClock();
    repository = InMemoryVisitRepository(clock);
    gateway = ScriptedGateway();
    engine = VisitSyncEngine(repository: repository, gateway: gateway, retryPolicy: policy, clock: clock.call);
  });

  Future<Visit> logVisit([String shop = 'Sharma Store']) =>
      repository.logVisit(shopName: shop, outcome: VisitOutcome.orderPlaced, note: '');

  group('happy path', () {
    test('a new visit is pending, then synced after a run', () async {
      final visit = await logVisit();
      expect(repository[visit.id].syncStatus, SyncStatus.pending);

      final report = await engine.sync();

      expect(report.synced, 1);
      expect(repository[visit.id].syncStatus, SyncStatus.synced);
      expect(repository[visit.id].syncedAt, isNotNull);
      expect(repository.history[visit.id], ['pending', 'syncing', 'synced']);
      expect(gateway.accepted, {visit.id});
    });

    test('uploads oldest first', () async {
      final first = await logVisit('First');
      final second = await logVisit('Second');
      final third = await logVisit('Third');

      await engine.sync();

      expect(gateway.attempts, [first.id, second.id, third.id]);
    });

    test('already-synced visits are not uploaded again', () async {
      await logVisit();
      await engine.sync();
      gateway.attempts.clear();

      final report = await engine.sync();

      expect(gateway.attempts, isEmpty);
      expect(report.synced, 0);
    });
  });

  group('failure and retry', () {
    test('a failed upload is marked failed with the error and a backoff', () async {
      final visit = await logVisit();
      gateway.thenFail('Server busy (503)');

      final report = await engine.sync();
      final stored = repository[visit.id];

      expect(report.failed, 1);
      expect(stored.syncStatus, SyncStatus.failed);
      expect(stored.syncAttempts, 1);
      expect(stored.lastSyncError, 'Server busy (503)');
      expect(stored.nextRetryAt, clock.now.add(const Duration(seconds: 5)));
    });

    test('does not retry before the backoff has passed', () async {
      final visit = await logVisit();
      gateway.thenFail();
      await engine.sync();

      clock.advance(const Duration(seconds: 4));
      final report = await engine.sync();

      expect(report.deferred, 1);
      expect(gateway.attempts, [visit.id]);
      expect(repository[visit.id].syncStatus, SyncStatus.failed);
    });

    test('retries after the backoff and clears the error on success', () async {
      final visit = await logVisit();
      gateway.thenFail();
      await engine.sync();

      clock.advance(const Duration(seconds: 5));
      await engine.sync();
      final stored = repository[visit.id];

      expect(gateway.attempts, [visit.id, visit.id]);
      expect(stored.syncStatus, SyncStatus.synced);
      expect(stored.lastSyncError, isNull);
      expect(stored.nextRetryAt, isNull);
    });

    test('backoff doubles on each consecutive failure', () async {
      final visit = await logVisit();
      final waits = <Duration>[];

      for (var i = 0; i < 4; i++) {
        gateway.thenFail();
        final before = clock.now;
        await engine.sync();
        final retryAt = repository[visit.id].nextRetryAt!;
        waits.add(retryAt.difference(before));
        clock.now = retryAt;
      }

      expect(waits, const [Duration(seconds: 5), Duration(seconds: 10), Duration(seconds: 20), Duration(seconds: 40)]);
      expect(repository[visit.id].syncAttempts, 4);
    });

    test('one failing visit does not block the others', () async {
      final bad = await logVisit('Bad');
      final good = await logVisit('Good');
      gateway
        ..thenFail()
        ..thenSucceed();

      final report = await engine.sync();

      expect(report.synced, 1);
      expect(report.failed, 1);
      expect(repository[bad.id].syncStatus, SyncStatus.failed);
      expect(repository[good.id].syncStatus, SyncStatus.synced);
    });

    test('losing the connection stops the batch and leaves the rest queued', () async {
      final a = await logVisit('A');
      final b = await logVisit('B');
      final c = await logVisit('C');
      gateway.thenOffline();

      final report = await engine.sync();

      expect(report.stoppedOffline, isTrue);
      expect(report.deferred, 2);
      expect(gateway.attempts, [a.id]);
      expect(repository[a.id].syncStatus, SyncStatus.failed);
      expect(repository[b.id].syncStatus, SyncStatus.pending);
      expect(repository[c.id].syncStatus, SyncStatus.pending);
    });

    test('an unexpected error is still a failed attempt, never stuck in syncing', () async {
      final visit = await logVisit();
      gateway.thenThrowUnexpected();

      await engine.sync();

      expect(repository[visit.id].syncStatus, SyncStatus.failed);
      expect(repository[visit.id].nextRetryAt, isNotNull);
    });

    test('retryNow skips the backoff for that visit', () async {
      final visit = await logVisit();
      gateway.thenFail();
      await engine.sync();
      expect(repository[visit.id].nextRetryAt!.isAfter(clock.now), isTrue);

      await engine.retryNow(visit.id);

      expect(gateway.attempts, [visit.id, visit.id]);
      expect(repository[visit.id].syncStatus, SyncStatus.synced);
    });

    test('expediteRetries makes every failed visit due now, keeping its attempt count', () async {
      final a = await logVisit('A');
      final b = await logVisit('B');
      final synced = await logVisit('C');
      gateway
        ..thenFail()
        ..thenFail()
        ..thenSucceed();
      await engine.sync();
      expect((await engine.sync()).synced, 0, reason: 'both are still backing off');

      await engine.expediteRetries();

      expect(repository[a.id].isDueForSync(clock.now), isTrue);
      expect(repository[b.id].isDueForSync(clock.now), isTrue);
      expect(repository[a.id].syncAttempts, 1);
      expect(repository[a.id].syncStatus, SyncStatus.failed);
      expect(repository[synced.id].syncStatus, SyncStatus.synced);

      final report = await engine.sync();
      expect(report.synced, 2);
    });

    test('nextScheduledRetry reports the earliest pending retry', () async {
      await logVisit('A');
      await logVisit('B');
      gateway
        ..thenFail()
        ..thenFail();
      await engine.sync();
      final expected = clock.now.add(const Duration(seconds: 5));

      expect(await engine.nextScheduledRetry(), expected);
    });
  });

  group('concurrency and crash recovery', () {
    test('overlapping sync calls upload each visit exactly once', () async {
      final first = await logVisit('First');
      final gate = Completer<void>();
      gateway.thenWaitFor(gate);

      final run1 = engine.sync();
      final run2 = engine.sync();
      final run3 = engine.sync();
      await pumpEventQueue();

      // A visit logged while the upload is in flight.
      final second = await logVisit('Second');
      gate.complete();
      await Future.wait([run1, run2, run3]);

      expect(gateway.attempts, [first.id, second.id]);
      expect(repository[first.id].syncStatus, SyncStatus.synced);
      expect(repository[second.id].syncStatus, SyncStatus.synced);
      expect(engine.isRunning, isFalse);
    });

    test('uploads cut off by an app kill are resumed on next launch', () async {
      final visit = await logVisit();
      // Simulate the app dying mid-upload: the visit was left in "syncing".
      await repository.saveVisit(repository[visit.id].markSyncing());

      // Not due while it looks in flight.
      await engine.sync();
      expect(gateway.attempts, isEmpty);

      await engine.recoverInterruptedUploads();
      expect(repository[visit.id].syncStatus, SyncStatus.pending);

      await engine.sync();
      expect(repository[visit.id].syncStatus, SyncStatus.synced);
    });

    test('a re-sent upload is not duplicated on the server', () async {
      final visit = await logVisit();
      // The server stored it, but the response was lost on the way back.
      gateway.accepted.add(visit.id);

      await engine.sync();

      expect(gateway.accepted, {visit.id});
    });
  });
}
