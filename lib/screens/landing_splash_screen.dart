import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Boot splash ported from area_game LandingPage, running fully locally.
class LandingSplashScreen extends StatefulWidget {
  final Widget child;

  const LandingSplashScreen({super.key, required this.child});

  @override
  State<LandingSplashScreen> createState() => _LandingSplashScreenState();
}

class _LandingSplashScreenState extends State<LandingSplashScreen>
    with TickerProviderStateMixin {
  static const _cacheKey = 'terna_app_assets_cached_v1';
  static const _passedKey = 'terna_landing_passed';

  double _progress = 0;
  String _statusText = 'Initializing Secure Session...';
  bool _done = false;
  Offset _tilt = Offset.zero;
  late final AnimationController _pulse;
  late final AnimationController _bounce;
  Timer? _safety;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _safety = Timer(const Duration(milliseconds: 3500), _finish);
    _runPreload();
  }

  @override
  void dispose() {
    _safety?.cancel();
    _pulse.dispose();
    _bounce.dispose();
    super.dispose();
  }

  Future<void> _runPreload() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getBool(_cacheKey) ?? false;

    Future<void> step(String text, double progress, int ms) async {
      if (!mounted || _done) return;
      setState(() {
        _statusText = text;
        _progress = progress;
      });
      await Future<void>.delayed(Duration(milliseconds: ms));
    }

    if (cached) {
      await step('Restoring Cache from Secure Storage...', 25, 350);
      await step('Decrypting Shaders & Assets...', 65, 400);
      await step('Hydrating Payment Engine...', 88, 350);
      await step('Session Synchronized! Entering Arena...', 100, 250);
    } else {
      await step('Connecting to Local Arena...', 15, 400);
      await step('Allocating Storage & Cryptographic Seeds...', 40, 450);
      await step('Pre-warming Official NFT Gift Graphics & Audio...', 70, 500);
      await step('Calibrating 3D Parallax Physics...', 90, 400);
      await prefs.setBool(_cacheKey, true);
      await step('Welcome to Area PvP Arena!', 100, 300);
    }

    _finish();
  }

  Future<void> _finish() async {
    if (_done) return;
    _done = true;
    _safety?.cancel();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_passedKey, true);
    } catch (_) {}
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;

    return MouseRegion(
      onHover: (event) {
        final size = MediaQuery.sizeOf(context);
        setState(() {
          _tilt = Offset(
            ((event.localPosition.dx / size.width) - 0.5) * 18,
            ((event.localPosition.dy / size.height) - 0.5) * -18,
          );
        });
      },
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.4),
              radius: 1.1,
              colors: [Color(0xFF2B0B4D), Color(0xFF15062A), Color(0xFF080214)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateX(_tilt.dy * 0.008)
                      ..rotateY(_tilt.dx * 0.008),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B0764).withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xFFA855F7).withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 8, color: Color(0xFF34D399)),
                          SizedBox(width: 8),
                          Text(
                            'NEXT-GEN TELEGRAM MINI APP',
                            style: TextStyle(
                              color: Color(0xFFD8B4FE),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateX(_tilt.dy * 0.015)
                      ..rotateY(_tilt.dx * 0.015),
                    child: Column(
                      children: [
                        AnimatedBuilder(
                          animation: Listenable.merge([_pulse, _bounce]),
                          builder: (context, _) {
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 176,
                                  height: 176,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(28),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFA855F7)
                                            .withValues(alpha: 0.35 + _pulse.value * 0.25),
                                        blurRadius: 40,
                                      ),
                                    ],
                                  ),
                                ),
                                Transform.translate(
                                  offset: Offset(0, -8 * _bounce.value),
                                  child: Container(
                                    width: 176,
                                    height: 176,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(28),
                                      gradient: const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [Color(0xE62A124A), Color(0xE6120726)],
                                      ),
                                      border: Border.all(
                                        color: const Color(0xFFC084FC)
                                            .withValues(alpha: 0.5),
                                        width: 2,
                                      ),
                                    ),
                                    child: const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text('🎁', style: TextStyle(fontSize: 56)),
                                        SizedBox(height: 10),
                                        Text(
                                          'OFFICIAL NFT',
                                          style: TextStyle(
                                            color: Color(0xFFE9D5FF),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.1,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'AREA PVP ARENA',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '2D Territory Jackpot, Street Fighter 1v1, Mines & Gift Collectibles',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: const Color(0xFFD8B4FE).withValues(alpha: 0.7),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 320,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _statusText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: const Color(0xFFD8B4FE)
                                      .withValues(alpha: 0.8),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                            Text(
                              '${_progress.round()}%',
                              style: const TextStyle(
                                color: Color(0xFFE9D5FF),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: _progress / 100,
                            minHeight: 10,
                            backgroundColor: const Color(0xFF3B0764),
                            color: const Color(0xFFD946EF),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Local Device Storage Encrypted',
                          style: TextStyle(
                            color: const Color(0xFFC084FC).withValues(alpha: 0.6),
                            fontSize: 10,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _finish,
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFF7C3AED),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: const Text(
                            'Enter Arena →',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontFamily: 'monospace',
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}