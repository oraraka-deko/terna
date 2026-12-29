import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'ball_escape_audio_stub.dart'
    if (dart.library.js_interop) 'ball_escape_audio_web.dart' as platform_audio;

/// Unified zero-asset audio service for Ball Escape mini-game
class BallEscapeAudioService {
  static bool soundEnabled = true;

  static void toggleSound() {
    soundEnabled = !soundEnabled;
    if (soundEnabled) {
      playClick();
    }
  }

  /// Pitch-escalating sine/triangle note climbing a musical scale per bounce
  static void playBounceChime(int bounceCount) {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.BallEscapeAudioPlatform.playBounceChime(bounceCount);
    } else {
      HapticFeedback.lightImpact();
    }
  }

  /// Filtered sweep chirp when ball cleanly escapes the ring
  static void playGapEscape() {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.BallEscapeAudioPlatform.playGapEscape();
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  /// Major triad arpeggio chime on Win
  static void playWin() {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.BallEscapeAudioPlatform.playWin();
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  /// Deep sub-bass thud on Loss
  static void playLoss() {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.BallEscapeAudioPlatform.playLoss();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  /// Tactical UI click
  static void playClick() {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.BallEscapeAudioPlatform.playClick();
    } else {
      SystemSound.play(SystemSoundType.click);
    }
  }
}
