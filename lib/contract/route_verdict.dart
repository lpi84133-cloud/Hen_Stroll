/// The parsed decision returned by the gate (config) endpoint.
///
/// Backend contract: `{ ok: bool, url: string?, expires: int?, message: string? }`
/// — the wire keys are preserved verbatim; only the local field names
/// differ.
class RouteVerdict {
  const RouteVerdict({
    required this.approved,
    this.destination,
    this.diagnostic,
    this.expiresAt,
  });

  /// Backend `ok`. `true` → show the WebView at [destination].
  final bool approved;

  /// Backend `url` — the content URL to open.
  final String? destination;

  /// Backend `message` — diagnostic note, e.g. `"organic"`.
  final String? diagnostic;

  /// Backend `expires` — unix seconds after which [destination]
  /// should be re-fetched.
  final int? expiresAt;

  factory RouteVerdict.fromMap(Map<String, dynamic> map) {
    return RouteVerdict(
      approved: map['ok'] as bool? ?? false,
      destination: map['url'] as String?,
      diagnostic: map['message'] as String?,
      expiresAt: map['expires'] as int?,
    );
  }

  factory RouteVerdict.blocked(String reason) =>
      RouteVerdict(approved: false, diagnostic: reason);

  bool get hasDestination =>
      destination != null && destination!.isNotEmpty;
}
