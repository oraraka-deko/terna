import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'secure_vault_storage.dart';

const _walletIdsKey = 'terna_wallet_ids';
const _walletPrefix = 'terna_wallet_blob.';

SecureVaultStorage createSecureVaultStoragePlatform() =>
    FlutterSecureVaultStorage();

class FlutterSecureVaultStorage implements SecureVaultStorage {
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      migrateOnAlgorithmChange: true,
      migrateWithBackup: true,
      resetOnError: false,
    ),
  );
  final VaultStorageLock _writeLock = VaultStorageLock();

  FlutterSecureVaultStorage();

  @override
  Future<void> writeBlob(String walletId, EncryptedVaultBlob blob) =>
      _writeLock.synchronized(() async {
        await _storage.write(
          key: '$_walletPrefix$walletId',
          value: blob.encode(),
        );
        final ids = await _readWalletIds();
        if (!ids.contains(walletId)) {
          await _storage.write(
            key: _walletIdsKey,
            value: jsonEncode([...ids, walletId]),
          );
        }
      });

  @override
  Future<EncryptedVaultBlob?> readBlob(String walletId) async {
    final raw = await _storage.read(key: '$_walletPrefix$walletId');
    return raw == null ? null : EncryptedVaultBlob.decode(raw);
  }

  @override
  Future<void> deleteBlob(String walletId) => _writeLock.synchronized(() async {
    await _storage.delete(key: '$_walletPrefix$walletId');
    final ids = await _readWalletIds();
    if (ids.contains(walletId)) {
      await _storage.write(
        key: _walletIdsKey,
        value: jsonEncode(ids.where((id) => id != walletId).toList()),
      );
    }
  });

  @override
  Future<List<String>> listWalletIds() => _readWalletIds();

  Future<List<String>> _readWalletIds() async {
    final raw = await _storage.read(key: _walletIdsKey);
    if (raw == null) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded.whereType<String>().toList();
  }

  @override
  Future<void> wipeAll() => _writeLock.synchronized(_storage.deleteAll);
}
