import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:terna/models/territory_game/territory_models.dart';
import 'package:terna/services/territory_game/deterministic_random.dart';

/// Vibrant high-contrast flat color palette matching area_game
const List<Color> kVibrantTerritoryColors = [
  Color(0xFF2DD4BF), // Vibrant Teal / Cyan
  Color(0xFF6366F1), // Royal Purple / Indigo
  Color(0xFF65E538), // Bright Lime Green
  Color(0xFFF97316), // Vibrant Orange
  Color(0xFFF43F5E), // Coral / Rose
  Color(0xFF26B8C5), // Electric Deep Teal
  Color(0xFF5850EC), // Electric Violet
  Color(0xFF4ADE80), // Spring Mint Green
  Color(0xFFFB923C), // Warm Sunset Orange
];

/// One distinct arena color per seat index (0 = first player in the round).
Color territoryColorForSeat(int seatIndex) =>
    kVibrantTerritoryColors[seatIndex % kVibrantTerritoryColors.length];

/// Proportional Voronoi / Power Diagram & Slicing Engine
/// Engineered for 100% deterministic cross-platform execution
class TerritorySlicingService {
  /// Fixed tolerance epsilon replacing ad-hoc floating-point deltas
  static const double kEpsilon = 1e-6;

  /// Quantizes double coordinate to 2 decimal places to eliminate IEEE-754 drift
  static double quantize(double val) => (val * 100.0).round() / 100.0;

  /// Quantizes TerritoryPoint to fixed-precision 2 decimal places
  static TerritoryPoint quantizePoint(double x, double y) => TerritoryPoint(
        (x * 100.0).round() / 100.0,
        (y * 100.0).round() / 100.0,
      );

  static double _hypot(double a, double b) => math.sqrt(a * a + b * b);

