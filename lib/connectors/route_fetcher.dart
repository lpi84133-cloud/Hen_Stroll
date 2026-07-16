import 'dart:convert';

import '../contract/route_verdict.dart';
import '../settings/hen_config.dart';
import 'local_store.dart';
import 'mimic_client.dart';

// ============================================================
// RouteFetcher — posts the attribution body to the gate.
// ============================================================
// Sends the merged attribution body to the configured gate URL
// and parses the response into a RouteVerdict. On success it
// caches the destination link + ttl so returning launches can
// fall back to it. Missing endpoint or any error yields a
// blocked verdict → the shell falls back to the native game.
// ============================================================

class RouteFetcher {
  RouteFetcher(this._store);

  final LocalStore _store;

  Future<RouteVerdict> query(Map<String, dynamic> body) async {
    final String endpoint = HenConfig.gateUrl;
    if (endpoint.isEmpty) {
      return RouteVerdict.blocked('no-endpoint');
    }

    try {
      final dynamic response = await mimicClient
          .post(
            Uri.parse(endpoint),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        return RouteVerdict.blocked('http-${response.statusCode}');
      }

      final Map<String, dynamic> map =
          jsonDecode(response.body) as Map<String, dynamic>;
      final RouteVerdict verdict = RouteVerdict.fromMap(map);

      if (verdict.approved && verdict.hasDestination) {
        await _store.writeCachedLink(verdict.destination!);
        if (verdict.expiresAt != null) {
          await _store.writeLinkTtl(verdict.expiresAt!);
        }
      }
      return verdict;
    } catch (e) {
      return RouteVerdict.blocked(e.toString());
    }
  }

  Future<String?> cachedLink() => _store.readCachedLink();
}
