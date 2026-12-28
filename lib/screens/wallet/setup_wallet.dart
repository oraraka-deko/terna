import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intro_slider/intro_slider.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import 'wallet_home.dart';

enum WalletSetupMode { create, importPhrase }

class WalletSetupResult {
  final Wallet wallet;
  final MnemonicProfile profile;
  final String vaultPin;

  const WalletSetupResult({
    required this.wallet,
    required this.profile,
    required this.vaultPin,
  });
}

class WalletSetupFlow extends StatefulWidget {
  final void Function(WalletSetupResult result)? onWalletReady;

  const WalletSetupFlow({super.key, this.onWalletReady});

  @override
  State<WalletSetupFlow> createState() => _WalletSetupFlowState();
}

class _WalletSetupFlowState extends State<WalletSetupFlow> {
  void Function(int index)? _goToTab;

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
  MnemonicProfile _selectedImportProfile = MnemonicProfile.bip39TonEd25519;
  List<MnemonicProfile> _detectedProfiles = const [];

  WalletSetupResult? _completed;

  @override
  void initState() {
    super.initState();
    _importControllers = List.generate(24, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final c in _verifyControllers.values) {
      c.dispose();
    }
    for (final c in _importControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _nav(int index) => _goToTab?.call(index);

  List<String> _normalizeWords(Iterable<String> raw) => raw
      .map((w) => w.trim().toLowerCase())
      .where((w) => w.isNotEmpty)
      .toList();

  Future<void> _prepareCreateWallet() async {
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      // TODO: Confirm exact generator method name in your ton_wallet_sdk facade
      // (e.g. Wallet.createMnemonic(wordCount: 24) or TonMnemonicGenerator).
      final created = await Wallet.create();
      final words = _normalizeWords(created.mnemonicWords);

      for (final c in _verifyControllers.values) {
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

      setState(() {
        _generatedWords = words;
        _verificationIndices = sorted;
      });
      _nav(3);
    } catch (e) {
      setState(() => _errorText = 'Failed to generate wallet: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _detectImportSchemes() {
    final words = _currentImportWords();
    if (words.length != 12 && words.length != 24) {
      setState(() {
        _detectedProfiles = const [];
        _errorText = 'Enter exactly 12 or 24 words.';
      });
      return;
    }

    // Replace with TonMnemonicSchemeDetector when exposed on your SDK facade.
    final candidates = <MnemonicProfile>[
      if (words.length == 12) MnemonicProfile.bip39TonEd25519,
      if (words.length == 24) MnemonicProfile.walletTgRotation,
      MnemonicProfile.tonNative,
    ];

    setState(() {
      _errorText = null;
      _detectedProfiles = candidates;
      _selectedImportProfile = candidates.first;
    });
  }

  List<String> _currentImportWords() =>
      _normalizeWords(_importControllers.take(_importWordCount).map((c) => c.text));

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
    _detectImportSchemes();
  }

  Future<void> _finalizeWallet({
    required List<String> words,
    required MnemonicProfile profile,
  }) async {
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      final Wallet wallet;
      if (profile == MnemonicProfile.walletTgRotation ||
          (words.length == 12 && profile == MnemonicProfile.bip39TonEd25519)) {
        // WalletTg path for Telegram-originated 12-word / 24-word rotation phrases.
        wallet = await Wallet.restoreWalletTg(mnemonicWords: words);
      } else {
        wallet = await Wallet.restore(
          mnemonicWords: words,
          mnemonicProfile: profile,
        );
      }

      // TODO: Persist encrypted seed/mnemonic + _vaultPin via your SecureStorage
      // layer before navigating; do not keep plaintext words in widget state.
      final result = WalletSetupResult(
        wallet: wallet,
        profile: profile,
        vaultPin: _vaultPin,
      );

      setState(() => _completed = result);
      widget.onWalletReady?.call(result);
      _nav(6);
    } catch (e) {
      setState(() => _errorText = 'Wallet restore failed: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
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
              const Text('Self-Custody Wallet Setup', style: TextStyle(fontSize: 24)),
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
              onPressed: () {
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
              onPressed: () {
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
              const Text('Create 4-digit lock PIN', style: TextStyle(fontSize: 22)),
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
              Text('Your ${_generatedWords.length}-word secret phrase',
                  style: const TextStyle(fontSize: 20)),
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
                  itemBuilder: (context, i) => Chip(
                    label: Text('${i + 1}. ${_generatedWords[i]}'),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _generatedWords.join(' ')));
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
        DefaultTabController(
          length: 2,
          initialIndex: _importWordCount == 24 ? 1 : 0,
          child: Column(
            children: [
              TabBar(
                onTap: (idx) => setState(() => _importWordCount = idx == 0 ? 12 : 24),
                tabs: const [Tab(text: '12 words'), Tab(text: '24 words')],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _seedInputFields(12),
                    _seedInputFields(24),
                  ],
                ),
              ),
              if (_detectedProfiles.length > 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DropdownButtonFormField<MnemonicProfile>(
                    value: _selectedImportProfile,
                    decoration: const InputDecoration(labelText: 'Derivation scheme'),
                    items: _detectedProfiles
                        .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedImportProfile = v);
                    },
                  ),
                ),
              if (_errorText != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(_errorText!, style: const TextStyle(color: Colors.red)),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: ElevatedButton(
                  onPressed: _isBusy
                      ? null
                      : () {
                          final words = _currentImportWords();
                          if (words.length != _importWordCount) {
                            setState(() => _errorText = 'Fill all $_importWordCount words.');
                            return;
                          }
                          _finalizeWallet(
                            words: words,
                            profile: _selectedImportProfile,
                          );
                        },
                  child: Text(_isBusy ? 'Importing...' : 'Continue'),
                ),
              ),
            ],
          ),
        ),
      ),

      // 5. Verification (create only)
      _tab(
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Text('Confirm your secret phrase', style: TextStyle(fontSize: 20)),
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
                              _verifyControllers[idx]!.text.trim().toLowerCase() ==
                              _generatedWords[idx],
                        );
                        if (!ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Incorrect words. Try again.')),
                          );
                          return;
                        }
                        _finalizeWallet(
                          words: _generatedWords,
                          profile: MnemonicProfile.tonNative,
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
              onPressed: _completed == null
                  ? null
                  : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => WalletHome()),
                      );
                    },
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
                if (_detectedProfiles.isNotEmpty) _detectImportSchemes();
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
      color: Colors.grey[100],
      width: double.infinity,
      height: double.infinity,
      child: SafeArea(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IntroSlider(
      listCustomTabs: _buildTabs(),
      refFuncGoToTab: (fn) => _goToTab = fn as void Function(int),
      isShowSkipBtn: false,
      isShowPrevBtn: false,
      isShowDoneBtn: false,
      isScrollable: false,
      onDonePress: () {},
    );
  }
}