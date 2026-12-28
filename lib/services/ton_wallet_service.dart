import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

class TonWalletService extends ChangeNotifier {
  TonWalletService({required Wallet wallet, bool testnet = false})
    : _wallet = wallet,
      _testnet = testnet {
    _client = createTonQuickClient(
      testnet ? TonNetworkConfig.testnet() : TonNetworkConfig.mainnet(),
    );
    _tonWallet = wallet.ton(_client);
    unawaited(refresh());
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(refresh());
    });
  }

  final Wallet _wallet;
  final bool _testnet;
  late final TonQuickClient _client;
  late final TonWallet _tonWallet;
  Timer? _ticker;
  bool _disposed = false;

  BigInt _balanceNanoton = BigInt.zero;
  bool _isLoading = false;
  bool _isSending = false;
  String? _syncError;
  String? _txError;
  String? _lastTransactionHash;
  DateTime? _lastUpdated;

  static final BigInt feeBufferNanoton = BigInt.from(50000000);

  Wallet get wallet => _wallet;
  TonWallet get tonWallet => _tonWallet;
  BigInt get balanceNanoton => _balanceNanoton;
  BigInt get maxSendableNanoton => _balanceNanoton > feeBufferNanoton
      ? _balanceNanoton - feeBufferNanoton
      : BigInt.zero;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  bool get testnet => _testnet;
  String? get error => _txError ?? _syncError;
  String? get lastTransactionHash => _lastTransactionHash;
  DateTime? get lastUpdated => _lastUpdated;

  String get address => _tonWallet.address
      .toFriendly(bounceable: true, testOnly: _testnet)
      .address;

  String get balanceTon => TonHelper.fromNanoGrams(_balanceNanoton);

  Future<void> refresh() async {
    if (_disposed || _isLoading) return;
    _isLoading = true;
    _syncError = null;
    _notifyIfAlive();
    try {
      final balance = await _tonWallet.getBalance();
      if (_disposed) return;
      _balanceNanoton = balance;
      _lastUpdated = DateTime.now();
    } catch (error) {
      if (!_disposed) _syncError = 'Could not update balance: $error';
    } finally {
      _isLoading = false;
      _notifyIfAlive();
    }
  }

  Future<String?> sendTon({
    required String recipient,
    required String amountTon,
    String? memo,
  }) async {
    if (_disposed || _isSending) return null;
    if (_tonWallet.isWatchOnly) {
      _txError = 'This wallet cannot sign TON transfers.';
      _notifyIfAlive();
      return null;
    }
    final amount = amountTon.trim();
    if (amount.isEmpty) {
      _txError = 'Enter an amount.';
      _notifyIfAlive();
      return null;
    }

    BigInt amountNanoton;
    try {
      amountNanoton = TonHelper.toNanoGrams(amount);
    } catch (_) {
      _txError = 'Enter a valid TON amount.';
      _notifyIfAlive();
      return null;
    }
    if (amountNanoton <= BigInt.zero) {
      _txError = 'Amount must be greater than zero.';
      _notifyIfAlive();
      return null;
    }
    if (amountNanoton > maxSendableNanoton) {
      _txError =
          'Insufficient TON balance after reserving network fees. '
          'Maximum sendable: ${TonHelper.fromNanoGrams(maxSendableNanoton)} TON.';
      _notifyIfAlive();
      return null;
    }

    _isSending = true;
    _txError = null;
    _notifyIfAlive();
    try {
      final hash = await _tonWallet.sendTon(
        recipient: recipient.trim(),
        amountNanoton: amountNanoton,
        memo: memo?.trim().isEmpty == true ? null : memo?.trim(),
      );
      if (_disposed) return hash;
      _lastTransactionHash = hash;
      _txError = null;
      await refresh();
      return hash;
    } catch (error) {
      if (!_disposed) _txError = 'Transfer failed: $error';
      _notifyIfAlive();
      return null;
    } finally {
      _isSending = false;
      _notifyIfAlive();
    }
  }

  void _notifyIfAlive() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    super.dispose();
  }
}
