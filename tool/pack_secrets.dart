// ignore_for_file: avoid_print
// ============================================================
// pack_secrets — mirrors lib/cipher/wrap_codec.dart to encode
// plaintext values into the byte lists pasted into
// lib/settings/wrapped_strings.dart.
//
// Run:  dart run tool/pack_secrets.dart
// ============================================================

const String seedToken = 'Qb7Nzp3Vy_kM4x';
const int windowLen = 37;

List<int> forgeStream() {
  int hash = 5381;
  for (final int c in seedToken.codeUnits) {
    hash = (((hash << 5) & 0xFFFFFFFF) + hash) & 0xFFFFFFFF;
    hash = (hash ^ c) & 0xFFFFFFFF;
  }
  int state = hash == 0 ? 0x6C078965 : hash;
  final List<int> w = List<int>.filled(windowLen, 0);
  for (int i = 0; i < windowLen; i++) {
    state ^= (state << 7) & 0xFFFFFFFF;
    state ^= state >> 15;
    state ^= (state << 9) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    w[i] = (state >> 8) & 0xFF;
  }
  return w;
}

final List<int> window = forgeStream();

List<int> wrap(String plain) {
  final List<int> bytes = plain.codeUnits;
  final List<int> out = List<int>.filled(bytes.length, 0);
  for (int i = 0; i < bytes.length; i++) {
    out[i] = (bytes[i] ^ window[i % windowLen] ^ ((i * 5 + 3) & 0xFF)) & 0xFF;
  }
  return out;
}

void emit(String label, String plain) {
  if (plain.isEmpty) {
    print('// $label — empty');
    print('const <int>[];\n');
    return;
  }
  final List<int> packed = wrap(plain);
  print('// $label  <= "$plain"');
  print('const <int>[${packed.join(', ')}],\n');
}

void main() {
  // Values supplied by the customer / manager. Anything blank is
  // filled in later when credentials land.
  const String gateEndpoint = 'https://henstroll.com/config.php';
  const String gcdBase = 'https://gcdsdk.appsflyer.com/install_data/v4.0/';
  // Chrome major stays at 149 (per gray_user_agent.mdc); build+patch
  // are freshly generated for THIS project — do not reuse.
  const String chromeVersion = '149.0.7743.118';
  const String webkitVersion = '537.36';

  const String trackerKey = 'JuARrECuNvwZbJ9nCw7EXD';
  const String pushProject = '232861024623';

  print('=== Hen Stroll pack_secrets ===\n');
  emit('gateEndpoint', gateEndpoint);
  emit('gcdBase', gcdBase);
  emit('chromeVersion', chromeVersion);
  emit('webkitVersion', webkitVersion);
  emit('trackerKey', trackerKey);
  emit('pushProject', pushProject);
}
