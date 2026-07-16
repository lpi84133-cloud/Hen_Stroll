import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

// ============================================================
// WebPulse — connectivity probe.
// ============================================================
// isOnline() checks the adapter state (whitelisting VPN /
// bluetooth / other exotic transports per gray_part_pitfalls
// §3) AND fires a fast DNS lookup with a 7 s ceiling so captive
// portals / limited-networks read as offline.
// ============================================================

const Set<ConnectivityResult> _liveAdapters = <ConnectivityResult>{
  ConnectivityResult.wifi,
  ConnectivityResult.mobile,
  ConnectivityResult.ethernet,
  ConnectivityResult.vpn,
  ConnectivityResult.bluetooth,
  ConnectivityResult.other,
};

class WebPulse {
  WebPulse({Connectivity? connectivity})
      : _plugin = connectivity ?? Connectivity();

  final Connectivity _plugin;

  Future<bool> isOnline() async {
    final List<ConnectivityResult> states = await _plugin.checkConnectivity();
    if (!states.any(_liveAdapters.contains)) return false;

    try {
      final List<InternetAddress> hits = await InternetAddress.lookup(
        'cloudflare.com',
      ).timeout(const Duration(seconds: 7));
      return hits.isNotEmpty && hits.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Stream<List<ConnectivityResult>> get changes =>
      _plugin.onConnectivityChanged;
}
