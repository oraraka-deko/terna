// lib/services/giftfall/giftfall_audio_service.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'giftfall_audio_stub.dart'
    if (dart.library.js_interop) 'giftfall_audio_web.dart' as platform_audio;

class GiftfallAudioService {
  static bool soundEnabled = true;

  static void toggleSound() {
    soundEnabled = !soundEnabled;
    if (soundEnabled) click();
  }

  static void click() {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.GiftfallAudioPlatform.click();
    } else {
      SystemSound.play(SystemSoundType.click);
    }
  }

  static void spinStart() {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.GiftfallAudioPlatform.spinStart();
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  static void tileLand(int col) {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.GiftfallAudioPlatform.tileLand(col);
    } else {
      HapticFeedback.selectionClick();
    }
  }

  static void scatterHit(int count) {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.GiftfallAudioPlatform.scatterHit(count);
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  static void tumblePop(int comboIndex) {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.GiftfallAudioPlatform.tumblePop(comboIndex);
    } else {
      HapticFeedback.lightImpact();
    }
  }

  static void multiplierCharge(int value) {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.GiftfallAudioPlatform.multiplierCharge(value);
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  static void bonusTrigger() {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.GiftfallAudioPlatform.bonusTrigger();
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  static void bigWin() {
    if (!soundEnabled) return;
    if (kIsWeb) {
      platform_audio.GiftfallAudioPlatform.bigWin();
    } else {
      HapticFeedback.heavyImpact();
    }
  }
}