  /// Ray-casting algorithm for point-in-polygon containment with fixed epsilon tolerance
  static bool isPointInPolygon(double x, double y, List<TerritoryPoint> points) {
    if (points.length < 3) return false;
    bool inside = false;
    for (int i = 0, j = points.length - 1; i < points.length; j = i++) {
      final xi = points[i].x;
      final yi = points[i].y;
      final xj = points[j].x;
      final yj = points[j].y;

      final dy = yj - yi;
      final denom = dy.abs() < kEpsilon ? (dy < 0 ? -kEpsilon : kEpsilon) : dy;
      final intersect = (yi > y != yj > y) &&
          (x < ((xj - xi) * (y - yi)) / denom + xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  /// Distance from point (px, py) to line segment (a, b)
  static double distToSegment(
    double px,
    double py,
    TerritoryPoint a,
    TerritoryPoint b,
  ) {
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    final l2 = dx * dx + dy * dy;
    if (l2 < kEpsilon) return _hypot(px - a.x, py - a.y);
    double t = ((px - a.x) * dx + (py - a.y) * dy) / l2;
    t = math.max(0.0, math.min(1.0, t));
    return _hypot(px - (a.x + t * dx), py - (a.y + t * dy));
  }

  /// Minimum distance from point (px, py) to any polygon perimeter edge
  static double distToPolyEdges(
    double px,
    double py,
    List<TerritoryPoint> pts,
  ) {
    double minDist = double.infinity;
    for (int i = 0; i < pts.length; i++) {
      final j = (i + 1) % pts.length;
      final d = distToSegment(px, py, pts[i], pts[j]);
      if (d < minDist) minDist = d;
    }
    return minDist;
  }

  /// Computes polygon centroid using shoelace formula with fixed quantization
  static TerritoryPoint computeCentroid(List<TerritoryPoint> points) {
    if (points.isEmpty) return const TerritoryPoint(0, 0);
    if (points.length == 1) return points[0];
    if (points.length == 2) {
      return quantizePoint(
        (points[0].x + points[1].x) / 2,
        (points[0].y + points[1].y) / 2,
      );
    }

    double signedArea = 0;
    double cx = 0;
    double cy = 0;

    for (int i = 0; i < points.length; i++) {
      final p0 = points[i];
      final p1 = points[(i + 1) % points.length];
      final a = p0.x * p1.y - p1.x * p0.y;
      signedArea += a;
      cx += (p0.x + p1.x) * a;
      cy += (p0.y + p1.y) * a;
    }

    signedArea *= 0.5;
    if (signedArea.abs() < kEpsilon) {
      final avgX = points.fold<double>(0, (acc, p) => acc + p.x) / points.length;
      final avgY = points.fold<double>(0, (acc, p) => acc + p.y) / points.length;
      return quantizePoint(avgX, avgY);
    }

    cx = cx / (6 * signedArea);
    cy = cy / (6 * signedArea);
    return quantizePoint(cx, cy);
  }

  /// Finds Pole of Inaccessibility (deepest point inside polygon with largest clearance to edges)
  /// Standardized with fixed 8x8 grid and deterministic tie-breaking
  static ({double x, double y, double maxRadius}) computePoleOfInaccessibility(
    List<TerritoryPoint> points,
    double minX,
    double minY,
    double maxX,
    double maxY,
  ) {
    final centroid = computeCentroid(points);
    TerritoryPoint bestPoint = centroid;
    double bestDist = isPointInPolygon(centroid.x, centroid.y, points)
        ? distToPolyEdges(centroid.x, centroid.y, points)
        : 0.0;

    const steps = 8;
    final stepX = (maxX - minX) / (steps + 1);
    final stepY = (maxY - minY) / (steps + 1);

    for (int ix = 1; ix <= steps; ix++) {
      for (int iy = 1; iy <= steps; iy++) {
        final px = quantize(minX + ix * stepX);
        final py = quantize(minY + iy * stepY);
        if (isPointInPolygon(px, py, points)) {
          final d = distToPolyEdges(px, py, points);
          if (d > bestDist + kEpsilon) {
            bestDist = d;
            bestPoint = TerritoryPoint(px, py);
          } else if ((d - bestDist).abs() <= kEpsilon) {
            // Deterministic tie-breaking: prefer lower y, then lower x
            if (py < bestPoint.y || (py == bestPoint.y && px < bestPoint.x)) {
              bestDist = d;
              bestPoint = TerritoryPoint(px, py);
            }
          }
        }
      }
    }

    return (
      x: quantize(bestPoint.x),
      y: quantize(bestPoint.y),
      maxRadius: quantize(math.max(16.0, bestDist)),
    );
  }

  /// Sutherland-Hodgman convex polygon clipping against half-plane A*x + B*y + C <= 0
  /// Fixed tolerance 1e-6 and vertex quantization
  static List<TerritoryPoint> clipPolygonHalfPlane(
    List<TerritoryPoint> poly,
    double A,
    double B,
    double C,
  ) {
    if (poly.length < 3) return [];
    final List<TerritoryPoint> out = [];
    final n = poly.length;

    for (int i = 0; i < n; i++) {
      final cur = poly[i];
      final prev = poly[(i + n - 1) % n];

      final dCur = A * cur.x + B * cur.y + C;
      final dPrev = A * prev.x + B * prev.y + C;

      if (dCur <= kEpsilon) {
        if (dPrev > kEpsilon) {
          final denom = dCur - dPrev;
          final t = denom.abs() < kEpsilon ? 0.0 : -dPrev / denom;
          out.add(quantizePoint(
            prev.x + t * (cur.x - prev.x),
            prev.y + t * (cur.y - prev.y),
          ));
        }
        out.add(quantizePoint(cur.x, cur.y));
      } else if (dPrev <= kEpsilon) {
        final denom = dCur - dPrev;
        final t = denom.abs() < kEpsilon ? 0.0 : -dPrev / denom;
        out.add(quantizePoint(
          prev.x + t * (cur.x - prev.x),
          prev.y + t * (cur.y - prev.y),
        ));
      }
    }
    return out;
  }

  /// Shoelace area of polygon
  static double computePolygonArea(List<TerritoryPoint> pts) {
    if (pts.length < 3) return 0.0;
    double a = 0.0;
    for (int i = 0; i < pts.length; i++) {
      final j = (i + 1) % pts.length;
      a += pts[i].x * pts[j].y - pts[j].x * pts[i].y;
    }
    return quantize(a.abs() * 0.5);
  }

  /// Finds which player territory contains the given point
  static WatertightPolygon? findPlayerAtPoint(
    double x,
    double y,
    List<WatertightPolygon> territories,
  ) {
    for (final poly in territories) {
      if (isPointInPolygon(x, y, poly.points)) {
        return poly;
      }
    }
    return territories.isNotEmpty ? territories.first : null;
  }

  /// Main algorithm: Proportional Voronoi / Column Slicing Engine
  /// Guarantees 100% deterministic layout given the same input bets and seed
  static List<WatertightPolygon> computeProportionalTerritories(
    List<PlayerBet> bets, {
    dynamic seed,
    DeterministicRandom? random,
    double W = 460.0,
    double H = 460.0,
  }) {
    final prng = random ?? DeterministicRandom(seed ?? 42);
    final totalArea = quantize(W * H);

    // 0 Players: Neutral empty arena table
    if (bets.isEmpty) {
      return [
        WatertightPolygon(
          playerId: 'neutral',
          username: 'Arena',
          avatar: '',
          color: const Color(0xFF111318),
          winProbability: 1.0,
          totalBet: 0.0,
          x: 0,
          y: 0,
          w: quantize(W),
          h: quantize(H),
          points: [
            const TerritoryPoint(0, 0),
            TerritoryPoint(quantize(W), 0),
            TerritoryPoint(quantize(W), quantize(H)),
            TerritoryPoint(0, quantize(H)),
          ],
          innerX: quantize(W / 2),
          innerY: quantize(H / 2),
          maxRadius: 100.0,
        ),
      ];
    }

    // Deterministic Player Ordering:
    // 1. totalBet descending
    // 2. Fallback to playerId string comparison
    final sortedBets = List<PlayerBet>.from(bets)..sort((a, b) {
      final cmp = b.totalBet.compareTo(a.totalBet);
      if (cmp != 0) return cmp;
      return a.playerId.compareTo(b.playerId);
    });

    // 1 Player: Takes the entire table
    if (sortedBets.length == 1) {
      final bet = sortedBets[0];
      return [
        WatertightPolygon(
          playerId: bet.playerId,
          username: bet.username,
          firstName: bet.firstName,
          avatar: bet.avatar,
          color: bet.color.toARGB32() != 0 ? bet.color : kVibrantTerritoryColors[0],
          winProbability: 1.0,
          totalBet: bet.totalBet,
          x: 0,
          y: 0,
          w: quantize(W),
          h: quantize(H),
          points: [
            const TerritoryPoint(0, 0),
            TerritoryPoint(quantize(W), 0),
            TerritoryPoint(quantize(W), quantize(H)),
            TerritoryPoint(0, quantize(H)),
          ],
          innerX: quantize(W / 2),
          innerY: quantize(H / 2),
          maxRadius: 120.0,
        ),
      ];
    }

    // Normalize weights & probabilities
    final totalWeight = sortedBets.fold<double>(
      0.0,
      (sum, b) => sum + (b.totalBet > 0 ? b.totalBet : (b.winProbability > 0 ? b.winProbability * 100 : 1.0)),
    );

    final normalizedBets = <({
      PlayerBet bet,
      Color color,
      double fraction,
    })>[];

    for (int i = 0; i < sortedBets.length; i++) {
      final b = sortedBets[i];
      final weight = b.totalBet > 0 ? b.totalBet : (b.winProbability > 0 ? b.winProbability * 100 : 1.0);
      final rawFrac = math.max(0.02, weight / (totalWeight > 0 ? totalWeight : 1.0));
      final color = b.color.toARGB32() != 0 ? b.color : kVibrantTerritoryColors[i % kVibrantTerritoryColors.length];
      normalizedBets.add((
        bet: b,
        color: color,
        fraction: rawFrac,
      ));
    }

    final fracSum = normalizedBets.fold<double>(0.0, (acc, item) => acc + item.fraction);
    final scaledBets = normalizedBets.map((item) => (
      bet: item.bet,
      color: item.color,
      fraction: quantize(item.fraction / fracSum),
    )).toList();

    // 2 PLAYERS: Straight slightly-angled split
    if (scaledBets.length == 2) {
      final p1 = scaledBets[0];
      final p2 = scaledBets[1];

      final meanX = quantize(p1.fraction * W);
      final maxSlant = quantize(math.min(22.0, math.min(meanX, W - meanX) * 0.3));
      final xTop = quantize(meanX - maxSlant);
      final xBot = quantize(meanX + maxSlant);

      final poly1Points = [
        const TerritoryPoint(0, 0),
        TerritoryPoint(xTop, 0),
        TerritoryPoint(xBot, quantize(H)),
        TerritoryPoint(0, quantize(H)),
      ];

      final poly2Points = [
        TerritoryPoint(xTop, 0),
        TerritoryPoint(quantize(W), 0),
        TerritoryPoint(quantize(W), quantize(H)),
        TerritoryPoint(xBot, quantize(H)),
      ];

      final pole1 = computePoleOfInaccessibility(poly1Points, 0, 0, math.max(xTop, xBot), H);
      final pole2 = computePoleOfInaccessibility(poly2Points, math.min(xTop, xBot), 0, W, H);

      return [
        WatertightPolygon(
          playerId: p1.bet.playerId,
          username: p1.bet.username,
          firstName: p1.bet.firstName,
          avatar: p1.bet.avatar,
          color: p1.color,
          winProbability: p1.fraction,
          totalBet: p1.bet.totalBet,
          x: 0,
          y: 0,
          w: quantize(math.max(xTop, xBot)),
          h: quantize(H),
          points: poly1Points,
          innerX: pole1.x,
          innerY: pole1.y,
          maxRadius: pole1.maxRadius,
        ),
        WatertightPolygon(
          playerId: p2.bet.playerId,
          username: p2.bet.username,
          firstName: p2.bet.firstName,
          avatar: p2.bet.avatar,
          color: p2.color,
          winProbability: p2.fraction,
          totalBet: p2.bet.totalBet,
          x: quantize(math.min(xTop, xBot)),
          y: 0,
          w: quantize(W - math.min(xTop, xBot)),
          h: quantize(H),
          points: poly2Points,
          innerX: pole2.x,
          innerY: pole2.y,
          maxRadius: pole2.maxRadius,
        ),
      ];
    }

    // 3+ PLAYERS: 2D Power Diagram Tessellation
    // Deterministic placement using PRNG
    final n = scaledBets.length;
    final List<({double x, double y, double w})> sites = [];

    if (n == 3) {
      // 3 PLAYERS: Y-split trisection (\_|_/ over /--\)
      // Site 0: Top-Left, Site 1: Top-Right, Site 2: Bottom
      final jitterX0 = prng.nextDoubleRange(-2.0, 2.0);
      final jitterY0 = prng.nextDoubleRange(-2.0, 2.0);
      final jitterX1 = prng.nextDoubleRange(-2.0, 2.0);
      final jitterY1 = prng.nextDoubleRange(-2.0, 2.0);
      final jitterX2 = prng.nextDoubleRange(-2.0, 2.0);
      final jitterY2 = prng.nextDoubleRange(-2.0, 2.0);

      sites.add((x: quantize(0.28 * W + jitterX0), y: quantize(0.30 * H + jitterY0), w: 0.0));
      sites.add((x: quantize(0.72 * W + jitterX1), y: quantize(0.30 * H + jitterY1), w: 0.0));
      sites.add((x: quantize(0.50 * W + jitterX2), y: quantize(0.72 * H + jitterY2), w: 0.0));
    } else {
      final cols = math.sqrt(n).ceil();
      final rows = (n / cols).ceil();
      for (int i = 0; i < n; i++) {
        final r = i ~/ cols;
        final c = i % cols;
        final countInRow = r == rows - 1 ? (n - r * cols) : cols;
        final baseX = ((c + 0.5) / countInRow) * W;
        final baseY = ((r + 0.5) / rows) * H;
        // Deterministic fixed-point jitter from PRNG
        final jitterX = prng.nextDoubleRange(-4.0, 4.0);
        final jitterY = prng.nextDoubleRange(-4.0, 4.0);
        final sx = quantize((baseX + jitterX).clamp(W * 0.15, W * 0.85));
        final sy = quantize((baseY + jitterY).clamp(H * 0.15, H * 0.85));
        sites.add((x: sx, y: sy, w: 0.0));
      }
    }

    final targetAreas = scaledBets.map((b) => quantize(b.fraction * totalArea)).toList();
    List<List<TerritoryPoint>> cellPolygons = [];
    const iterations = 8;

    for (int iter = 0; iter < iterations; iter++) {
      cellPolygons = [];
      for (int i = 0; i < sites.length; i++) {
        final si = sites[i];
        List<TerritoryPoint> poly = [
          const TerritoryPoint(0, 0),
          TerritoryPoint(quantize(W), 0),
          TerritoryPoint(quantize(W), quantize(H)),
          TerritoryPoint(0, quantize(H)),
        ];

        for (int j = 0; j < sites.length; j++) {
          if (i == j) continue;
          final sj = sites[j];
          final A = quantize(2 * (sj.x - si.x));
          final B = quantize(2 * (sj.y - si.y));
          final C = quantize((si.x * si.x + si.y * si.y - si.w) -
              (sj.x * sj.x + sj.y * sj.y - sj.w));
          poly = clipPolygonHalfPlane(poly, A, B, C);
          if (poly.length < 3) break;
        }
        cellPolygons.add(poly);
      }

      // Adjust weights and site centers
      for (int i = 0; i < sites.length; i++) {
        final p = cellPolygons[i];
        final area = computePolygonArea(p);
        final diff = targetAreas[i] - area;
        final newW = quantize(sites[i].w + diff * 0.45);
        double newX = sites[i].x;
        double newY = sites[i].y;

        if (p.length >= 3) {
          final c = computeCentroid(p);
          newX = quantize(newX + (c.x - sites[i].x) * 0.18);
          newY = quantize(newY + (c.y - sites[i].y) * 0.18);
        }
        sites[i] = (x: newX, y: newY, w: newW);
      }
    }

    final List<WatertightPolygon> result = [];
    for (int i = 0; i < scaledBets.length; i++) {
      final item = scaledBets[i];
      List<TerritoryPoint> poly = (i < cellPolygons.length && cellPolygons[i].length >= 3)
          ? cellPolygons[i]
          : [
              const TerritoryPoint(0, 0),
              TerritoryPoint(quantize(W), 0),
              TerritoryPoint(quantize(W), quantize(H)),
              TerritoryPoint(0, quantize(H)),
            ];

      double minX = W;
      double maxX = 0;
      double minY = H;
      double maxY = 0;
      for (final pt in poly) {
        if (pt.x < minX) minX = pt.x;
        if (pt.x > maxX) maxX = pt.x;
        if (pt.y < minY) minY = pt.y;
        if (pt.y > maxY) maxY = pt.y;
      }

      final pole = computePoleOfInaccessibility(poly, minX, minY, maxX, maxY);

      result.add(WatertightPolygon(
        playerId: item.bet.playerId,
        username: item.bet.username,
        firstName: item.bet.firstName,
        avatar: item.bet.avatar,
        color: item.color,
        winProbability: item.fraction,
        totalBet: item.bet.totalBet,
        x: quantize(minX),
        y: quantize(minY),
        w: quantize(maxX - minX),
        h: quantize(maxY - minY),
        points: poly,
        innerX: pole.x,
        innerY: pole.y,
        maxRadius: pole.maxRadius,
      ));
    }

    return result;
  }
}
