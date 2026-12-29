import 'package:terna/core/network/telegram_bridge.dart';
import 'package:terna/core/network/telegram_bridge_stub.dart'
    if (dart.library.js_interop) 'package:terna/core/network/telegram_bridge_web.dart';

final TelegramBridge telegramBridge = createTelegramBridge();
