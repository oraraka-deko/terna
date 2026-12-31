import 'package:terna/core/game_ui_config.dart';

enum GiftfallSymbolKind { regular, scatter, multiplier }

enum GiftfallVolatility { low, medium, high, extreme }

enum GiftfallSpinMode { normal, bonusBoost, buyBonus, freeSpin }

enum GiftfallSpeed { normal, fast, turbo }

extension GiftfallSpeedScale on GiftfallSpeed {
  double get durationScale => switch (this) {
        GiftfallSpeed.normal => 1.0,
        GiftfallSpeed.fast => 0.55,
        GiftfallSpeed.turbo => 0.25,
      };

  GiftfallSpeed get next => switch (this) {
        GiftfallSpeed.normal => GiftfallSpeed.fast,
        GiftfallSpeed.fast => GiftfallSpeed.turbo,
        GiftfallSpeed.turbo => GiftfallSpeed.normal,
      };

  String get label => switch (this) {
        GiftfallSpeed.normal => 'Normal',
        GiftfallSpeed.fast => 'Fast',
        GiftfallSpeed.turbo => 'Turbo',
      };
}

enum GiftfallAnimCue {
  idle,
  dropOut,
  dropIn,
  highlight,
  explode,
  collapse,
  scatterPulse,
  multiplierFly,
}

class GiftfallPayTable {
  final Map<int, double> pays;
  const GiftfallPayTable(this.pays);

  double payoutForCount(int count) {
    if (pays.isEmpty) return 0;
    final keys = pays.keys.toList()..sort();
    double result = 0;
    for (final k in keys) {
      if (count >= k) result = pays[k]!;
    }
    return result;
  }
}

class GiftfallSymbolDef {
  final String id;
  final String name;
  final String giftId;
  final String assetPath;
  final GiftfallSymbolKind kind;
  final String tier;
  final int weight;
  final int freeSpinWeight;
  final GiftfallPayTable pay;

  const GiftfallSymbolDef({
    required this.id,
    required this.name,
    required this.giftId,
    required this.assetPath,
    required this.kind,
    required this.tier,
    required this.weight,
    this.freeSpinWeight = 0,
    required this.pay,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'giftId': giftId,
        'assetPath': assetPath,
        'kind': kind.name,
        'tier': tier,
        'weight': weight,
        if (freeSpinWeight != 0) 'freeSpinWeight': freeSpinWeight,
        'pay': {
          for (final e in pay.pays.entries) e.key.toString(): e.value,
        },
      };

  factory GiftfallSymbolDef.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String? ?? 'regular';
    final kind = switch (kindName) {
      'scatter' => GiftfallSymbolKind.scatter,
      'multiplier' => GiftfallSymbolKind.multiplier,
      _ => GiftfallSymbolKind.regular,
    };
    final rawPay = (json['pay'] as Map?) ?? {};
    final pays = <int, double>{};
    rawPay.forEach((k, v) {
      pays[int.parse(k.toString())] = (v as num).toDouble();
    });
    return GiftfallSymbolDef(
      id: json['id'] as String,
      name: json['name'] as String,
      giftId: json['giftId'] as String,
      assetPath: json['assetPath'] as String,
      kind: kind,
      tier: json['tier'] as String? ?? 'low',
      weight: (json['weight'] as num?)?.toInt() ?? 1,
      freeSpinWeight: (json['freeSpinWeight'] as num?)?.toInt() ?? 0,
      pay: GiftfallPayTable(pays),
    );
  }
}

class GiftfallMultiplierValue {
  final int value;
  final int weight;
  const GiftfallMultiplierValue({required this.value, required this.weight});

