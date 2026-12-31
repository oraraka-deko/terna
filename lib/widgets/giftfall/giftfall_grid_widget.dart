import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:terna/models/giftfall/giftfall_models.dart';

class GiftfallGridWidget extends StatefulWidget {
  final GiftfallConfig config;
  final GiftfallGrid grid;
  final GiftfallGrid? previousGrid;
  final GiftfallAnimCue cue;
  final int animToken;
  final Duration duration;
  final Set<int> highlighted;
  final Set<int> exploding;
  final Set<int> removedForCollapse;
  final List<GiftfallWinPopup> popups;
  final bool scatterPulse;
  final int scatterCount;
  final bool multiplierFly;
  final int activeMultiplierSum;
  final bool inFreeSpins;
  final String? bannerText;

  const GiftfallGridWidget({
    super.key,
    required this.config,
    required this.grid,
    required this.previousGrid,
    required this.cue,
    required this.animToken,
    required this.duration,
    required this.highlighted,
    required this.exploding,
    required this.removedForCollapse,
    required this.popups,
    required this.scatterPulse,
    required this.scatterCount,
    required this.multiplierFly,
    this.activeMultiplierSum = 0,
    this.inFreeSpins = false,
    this.bannerText,
  });

  @override
  State<GiftfallGridWidget> createState() => _GiftfallGridWidgetState();
}

class _GiftfallGridWidgetState extends State<GiftfallGridWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..value = 1;
  }

  @override
  void didUpdateWidget(covariant GiftfallGridWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animToken != widget.animToken) {
      _controller.duration = widget.duration;
      if (widget.cue == GiftfallAnimCue.idle) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _tierColor(GiftfallSymbolDef def) {
    return switch (def.tier) {
      'low' => const Color(0xFF67E8F9),
      'mid' => const Color(0xFFA3E635),
      'high' => const Color(0xFFFBBF24),
      'premium' => const Color(0xFFF472B6),
      'scatter' => const Color(0xFF22D3EE),
      _ => const Color(0xFFC084FC),
    };
  }

  List<double> _collapseStartDy() {
    final before = widget.previousGrid;
    final dy = List<double>.filled(widget.grid.cells.length, 0);
    if (before == null) return dy;

    for (var col = 0; col < widget.grid.cols; col++) {
      final survivorRows = <int>[];
      for (var row = 0; row < before.rows; row++) {
        final index = row * before.cols + col;
        if (!widget.removedForCollapse.contains(index)) {
          survivorRows.add(row);
        }
      }
      final empty = before.rows - survivorRows.length;
      for (var i = 0; i < survivorRows.length; i++) {
        final newRow = empty + i;
        final oldRow = survivorRows[i];
        dy[newRow * widget.grid.cols + col] = (oldRow - newRow).toDouble();
      }
      for (var row = 0; row < empty; row++) {
        dy[row * widget.grid.cols + col] = -1.5 - row * 0.18;
      }
    }
    return dy;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final pulse = widget.scatterPulse
            ? 1.0 + 0.025 * math.sin(t * math.pi * 2)
            : 1.0;
        final collapseDy =
            widget.cue == GiftfallAnimCue.collapse ? _collapseStartDy() : null;

        final borderColor = widget.inFreeSpins
            ? const Color(0xFFC084FC)
            : (widget.scatterCount >= 3
                ? const Color(0xFF22D3EE)
                : const Color(0xFF2A3140));

        return Transform.scale(
          scale: pulse,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF141820),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: borderColor,
                width: widget.inFreeSpins ? 2.2 : 1.2,
              ),
              boxShadow: widget.inFreeSpins
                  ? [
                      BoxShadow(
                        color: const Color(0xFF9333EA).withValues(alpha: 0.35),
                        blurRadius: 18,
                      ),
                    ]
                  : null,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const gap = 6.0;
                final cellW =
                    (constraints.maxWidth - gap * (widget.grid.cols - 1)) /
                        widget.grid.cols;
                final cellH = cellW;
                final height =
                    cellH * widget.grid.rows + gap * (widget.grid.rows - 1);
                return SizedBox(
                  height: height,
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      for (var i = 0; i < widget.grid.cells.length; i++)
                        _buildCell(
                          index: i,
                          cellW: cellW,
                          cellH: cellH,
                          gap: gap,
                          t: t,
                          collapseDy: collapseDy,
                        ),
                      for (final popup in widget.popups)
                        Positioned(
                          left: (popup.xFrac * constraints.maxWidth - 42)
                              .clamp(4.0, constraints.maxWidth - 96),
                          top: (popup.yFrac * height - 18 - (20 * t))
                              .clamp(4.0, height - 28),
                          child: Opacity(
                            opacity: (1.0 - t * 0.15).clamp(0.0, 1.0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _popupColor(popup.color),
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                popup.text,
                                style: TextStyle(
                                  color: _popupColor(popup.color),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (widget.multiplierFly &&
                          widget.activeMultiplierSum > 0)
                        Center(
                          child: Transform.scale(
                            scale: 0.9 + 0.35 * math.sin(t * math.pi),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF9333EA),
                                    Color(0xFF4F46E5)
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xAA9333EA),
                                    blurRadius: 18,
                                  ),
                                ],
                              ),
                              child: Text(
                                'TOTAL MULT x${widget.activeMultiplierSum}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (widget.bannerText != null)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: const Color(0xFFFBBF24), width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x88FBBF24),
                                  blurRadius: 20,
                                ),
                              ],
                            ),
                            child: Text(
                              widget.bannerText!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFFDE68A),
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Color _popupColor(ColorHint hint) => switch (hint) {
        ColorHint.gold => const Color(0xFFFBBF24),
        ColorHint.cyan => const Color(0xFF67E8F9),
        ColorHint.lime => const Color(0xFFA3E635),
        ColorHint.pink => const Color(0xFFF472B6),
      };

  Widget _buildCell({
    required int index,
    required double cellW,
    required double cellH,
    required double gap,
    required double t,
    required List<double>? collapseDy,
  }) {
    final col = index % widget.grid.cols;
    final row = index ~/ widget.grid.cols;
    final cue = widget.cue;
    final stagger = (col / widget.grid.cols) * 0.28;
    final localT = ((t - stagger) / (1 - stagger)).clamp(0.0, 1.0);

    final cell = widget.grid.cells[index];
    var dx = 0.0;
    var dy = 0.0;
    var scale = 1.0;
    var opacity = 1.0;
    var glow = false;

    if (cue == GiftfallAnimCue.dropOut) {
      dy = Curves.easeIn.transform(localT) * (widget.grid.rows * 0.9);
      opacity = (1.0 - localT * 0.85).clamp(0.0, 1.0);
    } else if (cue == GiftfallAnimCue.dropIn) {
      dy = -1.4 * (1 - Curves.bounceOut.transform(localT));
    } else if (cue == GiftfallAnimCue.collapse && collapseDy != null) {
      final start = collapseDy[index];
      final curve = start < -0.01
          ? Curves.bounceOut.transform(localT)
          : Curves.easeOutCubic.transform(localT);
      dy = start * (1 - curve);
    }

    final winning = widget.highlighted.contains(index);
    if (cue == GiftfallAnimCue.highlight) {
      if (winning) {
        scale = 1.0 + 0.16 * math.sin(localT * math.pi);
        glow = true;
      } else {
        opacity = 0.32;
      }
    }

    if (cue == GiftfallAnimCue.explode && widget.exploding.contains(index)) {
      scale = 1.0 - Curves.easeIn.transform(localT);
      opacity = 1.0 - localT;
      glow = true;
    } else if (widget.highlighted.isNotEmpty &&
        !winning &&
        cue != GiftfallAnimCue.dropOut &&
        cue != GiftfallAnimCue.dropIn &&
        cue != GiftfallAnimCue.collapse) {
      opacity = 0.32;
    }

    final def = widget.config.symbolById(cell.symbolId);
    final isScatter = def.kind == GiftfallSymbolKind.scatter;
    if (isScatter &&
        (cue == GiftfallAnimCue.dropIn ||
            cue == GiftfallAnimCue.scatterPulse ||
            cue == GiftfallAnimCue.collapse)) {
      dy += math.sin(localT * math.pi * 6) * 0.04;
      glow = true;
    }

    if (widget.multiplierFly && def.kind == GiftfallSymbolKind.multiplier) {
      final fly = Curves.easeInOut.transform(t);
      final cx = (widget.grid.cols - 1) / 2;
      final cy = (widget.grid.rows - 1) / 2;
      dx = (cx - col) * fly * 0.8;
      dy += (cy - row) * fly * 0.8;
      scale = 1.0 + 0.38 * math.sin(fly * math.pi);
      glow = true;
    }

    return Positioned(
      left: col * (cellW + gap),
      top: row * (cellH + gap),
      width: cellW,
      height: cellH,
      child: Transform.translate(
        offset: Offset(dx * (cellW + gap), dy * (cellH + gap)),
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale.clamp(0.0, 1.35),
            child: _SymbolTile(
              def: def,
              cell: cell,
              glow: glow || winning,
              glowColor: _tierColor(def),
              popping: cue == GiftfallAnimCue.explode &&
                  widget.exploding.contains(index),
              popT: localT,
            ),
          ),
        ),
      ),
    );
  }
}

