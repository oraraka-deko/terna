import 'dart:math';
import 'dart:convert';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import '../../models/wallet/secure_vault_storage.dart';
import 'wallet_home.dart';

enum WalletSetupMode { create, importPhrase }

enum _MnemonicSelection { tonNative, bip39, bip39TonEd25519, walletTg }

class WalletSetupResult {
  final Wallet wallet;
  final MnemonicProfile profile;
  final String walletId;

  const WalletSetupResult({
    required this.wallet,
    required this.profile,
    required this.walletId,
  });
}

class WalletSetupFlow extends StatefulWidget {
  final void Function(WalletSetupResult result)? onWalletReady;

  const WalletSetupFlow({super.key, this.onWalletReady});

  @override
  State<WalletSetupFlow> createState() => _WalletSetupFlowState();
}

class _WalletSetupFlowState extends State<WalletSetupFlow>
    with SingleTickerProviderStateMixin {
  static const _tabCount = 7;

  final PageController _pageController = PageController();
  late final TabController _importTabController;
  late final VaultCipher _vaultCipher = const CryptographyVaultCipher();
  late final SecureVaultStorage _vaultStorage = createSecureVaultStorage();

  WalletSetupMode? _mode;
  String _vaultPin = '';
  bool _isBusy = false;
  String? _errorText;

  // Create flow state
  List<String> _generatedWords = [];
  List<int> _verificationIndices = [];
  final Map<int, TextEditingController> _verifyControllers = {};

  // Import flow state
  int _importWordCount = 12;
  late List<TextEditingController> _importControllers;
  _MnemonicSelection _selectedImportScheme = _MnemonicSelection.bip39TonEd25519;
  List<_MnemonicSelection> _detectedSchemes = const [];

  WalletSetupResult? _completed;

  @override
  void initState() {
    super.initState();
    _importTabController = TabController(length: 2, vsync: this);
    _importControllers = List.generate(24, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final c in _verifyControllers.values) {
      c.clear();
      c.dispose();
    }
    for (final c in _importControllers) {
      c.clear();
      c.dispose();
    }
    _pageController.dispose();
    _importTabController.dispose();
    super.dispose();
  }

  void _nav(int index) {
    if (index < 0 || index >= _tabCount || !_pageController.hasClients) return;
    _pageController.jumpToPage(index);
  }

  List<String> _normalizeWords(Iterable<String> raw) => raw
      .map((w) => w.trim().toLowerCase())
      .where((w) => w.isNotEmpty)
      .toList();

  String _selectionLabel(_MnemonicSelection selection) {
    switch (selection) {
      case _MnemonicSelection.tonNative:
        return 'TON-native';
      case _MnemonicSelection.bip39:
        return 'BIP-39 multichain';
      case _MnemonicSelection.bip39TonEd25519:
        return 'BIP-39 TON';
      case _MnemonicSelection.walletTg:
        return 'WalletTg';
    }
  }

  Future<void> _prepareCreateWallet() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      final created = await Wallet.create(
        mnemonicProfile: MnemonicProfile.bip39TonEd25519,
        wordCount: 24,
      );
      final words = _normalizeWords(created.mnemonicWords);
      if (created.mnemonicProfile != MnemonicProfile.bip39TonEd25519 ||
          words.length != 24) {
        throw StateError('Wallet creation returned invalid mnemonic data.');
      }

      for (final c in _verifyControllers.values) {
        c.clear();
        c.dispose();
      }
      _verifyControllers.clear();

      final rng = Random.secure();
      final indices = <int>{};
      while (indices.length < 3 && indices.length < words.length) {
        indices.add(rng.nextInt(words.length));
      }
      final sorted = indices.toList()..sort();
      for (final idx in sorted) {
        _verifyControllers[idx] = TextEditingController();
      }

      if (!mounted) return;
      setState(() {
        _generatedWords = words;
        _verificationIndices = sorted;
      });
      _nav(3);
    } catch (e, st) {
      debugPrint('Wallet creation failed: $e\n$st');
      if (mounted) setState(() => _errorText = 'Failed to generate wallet: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _detectImportSchemes() {
    final words = _currentImportWords();
    if (words.length != 12 && words.length != 24) {
      setState(() {
        _detectedSchemes = const [];
        _errorText = 'Enter exactly 12 or 24 words.';
      });
      return;
    }

    final detected = const TonMnemonicSchemeDetector().detect(words);
    final candidates = <_MnemonicSelection>{};
    for (final scheme in detected) {
      switch (scheme) {
        case TonMnemonicScheme.tonNative:
          candidates.add(_MnemonicSelection.tonNative);
          break;
        case TonMnemonicScheme.bip39Multichain:
          candidates.add(_MnemonicSelection.bip39TonEd25519);
          candidates.add(_MnemonicSelection.bip39);
          break;
        case TonMnemonicScheme.walletTgRotation:
          candidates.add(_MnemonicSelection.walletTg);
          break;
      }
    }
    if (words.length == 12 &&
        detected.contains(TonMnemonicScheme.bip39Multichain)) {
      candidates.add(_MnemonicSelection.walletTg);
    }

    setState(() {
      _detectedSchemes = candidates.toList();
      if (candidates.isEmpty) {
        _errorText = 'The phrase does not match a supported mnemonic scheme.';
      } else {
        _errorText = null;
        _selectedImportScheme = candidates.first;
      }
    });
  }

  List<String> _currentImportWords() => _normalizeWords(
    _importControllers.take(_importWordCount).map((c) => c.text),
  );

  Future<void> _pasteIntoImportFields() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    final tokens = _normalizeWords(text.split(RegExp(r'[\s,]+')));
    if (tokens.length != 12 && tokens.length != 24) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Clipboard must contain 12 or 24 words.')),
      );
      return;
    }
    setState(() {
      _importWordCount = tokens.length;
      for (var i = 0; i < 24; i++) {
        _importControllers[i].text = i < tokens.length ? tokens[i] : '';
      }
    });
    _importTabController.index = tokens.length == 24 ? 1 : 0;
    _detectImportSchemes();
  }

  Future<void> _finalizeWallet({
    required List<String> words,
    required _MnemonicSelection selection,
  }) async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      words = _normalizeWords(words);
      final Wallet wallet;
      switch (selection) {
        case _MnemonicSelection.walletTg:
          wallet = await Wallet.restoreWalletTg(mnemonicWords: words);
          break;
        case _MnemonicSelection.tonNative:
          wallet = await Wallet.restore(
            mnemonicWords: words,
            mnemonicProfile: MnemonicProfile.tonNative,
          );
          break;
        case _MnemonicSelection.bip39:
          wallet = await Wallet.restore(
            mnemonicWords: words,
            mnemonicProfile: MnemonicProfile.bip39,
          );
          break;
        case _MnemonicSelection.bip39TonEd25519:
          wallet = await Wallet.restore(
            mnemonicWords: words,
            mnemonicProfile: MnemonicProfile.bip39TonEd25519,
          );
          break;
      }
      if (wallet.mnemonicWords.isEmpty ||
          !listEquals(_normalizeWords(wallet.mnemonicWords), words) ||
          wallet.mnemonicProfile.name.isEmpty) {
        throw StateError('Wallet restore returned invalid mnemonic data.');
      }

      final random = Random.secure();
      final walletId =
          'wallet-${List.generate(16, (_) => random.nextInt(256)).map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
      final aad = <String, String>{
        'walletId': walletId,
        'mnemonicProfile': wallet.mnemonicProfile.name,
        'format': 'terna-mnemonic-v1',
        'walletKind': selection == _MnemonicSelection.walletTg
            ? 'walletTg'
            : 'walletRestore',
      };
      final blob = await _vaultCipher.encrypt(
        plaintext: Uint8List.fromList(utf8.encode(words.join(' '))),
        secret: _vaultPin,
        aad: aad,
      );
      await _vaultStorage.writeBlob(walletId, blob);
      final storedBlob = await _vaultStorage.readBlob(walletId);
      if (storedBlob == null || storedBlob.aadJson != _canonicalAad(aad)) {
        throw StateError('The encrypted wallet was not persisted correctly.');
      }

      final result = WalletSetupResult(
        wallet: wallet,
        profile: wallet.mnemonicProfile,
        walletId: walletId,
      );

      _vaultPin = '';
      _generatedWords = [];
      for (final controller in _verifyControllers.values) {
        controller.clear();
      }
      for (final c in _importControllers) {
        c.clear();
      }
      if (!mounted) return;
      setState(() => _completed = result);
      widget.onWalletReady?.call(result);
      _nav(6);
    } catch (e, st) {
      debugPrint('Wallet restore or vault persistence failed: $e\n$st');
      if (mounted) setState(() => _errorText = 'Wallet restore failed: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  String _canonicalAad(Map<String, String> aad) {
    final keys = aad.keys.toList()..sort();
    return jsonEncode({for (final key in keys) key: aad[key]!});
  }

  Future<void> _openCompletedWallet() async {
    final completed = _completed;
    if (completed == null || _isBusy) return;
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      final blob = await _vaultStorage.readBlob(completed.walletId);
      if (blob == null || !_aadMatchesResult(blob, completed)) {
        throw StateError('The saved wallet could not be verified.');
      }
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => WalletHome(wallet: completed.wallet)),
      );
    } catch (e, st) {
      debugPrint('Could not open persisted wallet: $e\n$st');
      if (mounted) setState(() => _errorText = 'Could not open wallet: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  bool _aadMatchesResult(EncryptedVaultBlob blob, WalletSetupResult result) {
    try {
      final aad = jsonDecode(blob.aadJson);
      return aad is Map &&
          blob.aadJson ==
              _canonicalAad({
                'walletId': result.walletId,
                'mnemonicProfile': result.profile.name,
                'format': 'terna-mnemonic-v1',
                'walletKind': result.wallet.walletTg == null
                    ? 'walletRestore'
                    : 'walletTg',
              });
    } on FormatException {
      return false;
    }
  }

  List<Widget> _buildTabs() {
    return [
      // 0. Explain
      _tab(
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Self-Custody Wallet Setup',
                style: TextStyle(fontSize: 24),
              ),
              const SizedBox(height: 12),
              const Text(
                'Supports TON/Gram, WalletTg (Telegram 12/24-word phrases), and multichain accounts.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => _nav(1),
                child: const Text('Get started'),
              ),
            ],
          ),
        ),
      ),

      // 1. Create or Import
      _tab(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: _isBusy
                  ? null
                  : () {
                      setState(() {
                        _mode = WalletSetupMode.create;
                        _errorText = null;
                      });
                      _nav(2);
                    },
              child: const Text('Create new wallet'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isBusy
                  ? null
                  : () {
                      setState(() {
                        _mode = WalletSetupMode.importPhrase;
                        _errorText = null;
                      });
                      _nav(2);
                    },
              child: const Text('Import wallet using 12/24 secret key'),
            ),
          ],
        ),
      ),

      // 2. Local 4-digit vault PIN
      _tab(
        Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Create 4-digit lock PIN',
                style: TextStyle(fontSize: 22),
              ),
              const SizedBox(height: 24),
              TextField(
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'PIN (local unlock)',
                  counterText: '',
                ),
                onChanged: (v) => _vaultPin = v,
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Text(_errorText!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isBusy
                    ? null
                    : () {
                        if (_vaultPin.length != 4) {
                          setState(() => _errorText = 'Enter a 4-digit PIN.');
                          return;
                        }
                        if (_mode == WalletSetupMode.create) {
                          _prepareCreateWallet();
                        } else {
                          _nav(4);
                        }
                      },
                child: Text(_isBusy ? 'Working...' : 'Continue'),
              ),
            ],
          ),
        ),
      ),

      // 3. Create new -> show generated words + copy
      _tab(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                'Your ${_generatedWords.length}-word secret phrase',
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 2.5,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: _generatedWords.length,
                  itemBuilder: (context, i) =>
                      Chip(label: Text('${i + 1}. ${_generatedWords[i]}')),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(text: _generatedWords.join(' ')),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied to clipboard')),
                  );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => _nav(5),
                child: const Text('I have saved it'),
              ),
            ],
          ),
        ),
      ),

      // 4. Import -> 12/24 tabs + scheme selection
      _tab(
        Column(
          children: [
            TabBar(
              controller: _importTabController,
              onTap: (idx) =>
                  setState(() => _importWordCount = idx == 0 ? 12 : 24),
              tabs: const [
                Tab(text: '12 words'),
                Tab(text: '24 words'),
              ],
            ),
            Expanded(
              child: TabBarView(
                key: const PageStorageKey<String>('wallet-import-words'),
                controller: _importTabController,
                children: [_seedInputFields(12), _seedInputFields(24)],
              ),
            ),
            if (_detectedSchemes.length > 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DropdownButtonFormField<_MnemonicSelection>(
                  initialValue: _selectedImportScheme,
                  decoration: const InputDecoration(
                    labelText: 'Derivation scheme',
                  ),
                  items: _detectedSchemes
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text(_selectionLabel(p)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedImportScheme = v);
                  },
                ),
              ),
            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  _errorText!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: ElevatedButton(
                onPressed: _isBusy
                    ? null
                    : () {
                        final words = _currentImportWords();
                        if (words.length != _importWordCount) {
                          setState(
                            () => _errorText =
                                'Fill all $_importWordCount words.',
                          );
                          return;
                        }
                        _detectImportSchemes();
                        if (_detectedSchemes.isEmpty) {
                          return;
                        }
                        _finalizeWallet(
                          words: words,
                          selection: _selectedImportScheme,
                        );
                      },
                child: Text(_isBusy ? 'Importing...' : 'Continue'),
              ),
            ),
          ],
        ),
      ),

      // 5. Verification (create only)
      _tab(
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Text(
                'Confirm your secret phrase',
                style: TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 16),
              ..._verificationIndices.map(
                (idx) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: TextField(
                    controller: _verifyControllers[idx],
                    decoration: InputDecoration(
                      labelText: 'Word #${idx + 1}',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ),
              if (_errorText != null)
                Text(_errorText!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isBusy
                    ? null
                    : () {
                        final ok = _verificationIndices.every(
                          (idx) =>
                              _verifyControllers[idx]!.text
                                  .trim()
                                  .toLowerCase() ==
                              _generatedWords[idx],
                        );
                        if (!ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Incorrect words. Try again.'),
                            ),
                          );
                          return;
                        }
                        _finalizeWallet(
                          words: _generatedWords,
                          selection: _MnemonicSelection.bip39TonEd25519,
                        );
                      },
                child: Text(_isBusy ? 'Verifying...' : 'Verify'),
              ),
            ],
          ),
        ),
      ),

      // 6. Setup done
      _tab(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Wallet ready', style: TextStyle(fontSize: 28)),
            if (_completed != null) ...[
              const SizedBox(height: 8),
              Text('Scheme: ${_completed!.profile.name}'),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _completed == null || _isBusy
                  ? null
                  : _openCompletedWallet,
              child: const Text('Open wallet'),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _seedInputFields(int count) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            ElevatedButton(
              onPressed: _pasteIntoImportFields,
              child: const Text('Paste'),
            ),
            const SizedBox(width: 12),
            TextButton(
              onPressed: _detectImportSchemes,
              child: const Text('Detect scheme'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...List.generate(
          count,
          (i) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: TextField(
              controller: _importControllers[i],
              onChanged: (_) {
                if (_detectedSchemes.isNotEmpty) _detectImportSchemes();
              },
              decoration: InputDecoration(
                labelText: 'Word ${i + 1}',
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tab(Widget child) {
    return Container(
      color: const Color.fromARGB(255, 20, 68, 129),
      width: double.infinity,
      height: double.infinity,
      child: SafeArea(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: _pageController,
      physics: const NeverScrollableScrollPhysics(),
      children: _buildTabs(),
    );
  }
}
