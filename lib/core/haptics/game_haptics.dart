import 'package:flutter/services.dart';

class GameHaptics {
  const GameHaptics._();

  static bool enabled = true;

  static Future<void> light() async {
    if (enabled) {
      await HapticFeedback.lightImpact();
    }
  }

  static Future<void> medium() async {
    if (enabled) {
      await HapticFeedback.mediumImpact();
    }
  }

  static Future<void> heavy() async {
    if (enabled) {
      await HapticFeedback.heavyImpact();
    }
  }

  static Future<void> select() async {
    if (enabled) {
      await HapticFeedback.selectionClick();
    }
  }
}
