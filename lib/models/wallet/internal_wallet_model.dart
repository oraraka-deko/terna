import 'dart:typed_data';

/// Supported networks / chains.
enum NetworkId {
  tonMainnet,
  tonTestnet,
  bitcoinMainnet,
  bitcoinTestnet,
  // Add tronMainnet / ethereumMainnet if you support multi-chain USDT.
}

/// Supported assets.
enum Asset {
  ton, // Note: TON rebranded/referred to as Gram in 2026 ecosystems; keep enum stable.
  usdt,
  btc,
  stars;

  String get symbol => switch (this) {
        Asset.ton => 'TON',
        Asset.usdt => 'USDT',
        Asset.btc => 'BTC',
        Asset.stars => 'STARS',
      };

  int get decimals => switch (this) {
        Asset.ton => 9,
        Asset.usdt => 6,
        Asset.btc => 8,
        Asset.stars => 0,
      };

  bool get isOnChain => this != Asset.stars;
}

enum SecretWordCount {
  words12(12, 128),
  words24(24, 256);

  final int words;
  final int entropyBits;
  const SecretWordCount(this.words, this.entropyBits);
}

enum WalletSourceType {
  generated,
  importedMnemonic,
  watchOnly,
}

enum AddressFormat {
  tonBounceable,
  tonNonBounceable,
  tonRaw,
  btcLegacyP2pkh,
  btcSegwitP2wpkh,
  btcTaprootP2tr,
}

enum TransactionType { deposit, withdrawal, swap, fee, starsPurchase }

enum TransactionStatus { pending, confirming, completed, failed, cancelled }

/// Public, non-secret derivation metadata for one chain account.
class DerivedAccount {
  final NetworkId network;
  final int accountIndex;
  final String derivationPath; // e.g. "m/44'/607'/0'" or "m/84'/0'/0'/0/0"
  final String address;
  final AddressFormat addressFormat;
  final String publicKeyHex;
  final String? chainCodeHex; // Optional for HD audit/xpub exports

  const DerivedAccount({
    required this.network,
    required this.accountIndex,
    required this.derivationPath,
    required this.address,
    required this.addressFormat,
    required this.publicKeyHex,
    this.chainCodeHex,
  });
}

/// Ephemeral/in-memory key material produced during create/import/unlock.
/// Zeroize or drop references after signing/persisting to secure storage.
class UnlockedKeyMaterial {
  final String walletId;
  final Uint8List bip39Seed; // 64-byte PBKDF2 seed (mnemonic + optional password)
  final Map<NetworkId, Uint8List> privateKeys; // Per-chain derived key bytes
  final DateTime unlockedAt;

  const UnlockedKeyMaterial({
    required this.walletId,
    required this.bip39Seed,
    required this.privateKeys,
    required this.unlockedAt,
  });
}

/// Metadata stored in app DB; raw mnemonic/seed stays in secure storage.
class WalletKeyringMeta {
  final String walletId;
  final WalletSourceType sourceType;
  final SecretWordCount? wordCount;
  final String mnemonicFingerprint; // SHA-256 prefix for duplicate detection
  final bool hasPassphrase;
  final String? keyStoreAlias; // Android Keystore / iOS Keychain / secure file ref
  final int schemaVersion;

  const WalletKeyringMeta({
    required this.walletId,
    required this.sourceType,
    this.wordCount,
    required this.mnemonicFingerprint,
    required this.hasPassphrase,
    this.keyStoreAlias,
    this.schemaVersion = 1,
  });
}

class AssetBalance {
  final Asset asset;
  final NetworkId? network;
  final BigInt available;
  final BigInt locked; // Pending outgoing tx / reserve
  final DateTime updatedAt;

  AssetBalance({
    required this.asset,
    this.network,
    required this.available,
    BigInt? locked,
    required this.updatedAt,
  }) : locked = locked ?? BigInt.zero;

  BigInt get total => available + locked;

