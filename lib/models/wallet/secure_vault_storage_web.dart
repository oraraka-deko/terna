import 'dart:convert';

import 'package:web/web.dart' as web;

import 'secure_vault_storage.dart';

const _walletIdsKey = 'terna_wallet_ids';
const _walletPrefix = 'terna_wallet_blob.';

SecureVaultStorage createSecureVaultStoragePlatform() =>
    WebSecureVaultStorage();

class WebSecureVaultStorage implements SecureVaultStorage {
  final VaultStorageLock _writeLock = VaultStorageLock();

  WebSecureVaultStorage();

  web.Storage get _storage => web.window.localStorage;

  void _requireSecureContext() {
    if (!web.window.isSecureContext) {
      throw StateError('Secure wallet storage requires HTTPS or localhost.');
    }
  }

  @override
  Future<void> writeBlob(String walletId, EncryptedVaultBlob blob) =>
      _writeLock.synchronized(() async {
        _requireSecureContext();
        _storage.setItem('$_walletPrefix$walletId', blob.encode());
        final ids = await _readWalletIds();
        if (!ids.contains(walletId)) {
          _storage.setItem(_walletIdsKey, jsonEncode([...ids, walletId]));
        }
      });

  @override
  Future<EncryptedVaultBlob?> readBlob(String walletId) async {
    _requireSecureContext();
    final raw = _storage.getItem('$_walletPrefix$walletId');
    return raw == null ? null : EncryptedVaultBlob.decode(raw);
  }

  @override
  Future<void> deleteBlob(String walletId) => _writeLock.synchronized(() async {
    _requireSecureContext();
    _storage.removeItem('$_walletPrefix$walletId');
    final ids = await _readWalletIds();
    _storage.setItem(
      _walletIdsKey,
      jsonEncode(ids.where((id) => id != walletId).toList()),
    );
  });

  @override
  Future<List<String>> listWalletIds() {
    _requireSecureContext();
    return _readWalletIds();
  }

  Future<List<String>> _readWalletIds() async {
    final raw = _storage.getItem(_walletIdsKey);
    if (raw == null) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded.whereType<String>().toList();
  }

  @override
  Future<void> wipeAll() => _writeLock.synchronized(() async {
    _requireSecureContext();
    for (var index = _storage.length - 1; index >= 0; index--) {
      final key = _storage.key(index);
      if (key == _walletIdsKey || key?.startsWith(_walletPrefix) == true) {
        _storage.removeItem(key!);
      }
    }
  });
}