  factory GiftfallMultiplierValue.fromJson(Map<String, dynamic> json) {
    return GiftfallMultiplierValue(
      value: (json['value'] as num).toInt(),
      weight: (json['weight'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'value': value,
        'weight': weight,
      };
}

class GiftfallConfig {
  final int cols;
  final int rows;
  final int minMatch;
  final int scatterTrigger;
  final Map<int, int> freeSpinsAwarded;
  final int retriggerMinScatters;
  final int retriggerExtraSpins;
  final double buyBonusCostMultiplier;
  final double bonusBoostCostMultiplier;
  final double bonusBoostScatterWeightMultiplier;
  final double refillClusterBoost;
  final List<int> betOptionsStars;
  final List<double> betOptionsGram;
  final List<GiftfallSymbolDef> symbols;
  final List<GiftfallMultiplierValue> multiplierValues;
  final Map<String, Map<String, double>> volatilityWeightScale;

  const GiftfallConfig({
    required this.cols,
    required this.rows,
    required this.minMatch,
    required this.scatterTrigger,
    required this.freeSpinsAwarded,
    required this.retriggerMinScatters,
    required this.retriggerExtraSpins,
    required this.buyBonusCostMultiplier,
    required this.bonusBoostCostMultiplier,
    required this.bonusBoostScatterWeightMultiplier,
    required this.refillClusterBoost,
    required this.betOptionsStars,
    required this.betOptionsGram,
    required this.symbols,
    required this.multiplierValues,
    required this.volatilityWeightScale,
  });

  int get cellCount => cols * rows;

  GiftfallSymbolDef symbolById(String id) =>
      symbols.firstWhere((s) => s.id == id);

  GiftfallSymbolDef get scatter =>
      symbols.firstWhere((s) => s.kind == GiftfallSymbolKind.scatter);

  GiftfallSymbolDef get multiplier =>
      symbols.firstWhere((s) => s.kind == GiftfallSymbolKind.multiplier);

  factory GiftfallConfig.fromJson(Map<String, dynamic> json) {
    final grid = json['grid'] as Map<String, dynamic>? ?? {};
    final awardedRaw = json['freeSpinsAwarded'] as Map? ?? {};
    final awarded = <int, int>{};
    awardedRaw.forEach((k, v) {
      awarded[int.parse(k.toString())] = (v as num).toInt();
    });
    final retrigger = json['freeSpinRetrigger'] as Map? ?? {};
    final volRaw = json['volatilityWeightScale'] as Map? ?? {};
    final vol = <String, Map<String, double>>{};
    volRaw.forEach((k, v) {
      final inner = <String, double>{};
      (v as Map).forEach((ik, iv) {
        inner[ik.toString()] = (iv as num).toDouble();
      });
      vol[k.toString()] = inner;
    });

    return GiftfallConfig(
      cols: (grid['cols'] as num?)?.toInt() ?? 6,
      rows: (grid['rows'] as num?)?.toInt() ?? 5,
      minMatch: (json['minMatch'] as num?)?.toInt() ?? 8,
      scatterTrigger: (json['scatterTrigger'] as num?)?.toInt() ?? 4,
      freeSpinsAwarded: awarded.isEmpty ? {4: 10, 5: 12, 6: 15} : awarded,
      retriggerMinScatters: (retrigger['minScatters'] as num?)?.toInt() ?? 3,
      retriggerExtraSpins: (retrigger['extraSpins'] as num?)?.toInt() ?? 5,
      buyBonusCostMultiplier:
          (json['buyBonusCostMultiplier'] as num?)?.toDouble() ?? 100,
      bonusBoostCostMultiplier:
          (json['bonusBoostCostMultiplier'] as num?)?.toDouble() ?? 1.25,
      bonusBoostScatterWeightMultiplier:
          (json['bonusBoostScatterWeightMultiplier'] as num?)?.toDouble() ?? 2.0,
      refillClusterBoost:
          (json['refillClusterBoost'] as num?)?.toDouble() ?? 1.45,
      betOptionsStars: ((json['betOptionsStars'] as List?) ?? [1, 2, 5, 10])
          .map((e) => (e as num).toInt())
          .toList(),
      betOptionsGram: ((json['betOptionsGram'] as List?) ?? [0.1, 0.2, 0.5, 1])
          .map((e) => (e as num).toDouble())
          .toList(),
      symbols: ((json['symbols'] as List?) ?? [])
          .map((e) => GiftfallSymbolDef.fromJson(e as Map<String, dynamic>))
          .toList(),
      multiplierValues: ((json['multiplierValues'] as List?) ?? [])
          .map(
            (e) => GiftfallMultiplierValue.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      volatilityWeightScale: vol,
    );
  }

  GiftfallConfig copyWith({
    int? cols,
    int? rows,
    int? minMatch,
    int? scatterTrigger,
    Map<int, int>? freeSpinsAwarded,
    int? retriggerMinScatters,
    int? retriggerExtraSpins,
    double? buyBonusCostMultiplier,
    double? bonusBoostCostMultiplier,
    double? bonusBoostScatterWeightMultiplier,
    double? refillClusterBoost,
    List<int>? betOptionsStars,
    List<double>? betOptionsGram,
    List<GiftfallSymbolDef>? symbols,
    List<GiftfallMultiplierValue>? multiplierValues,
    Map<String, Map<String, double>>? volatilityWeightScale,
  }) {
    return GiftfallConfig(
      cols: cols ?? this.cols,
      rows: rows ?? this.rows,
      minMatch: minMatch ?? this.minMatch,
      scatterTrigger: scatterTrigger ?? this.scatterTrigger,
      freeSpinsAwarded: freeSpinsAwarded ?? this.freeSpinsAwarded,
      retriggerMinScatters: retriggerMinScatters ?? this.retriggerMinScatters,
      retriggerExtraSpins: retriggerExtraSpins ?? this.retriggerExtraSpins,
      buyBonusCostMultiplier:
          buyBonusCostMultiplier ?? this.buyBonusCostMultiplier,
      bonusBoostCostMultiplier:
          bonusBoostCostMultiplier ?? this.bonusBoostCostMultiplier,
      bonusBoostScatterWeightMultiplier: bonusBoostScatterWeightMultiplier ??
          this.bonusBoostScatterWeightMultiplier,
      refillClusterBoost: refillClusterBoost ?? this.refillClusterBoost,
      betOptionsStars: betOptionsStars ?? this.betOptionsStars,
      betOptionsGram: betOptionsGram ?? this.betOptionsGram,
      symbols: symbols ?? this.symbols,
      multiplierValues: multiplierValues ?? this.multiplierValues,
      volatilityWeightScale:
          volatilityWeightScale ?? this.volatilityWeightScale,
    );
  }

  Map<String, dynamic> toJson() => {
        'grid': {'cols': cols, 'rows': rows},
        'minMatch': minMatch,
        'scatterTrigger': scatterTrigger,
        'freeSpinsAwarded': {
          for (final e in freeSpinsAwarded.entries) e.key.toString(): e.value,
        },
        'freeSpinRetrigger': {
          'minScatters': retriggerMinScatters,
          'extraSpins': retriggerExtraSpins,
        },
        'buyBonusCostMultiplier': buyBonusCostMultiplier,
        'bonusBoostCostMultiplier': bonusBoostCostMultiplier,
        'bonusBoostScatterWeightMultiplier': bonusBoostScatterWeightMultiplier,
        'refillClusterBoost': refillClusterBoost,
        'betOptionsStars': betOptionsStars,
        'betOptionsGram': betOptionsGram,
        'symbols': symbols.map((s) => s.toJson()).toList(),
        'multiplierValues': multiplierValues.map((v) => v.toJson()).toList(),
        'volatilityWeightScale': volatilityWeightScale,
      };

  int freeSpinsForScatters(int count) {
    if (count < scatterTrigger) return 0;
    final keys = freeSpinsAwarded.keys.toList()..sort();
    var spins = freeSpinsAwarded[keys.first] ?? 10;
    for (final k in keys) {
      if (count >= k) spins = freeSpinsAwarded[k]!;
    }
    return spins;
  }
}

class GiftfallCell {
  final String symbolId;
  final int? multiplierValue;

  const GiftfallCell({required this.symbolId, this.multiplierValue});

  Map<String, dynamic> toJson() => {
        'symbolId': symbolId,
        if (multiplierValue != null) 'multiplierValue': multiplierValue,
      };

  factory GiftfallCell.fromJson(Map<String, dynamic> json) {
    return GiftfallCell(
      symbolId: json['symbolId'] as String,
      multiplierValue: (json['multiplierValue'] as num?)?.toInt(),
    );
  }
}

class GiftfallGrid {
  final int cols;
  final int rows;
  final List<GiftfallCell> cells; // row-major: index = row * cols + col

  const GiftfallGrid({
    required this.cols,
    required this.rows,
    required this.cells,
  });

  GiftfallCell at(int col, int row) => cells[row * cols + col];

  List<List<String>> toIdMatrix() {
    return List.generate(rows, (r) {
      return List.generate(cols, (c) => at(c, r).symbolId);
    });
  }

  factory GiftfallGrid.fromIdMatrix(
    List<dynamic> matrix, {
    int? cols,
    int? rows,
    List<List<int?>>? multiplierValues,
  }) {
    final parsedRows = matrix
        .map((row) => (row as List).map((id) => id.toString()).toList())
        .toList();
    final rowCount = rows ?? parsedRows.length;
    final colCount =
        cols ?? (parsedRows.isEmpty ? 0 : parsedRows.first.length);
    final cells = <GiftfallCell>[];
    for (var r = 0; r < rowCount; r++) {
      for (var c = 0; c < colCount; c++) {
        final id = (r < parsedRows.length && c < parsedRows[r].length)
            ? parsedRows[r][c]
            : '';
        final mult = multiplierValues != null &&
                r < multiplierValues.length &&
                c < multiplierValues[r].length
            ? multiplierValues[r][c]
            : null;
        cells.add(GiftfallCell(symbolId: id, multiplierValue: mult));
      }
    }
    return GiftfallGrid(cols: colCount, rows: rowCount, cells: cells);
  }

  factory GiftfallGrid.fromJson(Map<String, dynamic> json) {
    final cols = (json['cols'] as num?)?.toInt() ?? 6;
    final rows = (json['rows'] as num?)?.toInt() ?? 5;
    final rawCells = json['cells'] as List?;
    if (rawCells != null) {
      return GiftfallGrid(
        cols: cols,
        rows: rows,
        cells: rawCells
            .map((e) => GiftfallCell.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
    }
    final matrix = json['idMatrix'] as List? ?? json['grid'] as List? ?? [];
    return GiftfallGrid.fromIdMatrix(matrix, cols: cols, rows: rows);
  }

  Map<String, dynamic> toJson() => {
        'cols': cols,
        'rows': rows,
        'cells': cells.map((c) => c.toJson()).toList(),
      };

  List<Map<String, dynamic>> toCellMaps() =>
      cells.map((c) => c.toJson()).toList();
}

class GiftfallWinCluster {
  final String symbolId;
  final int count;
  final double multiplier;
  final List<int> positions;

  const GiftfallWinCluster({
    required this.symbolId,
    required this.count,
    required this.multiplier,
    required this.positions,
  });

  Map<String, dynamic> toJson() => {
        'symbolId': symbolId,
        'count': count,
        'multiplier': multiplier,
        'positions': positions,
      };

  factory GiftfallWinCluster.fromJson(Map<String, dynamic> json) {
    return GiftfallWinCluster(
      symbolId: json['symbolId'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
      multiplier: (json['multiplier'] as num?)?.toDouble() ?? 0,
      positions: ((json['positions'] as List?) ?? [])
          .map((e) => (e as num).toInt())
          .toList(),
    );
  }
}

class GiftfallTumbleStep {
  final GiftfallGrid gridBefore;
  final List<GiftfallWinCluster> clusters;
  final List<int> removedPositions;
  final double stepPayoutMultiplier;
  final GiftfallGrid gridAfter;

  const GiftfallTumbleStep({
    required this.gridBefore,
    required this.clusters,
    required this.removedPositions,
    required this.stepPayoutMultiplier,
    required this.gridAfter,
  });

  Map<String, dynamic> toJson() => {
        'gridBefore': gridBefore.toIdMatrix(),
        'clusters': clusters.map((c) => c.toJson()).toList(),
        'removedPositions': removedPositions,
        'stepPayoutMultiplier': stepPayoutMultiplier,
        'gridAfter': gridAfter.toIdMatrix(),
      };

  Map<String, dynamic> toReplayJson() => {
        ...toJson(),
        'gridBeforeCells': gridBefore.toCellMaps(),
        'gridAfterCells': gridAfter.toCellMaps(),
      };

  factory GiftfallTumbleStep.fromJson(
    Map<String, dynamic> json, {
    required int cols,
    required int rows,
  }) {
    GiftfallGrid parseGrid(String matrixKey, String cellsKey) {
      final cells = json[cellsKey] as List?;
      if (cells != null) {
        return GiftfallGrid(
          cols: cols,
          rows: rows,
          cells: cells
              .map((e) =>
                  GiftfallCell.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList(),
        );
      }
      return GiftfallGrid.fromIdMatrix(
        (json[matrixKey] as List?) ?? const [],
        cols: cols,
        rows: rows,
      );
    }

    return GiftfallTumbleStep(
      gridBefore: parseGrid('gridBefore', 'gridBeforeCells'),
      clusters: ((json['clusters'] as List?) ?? [])
          .map((e) =>
              GiftfallWinCluster.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      removedPositions: ((json['removedPositions'] as List?) ?? [])
          .map((e) => (e as num).toInt())
          .toList(),
      stepPayoutMultiplier:
          (json['stepPayoutMultiplier'] as num?)?.toDouble() ?? 0,
      gridAfter: parseGrid('gridAfter', 'gridAfterCells'),
    );
  }
}

class GiftfallSpinResult {
  final GiftfallSpinMode mode;
  final GiftfallGrid initialGrid;
  final List<GiftfallTumbleStep> tumbleSteps;
  final GiftfallGrid finalGrid;
  final int scatterCount;
  final double scatterPayMultiplier;
  final double tumblePayMultiplier;
  final int multiplierSum;
  final double totalMultiplier;
  final int freeSpinsAwarded;
  final int freeSpinsRetriggered;

  const GiftfallSpinResult({
    required this.mode,
    required this.initialGrid,
    required this.tumbleSteps,
    required this.finalGrid,
    required this.scatterCount,
    required this.scatterPayMultiplier,
    required this.tumblePayMultiplier,
    required this.multiplierSum,
    required this.totalMultiplier,
    required this.freeSpinsAwarded,
    required this.freeSpinsRetriggered,
  });

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'initialGrid': initialGrid.toIdMatrix(),
        'tumbleSteps': tumbleSteps.map((s) => s.toJson()).toList(),
        'finalGrid': finalGrid.toIdMatrix(),
        'scatterCount': scatterCount,
        'scatterPayMultiplier': scatterPayMultiplier,
        'tumblePayMultiplier': tumblePayMultiplier,
        'multiplierSum': multiplierSum,
        'totalMultiplier': totalMultiplier,
        'freeSpinsAwarded': freeSpinsAwarded,
        'freeSpinsRetriggered': freeSpinsRetriggered,
      };

  Map<String, dynamic> toReplayJson() => {
        ...toJson(),
        'initialGridCells': initialGrid.toCellMaps(),
        'finalGridCells': finalGrid.toCellMaps(),
        'tumbleSteps': tumbleSteps.map((s) => s.toReplayJson()).toList(),
      };

  factory GiftfallSpinResult.fromJson(
    Map<String, dynamic> json, {
    required int cols,
    required int rows,
  }) {
    GiftfallGrid parseGrid(String matrixKey, String cellsKey) {
      final cells = json[cellsKey] as List?;
      if (cells != null) {
        return GiftfallGrid(
          cols: cols,
          rows: rows,
          cells: cells
              .map((e) =>
                  GiftfallCell.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList(),
        );
      }
      return GiftfallGrid.fromIdMatrix(
        (json[matrixKey] as List?) ?? const [],
        cols: cols,
        rows: rows,
      );
    }

    final modeName = json['mode'] as String? ?? 'normal';
    final mode = GiftfallSpinMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => GiftfallSpinMode.normal,
    );

    return GiftfallSpinResult(
      mode: mode,
      initialGrid: parseGrid('initialGrid', 'initialGridCells'),
      tumbleSteps: ((json['tumbleSteps'] as List?) ?? [])
          .map((e) => GiftfallTumbleStep.fromJson(
                Map<String, dynamic>.from(e as Map),
                cols: cols,
                rows: rows,
              ))
          .toList(),
      finalGrid: parseGrid('finalGrid', 'finalGridCells'),
      scatterCount: (json['scatterCount'] as num?)?.toInt() ?? 0,
      scatterPayMultiplier:
          (json['scatterPayMultiplier'] as num?)?.toDouble() ?? 0,
      tumblePayMultiplier:
          (json['tumblePayMultiplier'] as num?)?.toDouble() ?? 0,
      multiplierSum: (json['multiplierSum'] as num?)?.toInt() ?? 0,
      totalMultiplier: (json['totalMultiplier'] as num?)?.toDouble() ?? 0,
      freeSpinsAwarded: (json['freeSpinsAwarded'] as num?)?.toInt() ?? 0,
      freeSpinsRetriggered:
          (json['freeSpinsRetriggered'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Combined math + UI document for a future Admin publish pipeline.
class GiftfallPublishedConfig {
  final GiftfallConfig math;
  final GameUiConfig ui;

  const GiftfallPublishedConfig({
    required this.math,
    this.ui = const GameUiConfig(),
  });

  factory GiftfallPublishedConfig.fromJson(Map<String, dynamic> json) {
    final uiRaw = json['ui'];
    return GiftfallPublishedConfig(
      math: GiftfallConfig.fromJson(json),
      ui: GameUiConfig.fromJson(
        uiRaw is Map ? Map<String, dynamic>.from(uiRaw) : null,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        ...math.toJson(),
        'ui': ui.toJson(),
      };
}

class GiftfallRoundResult {
  final GiftfallSpinResult baseSpin;
  final List<GiftfallSpinResult> freeSpins;
  final double totalMultiplier;
  final double winAmount;

  const GiftfallRoundResult({
    required this.baseSpin,
    required this.freeSpins,
    required this.totalMultiplier,
    required this.winAmount,
  });
}

class GiftfallRoundProof {
  final String roundId;
  final String timestampIso;
  final int nonce;
  final String serverSeedHash;
  final String clientSeed;
  final String? revealedServerSeed;
  final String mode;
  final double baseBet;
  final double chargedAmount;
  final double winAmount;
  final double totalMultiplier;
  final String currency;
  final Map<String, dynamic> sessionStats;
  final List<List<String>> initialGrid;
  final List<Map<String, dynamic>> tumbleSteps;
  final List<Map<String, dynamic>> freeSpins;
  final String proofHash;

  const GiftfallRoundProof({
    required this.roundId,
    required this.timestampIso,
    required this.nonce,
    required this.serverSeedHash,
    required this.clientSeed,
    required this.revealedServerSeed,
    required this.mode,
    required this.baseBet,
    required this.chargedAmount,
    required this.winAmount,
    required this.totalMultiplier,
    required this.currency,
    required this.sessionStats,
    required this.initialGrid,
    required this.tumbleSteps,
    required this.freeSpins,
    required this.proofHash,
  });

  Map<String, dynamic> toJson() => {
        'roundId': roundId,
        'timestampIso': timestampIso,
        'nonce': nonce,
        'serverSeedHash': serverSeedHash,
        'clientSeed': clientSeed,
        'revealedServerSeed': revealedServerSeed,
        'mode': mode,
        'baseBet': baseBet,
        'chargedAmount': chargedAmount,
        'winAmount': winAmount,
        'totalMultiplier': totalMultiplier,
        'currency': currency,
        'sessionStats': sessionStats,
        'initialGrid': initialGrid,
        'tumbleSteps': tumbleSteps,
        'freeSpins': freeSpins,
        'proofHash': proofHash,
      };
}

class GiftfallWinPopup {
  final String text;
  final double xFrac;
  final double yFrac;
  final ColorHint color;

  const GiftfallWinPopup({
    required this.text,
    required this.xFrac,
    required this.yFrac,
    required this.color,
  });
}

enum ColorHint { gold, cyan, lime, pink }

class GiftfallSessionStats {
  int totalSpins = 0;
  double totalWagered = 0;
  double totalWon = 0;

  double get actualRtp => totalWagered <= 0 ? 0 : totalWon / totalWagered;

  Map<String, dynamic> toJson() => {
        'totalSpins': totalSpins,
        'totalWagered': totalWagered,
        'totalWon': totalWon,
        'actualRtp': actualRtp,
      };
}
