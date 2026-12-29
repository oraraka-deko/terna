import 'dart:js_interop';
import 'dart:math' as math;

@JS('AudioContext')
extension type AudioContext._(JSObject _) implements JSObject {
  external factory AudioContext();
  external double get currentTime;
  external AudioDestinationNode get destination;
  external OscillatorNode createOscillator();
  external GainNode createGain();
  external JSPromise<JSAny?> resume();
  external String get state;
}

@JS('AudioDestinationNode')
extension type AudioDestinationNode._(JSObject _) implements JSObject {}

@JS('AudioParam')
extension type AudioParam._(JSObject _) implements JSObject {
  external void setValueAtTime(double value, double startTime);
  external void exponentialRampToValueAtTime(double value, double endTime);
  external void linearRampToValueAtTime(double value, double endTime);
}

@JS('GainNode')
extension type GainNode._(JSObject _) implements JSObject {
  external AudioParam get gain;
  external void connect(JSObject destination);
}

@JS('OscillatorNode')
extension type OscillatorNode._(JSObject _) implements JSObject {
  external set type(String value);
  external AudioParam get frequency;
  external void connect(JSObject destination);
  external void start([double when]);
  external void stop([double when]);
}

class BallEscapeAudioPlatform {
  static AudioContext? _ctx;

  static AudioContext? _getOrInitContext() {
    try {
      _ctx ??= AudioContext();
      if (_ctx!.state == 'suspended') {
        _ctx!.resume();
      }
      return _ctx;
    } catch (_) {
      return null;
    }
  }

  /// Pitch-escalating sine/triangle note climbing a musical scale per bounce
  /// 261.63 * pow(2, min(bounces, 24) / 12)
  static void playBounceChime(int bounceCount) {
    try {
      final ctx = _getOrInitContext();
      if (ctx == null) return;
      final now = ctx.currentTime;

      final semitones = math.min(bounceCount, 24);
      final freq = 261.63 * math.pow(2.0, semitones / 12.0);

      final osc = ctx.createOscillator();
      final gain = ctx.createGain();

      osc.type = semitones > 12 ? 'triangle' : 'sine';
      osc.frequency.setValueAtTime(freq.toDouble(), now);

      gain.gain.setValueAtTime(0.24, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.09);

      osc.connect(gain);
      gain.connect(ctx.destination);

      osc.start(now);
      osc.stop(now + 0.095);
    } catch (_) {}
  }

  /// Filtered sweep chirp when ball cleanly escapes the ring
  static void playGapEscape() {
    try {
      final ctx = _getOrInitContext();
      if (ctx == null) return;
      final now = ctx.currentTime;

      final osc = ctx.createOscillator();
      final gain = ctx.createGain();

      osc.type = 'triangle';
      osc.frequency.setValueAtTime(420.0, now);
      osc.frequency.exponentialRampToValueAtTime(1180.0, now + 0.14);

      gain.gain.setValueAtTime(0.22, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.15);

      osc.connect(gain);
      gain.connect(ctx.destination);

      osc.start(now);
      osc.stop(now + 0.16);
    } catch (_) {}
  }

  /// Major triad arpeggio chime on Win (C5, E5, G5, C6)
  static void playWin() {
    try {
      final ctx = _getOrInitContext();
      if (ctx == null) return;
      final now = ctx.currentTime;

      final notes = [523.25, 659.25, 783.99, 1046.50];
      for (int i = 0; i < notes.length; i++) {
        final start = now + (i * 0.075);
        final osc = ctx.createOscillator();
        final gain = ctx.createGain();

        osc.type = 'sine';
        osc.frequency.setValueAtTime(notes[i], start);

        gain.gain.setValueAtTime(0.20, start);
        gain.gain.exponentialRampToValueAtTime(0.001, start + 0.22);

        osc.connect(gain);
        gain.connect(ctx.destination);

        osc.start(start);
        osc.stop(start + 0.24);
      }
    } catch (_) {}
  }

  /// Deep sub-bass thud on Loss (110 Hz -> 45 Hz)
  static void playLoss() {
    try {
      final ctx = _getOrInitContext();
      if (ctx == null) return;
      final now = ctx.currentTime;

      final osc = ctx.createOscillator();
      final gain = ctx.createGain();

      osc.type = 'sawtooth';
      osc.frequency.setValueAtTime(110.0, now);
      osc.frequency.exponentialRampToValueAtTime(45.0, now + 0.28);

      gain.gain.setValueAtTime(0.28, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.30);

      osc.connect(gain);
      gain.connect(ctx.destination);

      osc.start(now);
      osc.stop(now + 0.32);
    } catch (_) {}
  }

  /// Clean tactile tap click
  static void playClick() {
    try {
      final ctx = _getOrInitContext();
      if (ctx == null) return;
      final now = ctx.currentTime;

      final osc = ctx.createOscillator();
      final gain = ctx.createGain();

      osc.type = 'sine';
      osc.frequency.setValueAtTime(800.0, now);
      osc.frequency.exponentialRampToValueAtTime(200.0, now + 0.02);

      gain.gain.setValueAtTime(0.12, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.025);

      osc.connect(gain);
      gain.connect(ctx.destination);

      osc.start(now);
      osc.stop(now + 0.03);
    } catch (_) {}
  }
}
