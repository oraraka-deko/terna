import 'package:terna/models/assets_type.dart';

/// Difficulties available in Tower Climb
enum TowerDifficulty {
  easy,
  medium,
  master,
}

extension TowerDifficultyExtension on TowerDifficulty {
  String get label {
    switch (this) {
      case TowerDifficulty.easy:
        return 'Easy';
      case TowerDifficulty.medium:
        return 'Medium';
      case TowerDifficulty.master:
        return 'Master';
    }
  }

  String get dots {
    switch (this) {
      case TowerDifficulty.easy:
        return '•';
      case TowerDifficulty.medium:
        return '••';
      case TowerDifficulty.master:
        return '•••';
    }
  }

  int get trapCount {
    switch (this) {
      case TowerDifficulty.easy:
        return 1;
      case TowerDifficulty.medium:
        return 2;
      case TowerDifficulty.master:
        return 3;
    }
  }

  List<double> get multipliers {
    switch (this) {
      case TowerDifficulty.easy:
        return const [1.18, 1.48, 1.85, 2.31, 2.89, 3.61, 4.51];
      case TowerDifficulty.medium:
        return const [1.58, 2.64, 4.40, 7.33, 12.20, 20.40, 33.90];
      case TowerDifficulty.master:
        return const [2.38, 5.95, 14.88, 37.20, 93.00, 232.50, 581.25];
    }
  }
}



enum TowerTileStatus {
  hidden,
  safe,
  trap,
}

class TowerTileState {
  final TowerTileStatus status;
  final bool isPicked;

  const TowerTileState({
    this.status = TowerTileStatus.hidden,
    this.isPicked = false,
  });

  TowerTileState copyWith({
    TowerTileStatus? status,
    bool? isPicked,
  }) {
    return TowerTileState(
      status: status ?? this.status,
      isPicked: isPicked ?? this.isPicked,
    );
  }
}

/// Admin-ready Tower math config. Multipliers stay aligned with [TowerDifficulty].
class TowerAdminConfig {
  final double houseEdge;
  final Map<String, List<double>> multipliersByDifficulty;

  const TowerAdminConfig({
    this.houseEdge = 0.04,
    this.multipliersByDifficulty = const {
      'easy': [1.18, 1.48, 1.85, 2.31, 2.89, 3.61, 4.51],
      'medium': [1.58, 2.64, 4.40, 7.33, 12.20, 20.40, 33.90],
      'master': [2.38, 5.95, 14.88, 37.20, 93.00, 232.50, 581.25],
    },
  });

  double get displayRtpPercent => (1.0 - houseEdge) * 100.0;

  TowerAdminConfig copyWith({
    double? houseEdge,
    Map<String, List<double>>? multipliersByDifficulty,
  }) {
    return TowerAdminConfig(
      houseEdge: houseEdge ?? this.houseEdge,
      multipliersByDifficulty:
          multipliersByDifficulty ?? this.multipliersByDifficulty,
    );
  }

  TowerAdminConfig withRtpTarget(double targetRtpPercent) {
    final rtp = targetRtpPercent.clamp(50.0, 99.5);
    final factor = rtp / displayRtpPercent;
    final next = <String, List<double>>{};
    multipliersByDifficulty.forEach((key, values) {
      next[key] = values
          .map((v) => double.parse((v * factor).toStringAsFixed(2)))
          .toList();
    });
    return copyWith(
      houseEdge: double.parse((1.0 - rtp / 100.0).toStringAsFixed(4)),
      multipliersByDifficulty: next,
    );
  }

  Map<String, dynamic> toJson() => {
        'houseEdge': houseEdge,
        'multipliersByDifficulty': multipliersByDifficulty,
      };

  factory TowerAdminConfig.fromJson(Map<String, dynamic> json) {
    const d = TowerAdminConfig();
    final raw = json['multipliersByDifficulty'] as Map? ?? {};
    final parsed = <String, List<double>>{};
    raw.forEach((k, v) {
      parsed[k.toString()] =
          (v as List).map((e) => (e as num).toDouble()).toList();
    });
    return TowerAdminConfig(
      houseEdge: (json['houseEdge'] as num?)?.toDouble() ?? d.houseEdge,
      multipliersByDifficulty:
          parsed.isEmpty ? d.multipliersByDifficulty : parsed,
    );
  }
}

class TowerOutcome {
  final bool won;
  final double amount;
  final Currency currency;
  final bool isGrandWin;

  const TowerOutcome({
    required this.won,
    required this.amount,
    required this.currency,
    this.isGrandWin = false,
  });
}

