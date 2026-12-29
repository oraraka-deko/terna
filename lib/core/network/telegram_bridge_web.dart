// import 'package:flutter_telegram_miniapp/flutter_telegram_miniapp.dart';
import 'package:terna/core/network/telegram_bridge.dart';
import 'package:terna/core/network/network_log.dart';

class WebTelegramBridge implements TelegramBridge {
  @override
  String get initData {
    try {
  //    return WebApp().initData;
  return '';
    } catch (error) {
      NetworkLog.write(
        'TelegramBridge',
        'Could not read initData (${error.runtimeType})',
      );
      return '';
    }
  }

  @override
  dynamic get user {
    try {
   //   return WebApp().initDataUnsafe.user;
    } catch (error) {
      NetworkLog.write(
        'TelegramBridge',
        'Could not read user (${error.runtimeType})',
      );
      return null;
    }
  }
}

TelegramBridge createTelegramBridge() => WebTelegramBridge();
