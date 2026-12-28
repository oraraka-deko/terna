import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'secure_vault_storage_platform.dart'
    if (dart.library.io) 'secure_vault_storage_io.dart'
    if (dart.library.js_interop) 'secure_vault_storage_web.dart';

abstract interface class VaultCipher {
  Future<EncryptedVaultBlob> encrypt({
    required Uint8List plaintext,
    required String secret, // User passphrase/PIN material
    required Map<String, String> aad,
  });

  Future<Uint8List> decrypt({
    required EncryptedVaultBlob blob,
    required String secret,
    required Map<String, String> expectedAad,
  });
}

class VaultStorageLock {
  Future<void> _tail = Future<void>.value();

  Future<T> synchronized<T>(Future<T> Function() action) async {
    final previous = _tail;
    final release = Completer<void>();
    _tail = release.future;
    await previous;
    try {
      return await action();
    } finally {
      release.complete();
    }
  }
}

class EncryptedVaultBlob {
  final int version;
  final String kdf; // e.g. 'pbkdf2-hmac-sha256'
  final int iterations;
  final String cipher; // e.g. 'aes-256-gcm'
  final String saltB64;
  final String nonceB64;
  final String ciphertextB64;
  final String aadJson;

  const EncryptedVaultBlob({
    required this.version,
    required this.kdf,
    required this.iterations,
    required this.cipher,
    required this.saltB64,
    required this.nonceB64,
    required this.ciphertextB64,
    required this.aadJson,
  });

  Map<String, dynamic> toJson() => {
    'version': version,
    'kdf': kdf,
    'iterations': iterations,
    'cipher': cipher,
    'saltB64': saltB64,
    'nonceB64': nonceB64,
    'ciphertextB64': ciphertextB64,
    'aadJson': aadJson,
  };

  factory EncryptedVaultBlob.fromJson(Map<String, dynamic> json) =>
      EncryptedVaultBlob(
        version: json['version'] as int,
        kdf: json['kdf'] as String,
        iterations: json['iterations'] as int,
        cipher: json['cipher'] as String,
        saltB64: json['saltB64'] as String,
        nonceB64: json['nonceB64'] as String,
        ciphertextB64: json['ciphertextB64'] as String,
        aadJson: json['aadJson'] as String,
      );

  String encode() => jsonEncode(toJson());
  static EncryptedVaultBlob decode(String raw) =>
      EncryptedVaultBlob.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

abstract interface class SecureVaultStorage {
  Future<void> writeBlob(String walletId, EncryptedVaultBlob blob);
  Future<EncryptedVaultBlob?> readBlob(String walletId);
  Future<void> deleteBlob(String walletId);
  Future<List<String>> listWalletIds();
  Future<void> wipeAll();
}

SecureVaultStorage createSecureVaultStorage() =>
    createSecureVaultStoragePlatform();

class CryptographyVaultCipher implements VaultCipher {
  static const iterations = 210000;

  const CryptographyVaultCipher();

  @override
  Future<EncryptedVaultBlob> encrypt({
    required Uint8List plaintext,
    required String secret,
    required Map<String, String> aad,
  }) async {
    final cipher = AesGcm.with256bits();
    final secureRandom = Random.secure();
    final salt = Uint8List.fromList(
      List<int>.generate(16, (_) => secureRandom.nextInt(256)),
    );
    final nonce = cipher.newNonce();
    if (salt.length != 16) {
      throw StateError('AES-GCM salt generation returned an invalid length.');
    }

    final aadJson = jsonEncode(_sortedAad(aad));
    final key = await Pbkdf2.hmacSha256(
      iterations: iterations,
      bits: 256,
    ).deriveKeyFromPassword(password: secret, nonce: salt);
    final secretBox = await cipher.encrypt(
      plaintext,
      secretKey: key,
      nonce: nonce,
      aad: utf8.encode(aadJson),
    );

    final ciphertext = Uint8List.fromList([
      ...secretBox.cipherText,
      ...secretBox.mac.bytes,
    ]);
    return EncryptedVaultBlob(
      version: 1,
      kdf: 'pbkdf2-hmac-sha256',
      iterations: iterations,
      cipher: 'aes-256-gcm',
      saltB64: base64Encode(salt),
      nonceB64: base64Encode(nonce),
      ciphertextB64: base64Encode(ciphertext),
      aadJson: aadJson,
    );
  }

  @override
  Future<Uint8List> decrypt({
    required EncryptedVaultBlob blob,
    required String secret,
    required Map<String, String> expectedAad,
  }) async {
    if (blob.version != 1 ||
        blob.kdf != 'pbkdf2-hmac-sha256' ||
        blob.cipher != 'aes-256-gcm') {
      throw UnsupportedError('Unsupported vault blob format.');
    }

    final expectedAadJson = jsonEncode(_sortedAad(expectedAad));
    if (blob.aadJson != expectedAadJson) {
      throw const FormatException('Vault associated data does not match.');
    }

    final salt = base64Decode(blob.saltB64);
    final nonce = base64Decode(blob.nonceB64);
    final ciphertext = base64Decode(blob.ciphertextB64);
    if (ciphertext.length < 16) {
      throw FormatException('Vault ciphertext is truncated.');
    }

    final cipher = AesGcm.with256bits();
    final key = await Pbkdf2.hmacSha256(
      iterations: blob.iterations,
      bits: 256,
    ).deriveKeyFromPassword(password: secret, nonce: salt);
    final cleartext = await cipher.decrypt(
      SecretBox(
        ciphertext.sublist(0, ciphertext.length - 16),
        nonce: nonce,
        mac: Mac(ciphertext.sublist(ciphertext.length - 16)),
      ),
      secretKey: key,
      aad: utf8.encode(expectedAadJson),
    );
    return Uint8List.fromList(cleartext);
  }

  Map<String, String> _sortedAad(Map<String, String> aad) {
    final keys = aad.keys.toList()..sort();
    return {for (final key in keys) key: aad[key]!};
  }
}
