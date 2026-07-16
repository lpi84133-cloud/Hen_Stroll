import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../contract/entry_mode.dart';

// ============================================================
// LocalStore — persistence layer (prefs + secure storage).
// ============================================================
// Plain flags live in SharedPreferences; URLs live in encrypted
// storage. Key names are deliberately terse and neutral so a
// prefs dump does not reveal intent.
// ============================================================

class LocalStore {
  LocalStore({FlutterSecureStorage? secure})
      : _safe = secure ?? const FlutterSecureStorage();

  static const String _kMode = 'hs_mode_v1';
  static const String _kCachedLink = 'hs_link_pack';
  static const String _kLinkTtl = 'hs_link_ttl';
  static const String _kInviteUntil = 'hs_alert_cooldown';
  static const String _kAlertsAllowed = 'hs_alert_ok';
  static const String _kAlertsOsDenied = 'hs_alert_os_no';
  static const String _kPendingLink = 'hs_pending_link';

  late final SharedPreferences _prefs;
  final FlutterSecureStorage _safe;

  Future<void> warmUp() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Entry mode ──
  EntryMode readEntry() => EntryMode.restore(_prefs.getString(_kMode));

  Future<void> writeEntry(EntryMode mode) =>
      _prefs.setString(_kMode, mode.persistKey());

  // ── Cached content link ──
  Future<String?> readCachedLink() => _safe.read(key: _kCachedLink);

  Future<void> writeCachedLink(String link) =>
      _safe.write(key: _kCachedLink, value: link);

  // ── Link expiry ──
  int? readLinkTtl() => _prefs.getInt(_kLinkTtl);

  Future<void> writeLinkTtl(int unixSeconds) =>
      _prefs.setInt(_kLinkTtl, unixSeconds);

  bool linkExpired() {
    final int? ttl = readLinkTtl();
    if (ttl == null) return true;
    return _epoch() >= ttl;
  }

  // ── Alerts permission state ──
  bool alertsAllowed() => _prefs.getBool(_kAlertsAllowed) ?? false;

  Future<void> markAlertsAllowed(bool value) =>
      _prefs.setBool(_kAlertsAllowed, value);

  bool alertsOsBlocked() => _prefs.getBool(_kAlertsOsDenied) ?? false;

  Future<void> markAlertsOsBlocked() =>
      _prefs.setBool(_kAlertsOsDenied, true);

  int? readInviteCooldown() => _prefs.getInt(_kInviteUntil);

  Future<void> writeInviteCooldown(int unixSeconds) =>
      _prefs.setInt(_kInviteUntil, unixSeconds);

  bool shouldOfferAlerts() {
    if (alertsAllowed()) return false;
    if (alertsOsBlocked()) return false;
    final int? until = readInviteCooldown();
    if (until == null) return true;
    return _epoch() >= until;
  }

  // ── One-shot push link ──
  Future<void> stashPendingLink(String? link) async {
    if (link == null) {
      await _safe.delete(key: _kPendingLink);
    } else {
      await _safe.write(key: _kPendingLink, value: link);
    }
  }

  Future<String?> takePendingLink() async {
    final String? link = await _safe.read(key: _kPendingLink);
    if (link != null) await _safe.delete(key: _kPendingLink);
    return link;
  }

  static int _epoch() => DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
