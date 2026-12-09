import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ChatEncryptionService {
  ChatEncryptionService._();

  static final Random _random = Random.secure();

  static enc.Key _resolveAes256Key() {
    final raw = dotenv.maybeGet('CHAT_AES_KEY_32')?.trim() ?? '';
    if (raw.isEmpty) {
      throw StateError('CHAT_AES_KEY_32 belum diatur di file .env');
    }
    final bytes = utf8.encode(raw);
    if (bytes.length == 32) {
      return enc.Key(Uint8List.fromList(bytes));
    }
    final digest = sha256.convert(bytes);
    return enc.Key(Uint8List.fromList(digest.bytes));
  }

  static Uint8List _randomIv16() {
    final ivBytes = Uint8List(16);
    for (var i = 0; i < ivBytes.length; i++) {
      ivBytes[i] = _random.nextInt(256);
    }
    return ivBytes;
  }

  static String encryptMessage(String plainText) {
    if (plainText.isEmpty) return '';
    final key = _resolveAes256Key();
    final ivBytes = _randomIv16();
    final iv = enc.IV(ivBytes);

    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(plainText, iv: iv);

    final combined = Uint8List(ivBytes.length + encrypted.bytes.length)
      ..setRange(0, ivBytes.length, ivBytes)
      ..setRange(
        ivBytes.length,
        ivBytes.length + encrypted.bytes.length,
        encrypted.bytes,
      );

    return base64Encode(combined);
  }

  static String decryptMessage(String cipherPayload) {
    if (cipherPayload.isEmpty) return '';
    try {
      final combined = base64Decode(cipherPayload);
      if (combined.length <= 16) {
        return cipherPayload;
      }

      final ivBytes = combined.sublist(0, 16);
      final cipherBytes = combined.sublist(16);

      final key = _resolveAes256Key();
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
      return encrypter.decrypt(
        enc.Encrypted(Uint8List.fromList(cipherBytes)),
        iv: enc.IV(Uint8List.fromList(ivBytes)),
      );
    } catch (_) {
      return cipherPayload;
    }
  }
}