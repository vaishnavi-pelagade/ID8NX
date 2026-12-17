import 'dart:math';

import '../../../core/network/network_simulator.dart';
import '../../../core/network/network_status.dart';
import '../../../domain/entities/visit.dart';
import '../../../domain/sync/visit_sync_gateway.dart';
import '../../models/visit_model.dart';

/// A local stand-in for the visits API.
///
/// Acts like a real field backend: it has latency, it sometimes returns
/// server errors, and it is unreachable whenever [NetworkStatus] says the
/// phone is offline (real airplane mode, or the in-app simulator). It is
/// idempotent on visit id, as a real endpoint should be.
///
/// Replacing it with a real HTTP client means implementing
/// [VisitSyncGateway]. Nothing else in the app changes.
class FakeVisitApi implements VisitSyncGateway {
  FakeVisitApi({
    required NetworkStatus network,
    required NetworkSimulator simulator,
    Random? random,
    this.baseLatency = const Duration(milliseconds: 700),
  }) : _network = network,
       _simulator = simulator,
       _random = random ?? Random();

  final NetworkStatus _network;
  final NetworkSimulator _simulator;
  final Random _random;
  final Duration baseLatency;

  /// What the "server" has received, keyed by visit id.
  final Map<String, Map<String, Object?>> _received = {};

  int get receivedCount => _received.length;

  @override
  Future<void> upload(Visit visit) async {
    if (!_network.isOnline) throw const SyncException.noConnection();

    // Photos take longer to upload.
    final extra = visit.hasPhoto ? 900 : 0;
    await Future<void>.delayed(baseLatency + Duration(milliseconds: _random.nextInt(500) + extra));

    // The connection can drop while the request is in flight.
    if (!_network.isOnline) throw const SyncException.noConnection('Connection lost');

    if (_simulator.mode == NetworkMode.flaky && _random.nextDouble() < NetworkSimulator.flakyFailureRate) {
      throw SyncException(_random.nextBool() ? 'Server busy (503)' : 'Request timed out');
    }

    // putIfAbsent makes a repeated upload a no-op.
    _received.putIfAbsent(visit.id, () => VisitModel.toPayload(visit));
  }
}
