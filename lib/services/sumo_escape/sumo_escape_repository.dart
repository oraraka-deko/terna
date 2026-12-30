import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:terna/core/network/api_client.dart';
import 'package:terna/core/network/network_log.dart';
import 'package:terna/models/sumo_escape/sumo_escape_models.dart';

abstract class SumoEscapeRepository {
  Future<({String roundId, String serverSeed, String serverSeedHash})>
      startRound();

  Future<void> saveProof(SumoRoundProof proof);

  Future<List<SumoRoundProof>> loadHistory();
}

class LocalSumoEscapeRepository implements SumoEscapeRepository {
  final List<SumoRoundProof> _history = [];
  int _counter = 7000;

  @override
  Future<({String roundId, String serverSeed, String serverSeedHash})>
      startRound() async {
    _counter++;
    final seed =
        'sumo_local_${_counter}_${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(1 << 32)}';
    final hash = sha256.convert(utf8.encode(seed)).toString();
    return (
      roundId: 'sumo-$_counter',
      serverSeed: seed,
      serverSeedHash: hash,
    );
  }

  @override
  Future<void> saveProof(SumoRoundProof proof) async {
    _history.insert(0, proof);
    if (_history.length > 40) _history.removeLast();
  }

  @override
  Future<List<SumoRoundProof>> loadHistory() async => List.of(_history);
}

class RemoteSumoEscapeRepository implements SumoEscapeRepository {
  final ApiClient _api;
  final LocalSumoEscapeRepository _local;

  RemoteSumoEscapeRepository({
    ApiClient? api,
    LocalSumoEscapeRepository? local,
  })  : _api = api ?? ApiClient(),
        _local = local ?? LocalSumoEscapeRepository();

  @override
  Future<({String roundId, String serverSeed, String serverSeedHash})>
      startRound() async {
    try {
      final res = await _api
          .post('/api/sumo-escape/start', body: {'mode': 'local-fallback'})
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return (
          roundId: data['roundId'] as String,
          serverSeed: data['serverSeed'] as String,
          serverSeedHash: data['serverSeedHash'] as String,
        );
      }
    } catch (e) {
      NetworkLog.write('SumoEscapeRepo', 'Remote start failed, local fallback: $e');
    }
    return _local.startRound();
  }

  @override
  Future<void> saveProof(SumoRoundProof proof) async {
    try {
      await _api
          .post('/api/sumo-escape/proof', body: proof.toJson())
          .timeout(const Duration(seconds: 4));
    } catch (e) {
      NetworkLog.write('SumoEscapeRepo', 'Remote proof save failed: $e');
    }
    await _local.saveProof(proof);
  }

  @override
  Future<List<SumoRoundProof>> loadHistory() => _local.loadHistory();
}

String hashSumoProof(Map<String, dynamic> canonical) {
  return sha256.convert(utf8.encode(jsonEncode(canonical))).toString();
}
