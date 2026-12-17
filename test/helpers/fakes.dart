import 'dart:async';

import 'package:id8nx/domain/entities/visit.dart';
import 'package:id8nx/domain/entities/visit_outcome.dart';
import 'package:id8nx/domain/repositories/visit_repository.dart';
import 'package:id8nx/domain/sync/visit_sync_gateway.dart';

/// A clock the tests move by hand.
class TestClock {
  TestClock([DateTime? start]) : now = start ?? DateTime(2026, 12, 17, 10);

  DateTime now;

  DateTime call() => now;

  void advance(Duration by) => now = now.add(by);
}

class InMemoryVisitRepository implements VisitRepository {
  InMemoryVisitRepository(this._clock);

  final TestClock _clock;
  final Map<String, Visit> _visits = {};
  final StreamController<List<Visit>> _changes = StreamController.broadcast();
  var _nextId = 0;

  /// Every status each visit passed through, in order. Used to assert transitions.
  final Map<String, List<String>> history = {};

  @override
  Future<Visit> logVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
    String? photoFileName,
  }) async {
    final visit = Visit(
      id: 'visit-${_nextId++}',
      shopName: shopName,
      outcome: outcome,
      note: note,
      createdAt: _clock.now,
      photoFileName: photoFileName,
    );
    await saveVisit(visit);
    // Logged visits are a few seconds apart, so their order is deterministic.
    _clock.advance(const Duration(seconds: 1));
    return visit;
  }

  @override
  Future<void> saveVisit(Visit visit) async {
    _visits[visit.id] = visit;
    (history[visit.id] ??= []).add(visit.syncStatus.name);
    _changes.add(_visits.values.toList());
  }

  @override
  Future<Visit?> getVisit(String id) async => _visits[id];

  @override
  Future<List<Visit>> getVisits() async => _visits.values.toList();

  @override
  Stream<List<Visit>> watchVisits() => _changes.stream;

  Visit operator [](String id) => _visits[id]!;
}

/// Gateway whose response the test controls on each call.
class ScriptedGateway implements VisitSyncGateway {
  /// Queued behaviors, used in order. When empty, uploads succeed.
  final List<Future<void> Function(Visit)> _script = [];

  /// Ids in upload order, failed attempts included.
  final List<String> attempts = [];

  /// Ids the "server" accepted. A set, because the API is idempotent.
  final Set<String> accepted = {};

  void thenSucceed() => _script.add((_) async {});

  void thenFail([String message = 'Server busy (503)']) => _script.add((_) async => throw SyncException(message));

  void thenOffline() => _script.add((_) async => throw const SyncException.noConnection());

  void thenThrowUnexpected() => _script.add((_) async => throw StateError('boom'));

  /// Holds the next upload until [gate] completes.
  void thenWaitFor(Completer<void> gate) => _script.add((_) => gate.future);

  @override
  Future<void> upload(Visit visit) async {
    attempts.add(visit.id);
    if (_script.isNotEmpty) await _script.removeAt(0)(visit);
    accepted.add(visit.id);
  }
}
