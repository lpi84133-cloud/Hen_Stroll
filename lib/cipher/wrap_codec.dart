import 'dart:typed_data';

// ============================================================
// wrap_codec — project-unique keystream XOR obfuscator.
// ============================================================
// Sensitive strings (gate URL, dev keys, UA fragments) live in
// wrapped_strings.dart as byte lists. This file decodes them back
// to plaintext at runtime.
//
// Diversification from any prior project is enforced by:
//   • a fresh `_seedToken` (opaque ASCII, no theme link)
//   • a fresh `_windowLen` (16–48, different from every prior app)
//   • djb2-style seed hash (NOT the well-known FNV-1a used in some
//     open-source templates)
//   • xorshift shifts (7, 15, 9) — deliberately different from the
//     classic (13, 17, 5) triple
//   • positional mix `(i * 5 + 3) & 0xFF` instead of plain `i & 0xFF`
// ============================================================

const String _seedToken = 'Qb7Nzp3Vy_kM4x';
const int _windowLen = 37;

Uint8List _forgeStream() {
  // djb2 hash of the seed token.
  int hash = 5381;
  for (final int c in _seedToken.codeUnits) {
    hash = (((hash << 5) & 0xFFFFFFFF) + hash) & 0xFFFFFFFF;
    hash = (hash ^ c) & 0xFFFFFFFF;
  }

  int state = hash == 0 ? 0x6C078965 : hash;
  final Uint8List window = Uint8List(_windowLen);
  for (int i = 0; i < _windowLen; i++) {
    state ^= (state << 7) & 0xFFFFFFFF;
    state ^= state >> 15;
    state ^= (state << 9) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    window[i] = (state >> 8) & 0xFF;
  }
  return window;
}

final Uint8List _window = _forgeStream();

/// Reverse the packed byte list back into the original text.
/// Empty input → empty output (safe fallback for un-packed slots).
String unwrap(List<int> packed) {
  if (packed.isEmpty) return '';
  final Uint8List out = Uint8List(packed.length);
  for (int i = 0; i < packed.length; i++) {
    out[i] = (packed[i] ^ _window[i % _windowLen] ^ ((i * 5 + 3) & 0xFF)) & 0xFF;
  }
  return String.fromCharCodes(out);
}
