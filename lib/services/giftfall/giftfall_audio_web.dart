// lib/services/giftfall/giftfall_audio_web.dart
import 'dart:js_interop';
import 'dart:math' as math;

@JS('AudioContext')
extension type _AudioContext._(JSObject _) implements JSObject {
  external factory _AudioContext();
  external double get currentTime;
  external JSObject get destination;
  external String get state;
  external JSPromise<JSAny?> resume();
  external _OscillatorNode createOscillator();
  external _GainNode createGain();
}

@JS('AudioParam')
extension type _AudioParam._(JSObject _) implements JSObject {
  external void setValueAtTime(double value, double startTime);
  external void exponentialRampToValueAtTime(double value, double endTime);
}

@JS('GainNode')
extension type _GainNode._(JSObject _) implements JSObject {
  external _AudioParam get gain;
  external void connect(JSObject destination);
}

@JS('OscillatorNode')
extension type _OscillatorNode._(JSObject _) implements JSObject {
  external set type(String value);
  external _AudioParam get frequency;
  external void connect(JSObject destination);
  external void start([double when]);
  external void stop([double when]);
}

class GiftfallAudioPlatform {
  static _AudioContext? _ctx;

  static _AudioContext? _ensureCtx() {
    try {
      _ctx ??= _AudioContext();
      if (_ctx!.state == 'suspended') _ctx!.resume();
      return _ctx;
    } catch (_) {
      return null;
    }
  }

  static void _tone({
    required String type,
    required double startFreq,
    required double endFreq,
    required double duration,
    required double gainPeak,
    double delay = 0,
  }) {
    final ctx = _ensureCtx();
    if (ctx == null) return;
    final t0 = ctx.currentTime + delay;
    final t1 = t0 + duration;

    final osc = ctx.createOscillator();
    final gain = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(startFreq, t0);
    osc.frequency.exponentialRampToValueAtTime(math.max(20, endFreq), t1);

    gain.gain.setValueAtTime(0.001, t0);
    gain.gain.exponentialRampToValueAtTime(gainPeak, t0 + 0.012);
    gain.gain.exponentialRampToValueAtTime(0.0008, t1);

    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(t0);
    osc.stop(t1 + 0.01);
  }

  static void click() =>
      _tone(type: 'sine', startFreq: 720, endFreq: 360, duration: 0.045, gainPeak: 0.12);

  static void spinStart() {
    _tone(type: 'triangle', startFreq: 210, endFreq: 520, duration: 0.14, gainPeak: 0.16);
  }

  static void tileLand(int col) {
    final pitch = 150.0 + col * 24.0;
    _tone(type: 'triangle', startFreq: pitch, endFreq: 72, duration: 0.075, gainPeak: 0.14);
  }

  static void scatterHit(int count) {
    final base = 540.0 + (count.clamp(1, 6) * 90.0);
    _tone(type: 'sine', startFreq: base, endFreq: base * 1.45, duration: 0.22, gainPeak: 0.2);
  }

  static void tumblePop(int comboIndex) {
    final scale = math.pow(1.08, comboIndex.clamp(0, 8)).toDouble();
    _tone(type: 'triangle', startFreq: 440 * scale, endFreq: 880 * scale, duration: 0.13, gainPeak: 0.18);
  }

  static void multiplierCharge(int value) {
    final boost = (value.clamp(2, 500) / 500) * 420;
    _tone(type: 'sawtooth', startFreq: 380 + boost, endFreq: 1120 + boost, duration: 0.26, gainPeak: 0.14);
  }

  static void bonusTrigger() {
    const notes = [523.25, 659.25, 783.99, 1046.5, 1318.5];
    for (var i = 0; i < notes.length; i++) {
      _tone(
        type: 'triangle',
        startFreq: notes[i],
        endFreq: notes[i] * 1.03,
        duration: 0.24,
        gainPeak: 0.18,
        delay: i * 0.075,
      );
    }
  }

  static void bigWin() {
    const notes = [440.0, 554.37, 659.25, 880.0, 1108.73];
    for (var i = 0; i < notes.length; i++) {
      _tone(
        type: 'sine',
        startFreq: notes[i],
        endFreq: notes[i] * 1.12,
        duration: 0.35,
        gainPeak: 0.2,
        delay: i * 0.08,
      );
    }
  }
}