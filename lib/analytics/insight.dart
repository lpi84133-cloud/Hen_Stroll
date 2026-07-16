import 'package:clarity_flutter/clarity_flutter.dart';

import 'insight_env.dart';

// ============================================================
// Insight — crash-safe façade over Microsoft Clarity.
// ============================================================
// Session replay captures the native Flutter surface (loading,
// push-invite, NoWifi, menu, game, and the WebView container).
// The DOM inside the WebView is NOT recorded — custom events
// from the injected JS probe (HenInsight channel) are the only
// funnel signals for on-site actions.
//
// ALL calls are wrapped in _guard() so a Clarity exception can
// NEVER crash the gray flow. Never call Clarity directly —
// always go through this façade.
// ============================================================

class Insight {
  const Insight._();

  static ClarityConfig get config => ClarityConfig(
        projectId: kClarityProjectId,
        logLevel: LogLevel.None,
      );

  /// Group the session by AppsFlyer id + attach attribution tags.
  /// No-op when [aid] is blank so a missing id never wipes a good one.
  static void identify(String? aid, {Map<String, String> tags = const {}}) {
    if (aid != null && aid.isNotEmpty) {
      _guard(() => Clarity.setCustomUserId(_clip(aid, 255)));
      tag('aid', aid);
    }
    tags.forEach(tag);
  }

  /// Call once when a screen is shown (in initState, never in build).
  /// Sets the label, emits a stable per-screen event, and mirrors the
  /// name into the persistent `last_screen` tag so the dashboard can
  /// filter by drop-off screen.
  static void screen(String name) {
    _guard(() {
      Clarity.setCurrentScreenName(_clip(name, 255));
      Clarity.setCustomTag('last_screen', _clip(name, 255));
    });
    event('screen_$name');
  }

  /// Update the current screen label without emitting an extra event.
  /// Useful for SPA sub-pages inside the WebView.
  static void screenName(String name) => _guard(() {
        Clarity.setCurrentScreenName(_clip(name, 255));
        Clarity.setCustomTag('last_screen', _clip(name, 255));
      });

  /// Emit a custom funnel event. Keep names STABLE and few.
  /// Put high-cardinality values (URLs, error text) in tags, not names.
  static void event(String name) =>
      _guard(() => Clarity.sendCustomEvent(_clip(name, 254)));

  /// Attach a custom tag for session-level slicing in the dashboard.
  static void tag(String key, String value) {
    if (value.isEmpty) return;
    _guard(() => Clarity.setCustomTag(key, _clip(value, 255)));
  }

  static String _clip(String v, int max) =>
      v.length <= max ? v : v.substring(0, max);

  static void _guard(void Function() body) {
    try {
      body();
    } catch (_) {}
  }
}