  AssetBalance copyWith({
    BigInt? available,
    BigInt? locked,
    DateTime? updatedAt,
  }) {
    return AssetBalance(
      asset: asset,
      network: network,
      available: available ?? this.available,
      locked: locked ?? this.locked,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class WalletTransaction {
  final String id;
  final String walletId;
  final Asset asset;
  final NetworkId? network;
  final TransactionType type;
  final BigInt amountMinor; // Exact minor units
  final BigInt? feeMinor;
  final Asset? feeAsset;
  final TransactionStatus status;
  final DateTime timestamp;
  final int? confirmations;
  final int? requiredConfirmations;
  final String? txHash;
  final String? fromAddress;
  final String? toAddress;
  final String? memoOrComment;
  final String? note;

  const WalletTransaction({
    required this.id,
    required this.walletId,
    required this.asset,
    this.network,
    required this.type,
    required this.amountMinor,
    this.feeMinor,
    this.feeAsset,
    required this.status,
    required this.timestamp,
    this.confirmations,
    this.requiredConfirmations,
    this.txHash,
    this.fromAddress,
    this.toAddress,
    this.memoOrComment,
    this.note,
  });

  bool get isDeposit => type == TransactionType.deposit;
  bool get isWithdrawal => type == TransactionType.withdrawal;
}

/// Optional pricing/fee config for Stars; safe to leave disabled in skeleton.
class StarsPricingPolicy {
  final bool enabled;
  final double fragmentBaseGramPerStar; // e.g. 0.013 reference
  final double discountGramPerStar; // e.g. 0.002 offset
  final double serviceFeeRatio; // e.g. 0.05 for 5%
  final double? liveGramUsdPrice;

  const StarsPricingPolicy({
    this.enabled = false,
    this.fragmentBaseGramPerStar = 0.013,
    this.discountGramPerStar = 0.002,
    this.serviceFeeRatio = 0.05,
    this.liveGramUsdPrice,
  });

  /// Effective Gram per Star before/after service fee (clamped >= 0).
  double effectiveGramPerStar({bool includeFee = true}) {
    if (!enabled) return 0.0;
    final base = (fragmentBaseGramPerStar - discountGramPerStar).clamp(0.0, double.infinity);
    return includeFee ? base * (1.0 + serviceFeeRatio) : base;
  }

  double quoteGramForStars(int starsCount, {bool includeFee = true}) {
    if (!enabled || starsCount <= 0) return 0.0;
    return starsCount * effectiveGramPerStar(includeFee: includeFee);
  }
}

class CryptoWallet {
  final String walletId;
  final String label;
  final WalletKeyringMeta keyring;
  final Map<NetworkId, DerivedAccount> accounts;
  final Map<String, AssetBalance> balancesByKey; // key: "${network?.name ?? 'offchain'}:${asset.name}"
  final List<WalletTransaction> history;
  final DateTime createdAt;
  final DateTime? lastSyncedAt;
  final bool isBackedUp;

  CryptoWallet({
    required this.walletId,
    required this.label,
    required this.keyring,
    Map<NetworkId, DerivedAccount>? accounts,
    Map<String, AssetBalance>? balancesByKey,
    List<WalletTransaction>? history,
    required this.createdAt,
    this.lastSyncedAt,
    this.isBackedUp = false,
  })  : accounts = accounts ?? const {},
        balancesByKey = balancesByKey ?? const {},
        history = history ?? const [];

  static String balanceKey(Asset asset, NetworkId? network) =>
      '${network?.name ?? 'offchain'}:${asset.name}';

  BigInt availableOf(Asset asset, {NetworkId? network}) =>
      balancesByKey[balanceKey(asset, network)]?.available ?? BigInt.zero;

  String? addressFor(NetworkId network) => accounts[network]?.address;

  List<WalletTransaction> get deposits =>
      history.where((tx) => tx.isDeposit).toList();

  List<WalletTransaction> get withdrawals =>
      history.where((tx) => tx.isWithdrawal).toList();

  List<WalletTransaction> historyFor(Asset asset) =>
      history.where((tx) => tx.asset == asset).toList();

  CryptoWallet copyWith({
    String? label,
    WalletKeyringMeta? keyring,
    Map<NetworkId, DerivedAccount>? accounts,
    Map<String, AssetBalance>? balancesByKey,
    List<WalletTransaction>? history,
    DateTime? lastSyncedAt,
    bool? isBackedUp,
  }) {
    return CryptoWallet(
      walletId: walletId,
      label: label ?? this.label,
      keyring: keyring ?? this.keyring,
      accounts: accounts ?? Map.from(this.accounts),
      balancesByKey: balancesByKey ?? Map.from(this.balancesByKey),
      history: history ?? List.from(this.history),
      createdAt: createdAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      isBackedUp: isBackedUp ?? this.isBackedUp,
    );
  }
}

// /// Contract for generating, importing, deriving, and signing wallets.
// abstract interface class WalletKeyService {
//   Future<String> generateMnemonic(SecretWordCount count);
//   bool validateMnemonic(String mnemonic);

//   Future<UnlockedKeyMaterial> deriveFromMnemonic({
//     required String walletId,
//     required String mnemonic,
//     String passphrase = '',
//   });

//   Future> deriveAccounts(
//     UnlockedKeyMaterial keys, {
//     int accountIndex = 0,
//   });

//   Future<Uint8List> signPayload({
//     required UnlockedKeyMaterial keys,
//     required NetworkId network,
//     required Uint8List payload,
//   });
// }