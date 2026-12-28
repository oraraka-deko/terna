import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:terna/models/wallet/secure_vault_storage.dart';

void main() {
  test('vault storage lock serializes concurrent mutations', () async {
    final lock = VaultStorageLock();
    var value = 0;
    await Future.wait(
      List.generate(
        8,
        (_) => lock.synchronized(() async {
          final previous = value;
          await Future<void>.delayed(Duration.zero);
          value = previous + 1;
        }),
      ),
    );

    expect(value, 8);
  });

  test('vault cipher round-trips and rejects a wrong PIN', () async {
    const cipher = CryptographyVaultCipher();
    const aad = <String, String>{
      'walletId': 'test-wallet',
      'mnemonicProfile': 'bip39TonEd25519',
    };
    final plaintext = Uint8List.fromList(utf8.encode('alpha beta gamma'));

    final blob = await cipher.encrypt(
      plaintext: plaintext,
      secret: '1234',
      aad: aad,
    );

    final recovered = await cipher.decrypt(
      blob: blob,
      secret: '1234',
      expectedAad: aad,
    );
    expect(recovered, plaintext);

    await expectLater(
      cipher.decrypt(blob: blob, secret: '9999', expectedAad: aad),
      throwsA(isA<Exception>()),
    );

    await expectLater(
      cipher.decrypt(
        blob: blob,
        secret: '1234',
        expectedAad: const {
          'walletId': 'another-wallet',
          'mnemonicProfile': 'bip39TonEd25519',
        },
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
