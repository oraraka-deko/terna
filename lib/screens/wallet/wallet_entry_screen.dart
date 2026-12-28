import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import '../../models/wallet/secure_vault_storage.dart';
import 'setup_wallet.dart';
import 'wallet_home.dart';

class WalletEntryScreen extends StatefulWidget {
  const WalletEntryScreen({super.key});

  @override
  State<WalletEntryScreen> createState() => _WalletEntryScreenState();
}

class _WalletEntryScreenState extends State<WalletEntryScreen> {
  final _storage = createSecureVaultStorage();
  final _cipher = const CryptographyVaultCipher();
  bool _loading = true;
  bool _unlocking = false;
  String? _error;
  String? _existingWalletId;
  EncryptedVaultBlob? _existingBlob;

  @override
  void initState() {
    super.initState();
    _loadExistingWallet();
  }

  Future<void> _loadExistingWallet() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ids = await _storage.listWalletIds();
      if (ids.isEmpty) {
        if (!mounted) return;
        setState(() => _loading = false);
        return;
      }

      final walletId = ids.first;
      final blob = await _storage.readBlob(walletId);
      if (!mounted) return;
      setState(() {
        _existingWalletId = walletId;
        _existingBlob = blob;
        _loading = false;
      });
      if (blob != null) {
        await _promptUnlock();
      } else {
        setState(
          () => _error =
              'A wallet entry was found, but its vault blob could not be read.',
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not inspect saved wallets: $error';
      });
    }
  }

  Future<void> _promptUnlock() async {
    if (_existingBlob == null) return;
    final pinController = TextEditingController();
    final unlocked = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Unlock wallet'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: pinController,
                    obscureText: true,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    decoration: const InputDecoration(
                      labelText: '4-digit PIN',
                      counterText: '',
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Use recovery phrase'),
                ),
                ElevatedButton(
                  onPressed: _unlocking
                      ? null
                      : () async {
                          if (pinController.text.length != 4) {
                            setDialogState(
                              () => _error = 'Enter the 4-digit vault PIN.',
                            );
                            return;
                          }
                          setDialogState(() => _unlocking = true);
                          setState(() => _error = null);
                          final success = await _unlockWithPin(
                            pinController.text,
                          );
                          setDialogState(() => _unlocking = false);
                          if (success && dialogContext.mounted) {
                            Navigator.of(dialogContext).pop(true);
                          } else {
                            setDialogState(() {
                              _error = 'Incorrect PIN or corrupted vault blob. The saved wallet was not deleted.';
                            });
                          }
                        },
                  child: Text(_unlocking ? 'Unlocking...' : 'Unlock'),
                ),
              ],
            );
          },
        );
      },
    );
    pinController.dispose();

    if (unlocked == false && mounted) {
      setState(() => _existingBlob = null);
    }
  }

  Future<bool> _unlockWithPin(String pin) async {
    final blob = _existingBlob;
    final walletId = _existingWalletId;
    if (blob == null || walletId == null) return false;
    try {
      final decodedAad = jsonDecode(blob.aadJson);
      if (decodedAad is! Map ||
          decodedAad['walletId'] != walletId ||
          decodedAad['format'] != 'terna-mnemonic-v1') {
        throw const FormatException('Vault metadata is invalid.');
      }
      final walletKind = decodedAad['walletKind']?.toString();
      final profileName = decodedAad['mnemonicProfile']?.toString();
      if (profileName == null ||
          !const {
            'tonNative',
            'bip39',
            'bip39TonEd25519',
            'walletTgRotation',
          }.contains(profileName) ||
          (walletKind != 'walletTg' && walletKind != 'walletRestore')) {
        throw const FormatException('Vault wallet profile is invalid.');
      }
      final expectedAad = <String, String>{
        'walletId': walletId,
        'mnemonicProfile': profileName,
        'format': 'terna-mnemonic-v1',
        'walletKind': walletKind!,
      };
      final plaintext = await _cipher.decrypt(
        blob: blob,
        secret: pin,
        expectedAad: expectedAad,
      );
      final words = utf8.decode(plaintext).trim().split(RegExp(r'\s+'));
      plaintext.fillRange(0, plaintext.length, 0);

      try {
        final Wallet wallet;
        if (walletKind == 'walletTg' ||
            profileName == MnemonicProfile.walletTgRotation.name) {
          wallet = await Wallet.restoreWalletTg(mnemonicWords: words);
        } else {
          final profile = switch (profileName) {
            'bip39' => MnemonicProfile.bip39,
            'bip39TonEd25519' => MnemonicProfile.bip39TonEd25519,
            _ => MnemonicProfile.tonNative,
          };
          wallet = await Wallet.restore(
            mnemonicWords: words,
            mnemonicProfile: profile,
          );
        }

        if (!mounted) return false;
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => WalletHome(wallet: wallet)),
        );
        return true;
      } finally {
        words.fillRange(0, words.length, '');
      }
    } catch (error, stackTrace) {
      debugPrint('Wallet unlock failed: $error\n$stackTrace');
      if (!mounted) return false;
      setState(() => _error = 'Wallet unlock failed: $error');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_existingBlob != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Wallet')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _promptUnlock,
                child: const Text('Unlock saved wallet'),
              ),
            ],
          ),
        ),
      );
    }

    return WalletSetupFlow(
      onWalletReady: (result) async {
        if (!mounted) return;
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => WalletHome(wallet: result.wallet)),
        );
      },
    );
  }
}
