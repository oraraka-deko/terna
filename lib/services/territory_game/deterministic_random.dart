import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Pure integer 64-bit/32-bit deterministic PRNG using PCG32 (PCG-XSH-RR)
/// Operating with integer bit shifts (`>>>` and `& 0xFFFFFFFF`).
/// Guarantees bit-for-bit identical pseudo-random streams across all platforms
/// (Web, iOS, Android, macOS, Windows, Linux).
class DeterministicRandom {
  static final BigInt _multiplier = BigInt.parse(
    '6364136223846793005',
  ); // 0x5851F42D4C957F2D
  static final BigInt _mask64 = BigInt.parse(
    '18446744073709551615',
  ); // 0xFFFFFFFFFFFFFFFF
  static final BigInt _defaultInc = BigInt.parse(
    '1442695040888963407',
  ); // 0x14057B7EF767814F

  BigInt _state = BigInt.zero;
  BigInt _inc = _defaultInc;

  DeterministicRandom(dynamic seed) {
    if (seed is int) {
      _initFromInt(seed);
    } else if (seed is String) {
      _initFromString(seed);
    } else {
      _initFromString(seed?.toString() ?? '0');
    }
  }

  DeterministicRandom.fromSeed(int seed) {
    _initFromInt(seed);
  }

  DeterministicRandom.fromString(String seed) {
    _initFromString(seed);
  }

  void _initFromInt(int seed) {
    final seedBig = BigInt.from(seed.abs());
    final state = _splitMix64(seedBig);
    final seq = _splitMix64(state);
    _seed(state, seq);
  }

  void _initFromString(String seed) {
    final (state, seq) = seedFromSha256(seed);
    _seed(state, seq);
  }

  void _seed(BigInt initState, BigInt initSeq) {
    _state = BigInt.zero;
    _inc = ((initSeq << 1) | BigInt.one) & _mask64;
    nextUint32();
    _state = (_state + initState) & _mask64;
    nextUint32();
  }

  static BigInt _splitMix64(BigInt x) {
    var z = (x + BigInt.parse('11400714819323198485')) & _mask64;
    z = ((z ^ (z >> 30)) * BigInt.parse('13787848793156544579')) & _mask64;
    z = ((z ^ (z >> 27)) * BigInt.parse('10723151780598845931')) & _mask64;
    return (z ^ (z >> 31)) & _mask64;
  }

  /// Fowler-Noll-Vo 64-bit integer hash
  static BigInt fnv1a64(String input) {
    var hash = BigInt.parse('14695981039346656037');
    final fnvPrime = BigInt.parse('1099511628211');
    for (final byte in utf8.encode(input)) {
      hash = ((hash ^ BigInt.from(byte)) * fnvPrime) & _mask64;
    }
    return hash;
  }

  /// Extracts two 64-bit integer words from SHA-256 digest
  static (BigInt, BigInt) seedFromSha256(String input) {
    final digest = sha256.convert(utf8.encode(input));
    final bytes = digest.bytes;
    var state = BigInt.zero;
    var seq = BigInt.zero;
    for (int i = 0; i < 8; i++) {
      state = (state << 8) | BigInt.from(bytes[i]);
      seq = (seq << 8) | BigInt.from(bytes[i + 8]);
    }
    return (state, seq);
  }

  /// Generates next unsigned 32-bit integer in range [0, 0xFFFFFFFF]
  int nextUint32() {
    final oldState = _state;
    _state = (_state * _multiplier + _inc) & _mask64;
    final xorShifted =
        (((oldState >> 18) ^ oldState) >> 27).toInt() & 0xFFFFFFFF;
    final rot = (oldState >> 59).toInt() & 31;
    final unsigned = xorShifted & 0xFFFFFFFF;
    final right = unsigned >> rot;
    final left = (unsigned << ((32 - rot) & 31)) & 0xFFFFFFFF;
    return (right | left) & 0xFFFFFFFF;
  }

  /// Maps uniformly to [0.0, 1.0) with fixed integer division
  double nextDouble() {
    return nextUint32() / 4294967296.0;
  }

  /// Generates uniform integer in [0, max) with rejection sampling to eliminate modulo bias
  int nextInt(int max) {
    if (max <= 0) {
      throw ArgumentError.value(max, 'max', 'Must be positive');
    }
    if (max == 1) return 0;
    final limit = 4294967296 - (4294967296 % max);
    while (true) {
      final r = nextUint32();
      if (r < limit) {
        return r % max;
      }
    }
  }

  /// Maps uniformly to [min, max)
  double nextDoubleRange(double min, double max) {
    return min + nextDouble() * (max - min);
  }
}
