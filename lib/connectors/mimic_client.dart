import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../settings/wrapped_strings.dart';

// ============================================================
// MimicClient — real-device User-Agent wrapper.
// ============================================================
// Every outgoing request (gate POST, GCD retry, push image
// fetch) and the WebView all share one UA that mimics the
// user's real device Chrome/Safari. See
// .cursor/rules/gray_user_agent.mdc §"Baseline rules".
// ============================================================

class MimicClient extends http.BaseClient {
  final http.Client _inner = http.Client();
  String _ua = 'Mozilla/5.0';

  String get userAgent => _ua;

  Future<void> prime() async {
    final String chrome =
        _defaultIfBlank(decodeChromeVersion(), '149.0.7743.118');
    final String webkit = _defaultIfBlank(decodeWebkitVersion(), '537.36');

    try {
      final DeviceInfoPlugin probe = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final AndroidDeviceInfo a = await probe.androidInfo;
        final String tag = a.display.isNotEmpty ? a.display : a.id;
        _ua = 'Mozilla/5.0 (Linux; Android ${a.version.release}; '
            '${a.brand} ${a.model} Build/$tag) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Chrome/$chrome Mobile Safari/$webkit';
      } else if (Platform.isIOS) {
        final IosDeviceInfo i = await probe.iosInfo;
        final String os = i.systemVersion.replaceAll('.', '_');
        _ua = 'Mozilla/5.0 (iPhone; CPU iPhone OS $os like Mac OS X) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Version/${i.systemVersion} Mobile/15E148 Safari/$webkit';
      }
    } catch (_) {
      _ua = 'Mozilla/5.0 (Linux; Android 14; Pixel 7 Build/UP1A) '
          'AppleWebKit/$webkit (KHTML, like Gecko) '
          'Chrome/$chrome Mobile Safari/$webkit';
    }
  }

  static String _defaultIfBlank(String value, String fallback) =>
      value.isEmpty ? fallback : value;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => _ua);
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}

/// Shared instance used by every networking connector.
final MimicClient mimicClient = MimicClient();
