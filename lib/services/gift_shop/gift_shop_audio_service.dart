import 'package:flutter/foundation.dart';
import 'gift_shop_audio_stub.dart'
    if (dart.library.js_interop) 'gift_shop_audio_web.dart' as audio_impl;

/// Audio synthesizer service for Gift Shop UI interactions.
class GiftShopAudioService {
  static void playTap() {
    if (kIsWeb) {
      audio_impl.playShopBeepWeb(frequency: 600, duration: 0.05, gain: 0.08);
    }
  }

  static void playSwitchTab() {
    if (kIsWeb) {
      audio_impl.playShopBeepWeb(frequency: 750, duration: 0.06, gain: 0.1);
    }
  }

  static void playCoin() {
    if (kIsWeb) {
      audio_impl.playShopCoinWeb();
    }
  }

  static void playSuccess() {
    if (kIsWeb) {
      audio_impl.playShopSuccessWeb();
    }
  }

  static void playBetPlaced() {
    if (kIsWeb) {
      audio_impl.playShopBeepWeb(frequency: 440, duration: 0.12, gain: 0.14);
    }
  }

  static void playBetClosed() {
    if (kIsWeb) {
      audio_impl.playShopBeepWeb(frequency: 220, duration: 0.18, gain: 0.12);
    }
  }

  static void playReelTick() {
    if (kIsWeb) {
      audio_impl.playShopBeepWeb(frequency: 900, duration: 0.02, gain: 0.06);
    }
  }
}

