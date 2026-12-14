import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

Future<bool> matchesDemoPassword({
  required String password,
  required String salt,
  required String verifier,
  required int iterations,
}) => Isolate.run(() {
  final expected = _decodeHex(verifier);
  final bytes = Uint8List.fromList(utf8.encode(password));
  final deriver = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
    ..init(Pbkdf2Parameters(_decodeHex(salt), iterations, expected.length));
  try {
    final actual = deriver.process(bytes);
    var mismatch = 0;
    for (var index = 0; index < expected.length; index++) {
      mismatch |= expected[index] ^ actual[index];
    }
    actual.fillRange(0, actual.length, 0);
    return mismatch == 0;
  } finally {
    bytes.fillRange(0, bytes.length, 0);
  }
});

Uint8List _decodeHex(String hex) => Uint8List.fromList([
  for (var index = 0; index < hex.length; index += 2)
    int.parse(hex.substring(index, index + 2), radix: 16),
]);