class _SymbolTile extends StatelessWidget {
  final GiftfallSymbolDef def;
  final GiftfallCell cell;
  final bool glow;
  final Color glowColor;
  final bool popping;
  final double popT;

  const _SymbolTile({
    required this.def,
    required this.cell,
    required this.glow,
    required this.glowColor,
    required this.popping,
    required this.popT,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1B2130),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: glow ? glowColor : const Color(0xFF2A3344),
              width: glow ? 2 : 1,
            ),
            boxShadow: glow
                ? [
                    BoxShadow(
                      color: glowColor.withValues(alpha: 0.48),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Image.asset(
              def.assetPath,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
        if (cell.multiplierValue != null)
          Positioned(
            right: 2,
            bottom: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [
                  BoxShadow(color: Color(0x997C3AED), blurRadius: 6),
                ],
              ),
              child: Text(
                '${cell.multiplierValue}x',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        if (def.kind == GiftfallSymbolKind.scatter)
          const Positioned(
            left: 3,
            top: 3,
            child: Text(
              'S',
              style: TextStyle(
                color: Color(0xFF67E8F9),
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        if (popping)
          ...List.generate(6, (i) {
            final angle = (i / 6) * math.pi * 2;
            final dist = 10 + 18 * popT;
            return Positioned(
              left: 18 + math.cos(angle) * dist,
              top: 18 + math.sin(angle) * dist,
              child: Opacity(
                opacity: (1 - popT).clamp(0.0, 1.0),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: glowColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}