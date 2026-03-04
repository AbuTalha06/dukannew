import 'package:flutter/foundation.dart';

class AppLogger {
  static void log(String message) {
    if (kDebugMode) {
      // ignore: avoid_print
      print(message);
    }
  }
}
