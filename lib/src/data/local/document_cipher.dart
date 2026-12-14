import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pointycastle/export.dart';

const _keyName = 'wiremit.identity.document-key.v1';
const _nonceLength = 12;
const _tagBits = 128;

final class DocumentCipher {
  DocumentCipher({required Future<Uint8List> Function() loadKey})
    : _loadKey = loadKey;

  factory DocumentCipher.withDeviceKey(FlutterSecureStorage storage) {
    return DocumentCipher(
      loadKey: () async {
        final stored = await storage.read(key: _keyName);
        if (stored != null) return base64Decode(stored);

        final key = _randomBytes(Random.secure(), 32);
        await storage.write(key: _keyName, value: base64Encode(key));
        return key;
      },
    );
  }

  final Future<Uint8List> Function() _loadKey;
  final Random _random = Random.secure();
  Future<Uint8List>? _keyRequest;

  Future<Uint8List> encrypt(Uint8List plaintext) async {
    final key = await _key();
    final nonce = _randomBytes(_random, _nonceLength);
    final ciphertext = _gcm(true, key, nonce).process(plaintext);
    return Uint8List(nonce.length + ciphertext.length)
      ..setAll(0, nonce)
      ..setAll(nonce.length, ciphertext);
  }

  Future<Uint8List> decrypt(Uint8List payload) async {
    if (payload.length < _nonceLength + _tagBits ~/ 8) {
      throw const FormatException('Invalid encrypted capture');
    }
    final key = await _key();
    final nonce = Uint8List.sublistView(payload, 0, _nonceLength);
    final ciphertext = Uint8List.sublistView(payload, _nonceLength);
    return _gcm(false, key, nonce).process(ciphertext);
  }

  Future<Uint8List> _key() async {
    final request = _keyRequest ??= _loadKey();
    try {
      final key = await request;
      if (key.length != 32) throw const FormatException('Invalid capture key');
      return key;
    } catch (_) {
      if (identical(_keyRequest, request)) _keyRequest = null;
      rethrow;
    }
  }

  GCMBlockCipher _gcm(bool encrypt, Uint8List key, Uint8List nonce) {
    return GCMBlockCipher(AESEngine())..init(
      encrypt,
      AEADParameters(KeyParameter(key), _tagBits, nonce, Uint8List(0)),
    );
  }
}

Uint8List _randomBytes(Random random, int size) =>
    Uint8List.fromList(List.generate(size, (_) => random.nextInt(256)));
