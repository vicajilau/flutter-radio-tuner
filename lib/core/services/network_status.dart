import 'package:connectivity_plus/connectivity_plus.dart';

/// Whether the device has a network to reach the stations.
class NetworkStatus {
  Future<bool> isOnline() async =>
      _hasNetwork(await Connectivity().checkConnectivity());

  /// Every change of the network, as whether there is one after it.
  Stream<bool> get changes =>
      Connectivity().onConnectivityChanged.map(_hasNetwork);

  bool _hasNetwork(List<ConnectivityResult> results) =>
      !results.contains(ConnectivityResult.none);
}
