import 'dart:async';

/// How the simulated network behaves.
enum NetworkMode {
  online('Online', 'Every upload succeeds.'),
  flaky('Flaky', 'About half the uploads fail and are retried.'),
  offline('Offline', 'No signal. Visits queue on the phone.');

  const NetworkMode(this.label, this.description);

  final String label;
  final String description;
}

/// Lets a demo or a reviewer reproduce field conditions on demand.
///
/// The app talks to a stub endpoint, so this is the switch that makes it
/// drop or degrade. In a production build it would be left out.
class NetworkSimulator {
  NetworkSimulator({NetworkMode initialMode = NetworkMode.online}) : _mode = initialMode;

  static const double flakyFailureRate = 0.5;

  final StreamController<NetworkMode> _changes = StreamController.broadcast();
  NetworkMode _mode;

  NetworkMode get mode => _mode;

  Stream<NetworkMode> get changes => _changes.stream;

  set mode(NetworkMode value) {
    if (value == _mode) return;
    _mode = value;
    _changes.add(value);
  }

  Future<void> dispose() => _changes.close();
}
