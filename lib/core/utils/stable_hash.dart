/// 32-bit FNV-1a hash of [text]: unlike `String.hashCode`, identical on
/// every run, so it can seed deterministic mock data.
///
/// The multiply by the FNV prime (2²⁴ + 0x193) is split so intermediate
/// values stay below 2⁵³, keeping it exact when compiled to JavaScript.
int stableHash(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    final x = hash ^ unit;
    hash = (x * 0x193 + (x & 0xFF) * 0x1000000) & 0xFFFFFFFF;
  }
  return hash;
}
