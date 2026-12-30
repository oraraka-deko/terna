import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// HMAC-SHA256 cursor RNG. Each 32-byte block is
/// HMAC(serverSeed, "$clientSeed:$nonce:$cursor").
class ProvablyFairRng {
  final String serverSeed;
  final String clientSeed;
  final int nonce;

  int _cursor = 0;
  Uint8List _block = Uint8List(0);
  int _offset = 0;

  ProvablyFairRng({
    required this.serverSeed,
    required this.clientSeed,
    required this.nonce,
  });

  String get serverSeedHash =>
      sha256.convert(utf8.encode(serverSeed)).toString();

  void _ensureBytes(int count) {
    if (_offset + count <= _block.length) return;
    final message = utf8.encode('$clientSeed:$nonce:$_cursor');
    final digest = Hmac(sha256, utf8.encode(serverSeed)).convert(message);
    _block = Uint8List.fromList(digest.bytes);
    _offset = 0;
    _cursor++;
  }

  int nextUint32() {
    _ensureBytes(4);
    final value = (_block[_offset] << 24) |
        (_block[_offset + 1] << 16) |
        (_block[_offset + 2] << 8) |
        _block[_offset + 3];
    _offset += 4;
    return value & 0xFFFFFFFF;
  }

  /// Uniform float in [0, 1).
  double nextFloat() => nextUint32() / 4294967296.0;

  int nextInt(int max) {
    if (max <= 0) {
      throw ArgumentError.value(max, 'max', 'must be > 0');
    }
    final limit = 4294967296 - (4294967296 % max);
    while (true) {
      final v = nextUint32();
      if (v < limit) return v % max;
    }
  }

  T pickWeighted<T>(List<T> items, List<int> weights) {
    final total = weights.fold<int>(0, (a, b) => a + b);
    if (total <= 0) {
      throw StateError('Weighted pick requires a positive total weight');
    }
    var roll = nextInt(total);
    for (var i = 0; i < items.length; i++) {
      roll -= weights[i];
      if (roll < 0) return items[i];
    }
    return items.last;
  }

  static String randomSeed([int bytes = 16]) {
    final rng = Random.secure();
    final data = List<int>.generate(bytes, (_) => rng.nextInt(256));
    return data.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
