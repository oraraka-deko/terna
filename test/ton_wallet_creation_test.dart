import 'package:flutter_test/flutter_test.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

void main() {
  test(
    'creates a 24-word BIP-39 TON wallet with a valid Ed25519 key',
    () async {
      final wallet = await Wallet.create(
        mnemonicProfile: MnemonicProfile.bip39TonEd25519,
        wordCount: 24,
      );

      expect(wallet.mnemonicWords, hasLength(24));
      expect(wallet.mnemonicProfile, MnemonicProfile.bip39TonEd25519);
      expect(wallet.tonDerived, isNotNull);
      expect(wallet.tonDerived!.publicKey.toBytes(), hasLength(32));
    },
  );
}
