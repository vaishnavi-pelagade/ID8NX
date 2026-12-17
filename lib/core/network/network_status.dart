/// Read-only answer to "can this phone reach the network right now?".
abstract interface class NetworkStatus {
  bool get isOnline;
}
