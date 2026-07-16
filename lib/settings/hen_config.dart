import 'legal_urls.dart';
import 'wrapped_strings.dart';

// ============================================================
// HenConfig — app-wide identity, endpoints, timing knobs.
// ============================================================
// Identity is plain text; endpoints & credentials go through the
// XOR unwrapper in wrapped_strings.dart so plaintext never appears
// in the binary. All secrets default to empty until the manager
// hands over the raw values — in that state the shell degrades
// gracefully into the native game (offline path).
// ============================================================

class HenConfig {
  const HenConfig._();

  // ── Identity ────────────────────────────────────────────
  static const String packageId = 'com.henstroll.henstrollgame';
  static const String marketId = 'com.henstroll.henstrollgame';
  static const String displayName = 'Hen Stroll';

  // iOS App Store numeric id, unused on Android — kept empty.
  static const String storeNumericId = '';

  // ── Public web assets (Google Play + partner site) ──────
  static const String siteHome = kSiteHome;
  static const String privacyUrl = kPrivacyPolicyUrl;
  static const String helpUrl = kSupportUrl;

  // ── Secure endpoints & credentials (empty until packed) ─
  static String get gateUrl => decodeGateEndpoint();
  static String get trackerKey => decodeTrackerKey();
  static String get pushProject => decodePushProject();

  // ── Timing knobs (seconds) ──────────────────────────────
  // Push invite cooldown: 3 days (TZ §"push permission").
  static const int alertInviteCooldown = 3 * 24 * 60 * 60;

  // Organic recheck delay before the GCD retry fires.
  static const int organicRecheckDelay = 5;
}
