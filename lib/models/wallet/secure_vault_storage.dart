import 'dart:convert';
import 'dart:typed_data';

abstract interface class VaultCipher {
  Future<EncryptedVaultBlob> encrypt({
    required Uint8List plaintext,
    required String secret, // User passphrase/PIN material
    required Map<String, String> aad,
  });

  Future<Uint8List> decrypt({
    required EncryptedVaultBlob blob,
    required String secret,
  });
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