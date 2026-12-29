import 'package:flutter/foundation.dart';

class NetworkLog {
  const NetworkLog._();

  static void write(String component, String message) {
    final line = '[$component] $message';
    // Always print to console in web or debug so developer can inspect live logs
    debugPrint(line);
    if (kIsWeb) {
      // In web release mode, print ensures output goes to browser DevTools console
      // ignore: avoid_print
      print(line);
    }
  }
}
