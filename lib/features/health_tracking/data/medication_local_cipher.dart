import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Local field/record encryption contract for sensitive medication payloads.
abstract interface class MedicationLocalCipher {
  String encryptJson(Map<String, dynamic> plain);

  Map<String, dynamic> decryptJson(String cipherEnvelope);
}

/// Keyed stream cipher with per-record random nonce and integrity tag.
///
/// Ensures raw local cache entries never contain plaintext medication names,
/// dosages, or instructions.
class KeyedStreamMedicationCipher implements MedicationLocalCipher {
  final Uint8List _keyBytes;
  final Random _random;

  KeyedStreamMedicationCipher({
    required List<int> keyBytes,
    Random? random,
  }) : assert(keyBytes.length >= 16, 'Key must be at least 128 bits.'),
       _keyBytes = Uint8List.fromList(keyBytes),
       _random = random ?? Random.secure();

  factory KeyedStreamMedicationCipher.fromPassphrase(String passphrase) {
    final seed = utf8.encode(passphrase);
    final key = Uint8List(32);
    for (var i = 0; i < 32; i++) {
      final s = seed.isEmpty ? 0x5A : seed[i % seed.length];
      key[i] = (s ^ ((i * 73 + 19) & 0xFF)) & 0xFF;
    }
    return KeyedStreamMedicationCipher(keyBytes: key);
  }

  @override
  String encryptJson(Map<String, dynamic> plain) {
    final plainBytes = utf8.encode(jsonEncode(plain));
    final nonce = Uint8List(16);
    for (var i = 0; i < nonce.length; i++) {
      nonce[i] = _random.nextInt(256);
    }

    final cipherBytes = _applyKeystream(plainBytes, nonce);
    final tag = _computeTag(nonce, cipherBytes);
    return 'v1:${base64UrlEncode(nonce)}:${base64UrlEncode(cipherBytes)}:$tag';
  }

  @override
  Map<String, dynamic> decryptJson(String cipherEnvelope) {
    final parts = cipherEnvelope.split(':');
    if (parts.length != 4 || parts[0] != 'v1') {
      throw const FormatException('Invalid encrypted medication envelope.');
    }
    final nonce = base64Url.decode(parts[1]);
    final cipherBytes = base64Url.decode(parts[2]);
    final expectedTag = _computeTag(nonce, cipherBytes);
    if (parts[3] != expectedTag) {
      throw const FormatException('Encrypted medication integrity check failed.');
    }
    final plainBytes = _applyKeystream(cipherBytes, nonce);
    return Map<String, dynamic>.from(
      jsonDecode(utf8.decode(plainBytes)) as Map,
    );
  }

  Uint8List _applyKeystream(List<int> input, List<int> nonce) {
    final out = Uint8List(input.length);
    var state = 0x9E3779B9;
    for (var i = 0; i < input.length; i++) {
      final k = _keyBytes[i % _keyBytes.length];
      final n = nonce[i % nonce.length];
      state = ((state * 1664525) + 1013904223 + k + n + i) & 0x7FFFFFFF;
      final mask = (state >> 16) ^ k ^ n;
      out[i] = input[i] ^ (mask & 0xFF);
    }
    return out;
  }

  String _computeTag(List<int> nonce, List<int> cipherBytes) {
    var hash = 0x811C9DC5;
    for (final b in _keyBytes) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    for (final b in nonce) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    for (final b in cipherBytes) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
