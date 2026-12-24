import 'dart:typed_data';

import 'big5_table.dart';

/// Whether [bytes] are Big5 (Taiwan / Hong Kong) rather than GBK.
///
/// Both use two-byte codes with a lead of 0x81+, so GBK decoding a Big5 file
/// "succeeds" as mojibake. The shape of the codes differs:
///  - Big5 puts its 5401 common characters at leads 0xA4-0xC6, so real text is
///    almost entirely there; GBK text spreads over 0xB0-0xF7.
///  - About half of Big5's second bytes are below 0x7F; simplified GBK text
///    practically never has one, and traditional GBK text uses leads below
///    0xA1, which Big5 does not.
/// Measured on 14k-character samples: Big5 scores 0.999 / 0.58, GBK 0.54 /
/// 0.00 (simplified) and 0.37 / 0.14 (traditional).
bool looksLikeBig5(Uint8List bytes) {
  final end = bytes.length < 65536 ? bytes.length : 65536;
  var common = 0;
  var lowTrail = 0;
  var total = 0;
  for (var i = 0; i + 1 < end; i++) {
    final lead = bytes[i];
    if (lead < 0x81) continue;
    final trail = bytes[++i];
    // Punctuation (0xA1-0xA3) says nothing about which characters are used.
    if (lead >= 0xA1 && lead <= 0xA3) continue;
    total++;
    if (_trailIndex(trail) < 0) continue;
    if (lead >= 0xA4 && lead <= 0xC6) common++;
    if (trail < 0x7F) lowTrail++;
  }
  // Too little text to tell: stay with GBK, the far more likely one here.
  if (total < 20) return false;
  return common / total >= 0.95 && lowTrail / total >= 0.2;
}

/// Decodes Big5 (code page 950 plus HKSCS). Bytes that are not valid Big5
/// become U+FFFD instead of failing the book.
String decodeBig5(Uint8List bytes) {
  final units = Uint16List(bytes.length);
  var length = 0;
  for (var i = 0; i < bytes.length; i++) {
    final lead = bytes[i];
    if (lead < 0x80) {
      units[length++] = lead;
      continue;
    }
    final trail = i + 1 < bytes.length ? _trailIndex(bytes[i + 1]) : -1;
    if (lead < 0x87 || lead > 0xFE || trail < 0) {
      units[length++] = 0xFFFD;
      continue;
    }
    units[length++] = kBig5Table.codeUnitAt((lead - 0x87) * 157 + trail);
    i++;
  }
  return String.fromCharCodes(units, 0, length);
}

int _trailIndex(int trail) {
  if (trail >= 0x40 && trail <= 0x7E) return trail - 0x40;
  if (trail >= 0xA1 && trail <= 0xFE) return trail - 0xA1 + 63;
  return -1;
}
