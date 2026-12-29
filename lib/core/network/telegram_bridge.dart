/// Abstract interface to decouple platform Telegram WebApp retrieval
abstract class TelegramBridge {
  String get initData;
  dynamic get user;
}

class DefaultTelegramBridge implements TelegramBridge {
  @override
  String get initData => '';

  @override
  dynamic get user => null;
}
