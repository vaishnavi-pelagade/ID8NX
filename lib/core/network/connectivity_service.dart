import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

import 'network_simulator.dart';
import 'network_status.dart';

/// Reactive online/offline state for the whole app.
///
/// Online means the device has a network interface and the simulator isn't
/// forcing it offline. A network interface doesn't guarantee the server is
/// reachable, which is why failed uploads are retried with backoff anyway.
class ConnectivityService extends GetxService implements NetworkStatus {
  ConnectivityService({required NetworkSimulator simulator, Connectivity? connectivity})
    : _simulator = simulator,
      _connectivity = connectivity ?? Connectivity();

  final NetworkSimulator _simulator;
  final Connectivity _connectivity;

  final RxBool _online = true.obs;
  bool _deviceConnected = true;

  StreamSubscription<List<ConnectivityResult>>? _deviceSub;
  StreamSubscription<NetworkMode>? _simulatorSub;

  RxBool get online => _online;

  @override
  bool get isOnline => _online.value;

  Future<ConnectivityService> init() async {
    _deviceConnected = _hasInterface(await _connectivity.checkConnectivity());
    _refresh();
    _deviceSub = _connectivity.onConnectivityChanged.listen((results) {
      _deviceConnected = _hasInterface(results);
      _refresh();
    });
    _simulatorSub = _simulator.changes.listen((_) => _refresh());
    return this;
  }

  void _refresh() {
    _online.value = _deviceConnected && _simulator.mode != NetworkMode.offline;
  }

  static bool _hasInterface(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  @override
  void onClose() {
    _deviceSub?.cancel();
    _simulatorSub?.cancel();
    super.onClose();
  }
}
