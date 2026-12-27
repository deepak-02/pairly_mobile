import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Persists device-level preferences (theme mode, onboarding hints) separately from user cache.
class LocalPreferences {
  LocalPreferences._(this._box);

  static const String _boxName = 'pairly_preferences';
  static const String _themeModeKey = 'theme_mode';
  static const String _swipeTutorialSeenKey = 'swipe_tutorial_seen';

  final Box<String>? _box;
  bool _inMemorySwipeTutorialSeen = false;

  static Future<LocalPreferences> open() async {
    await Hive.initFlutter();
    final box = await Hive.openBox<String>(_boxName);
    return LocalPreferences._(box);
  }

  /// Creates an in-memory instance for widget and unit tests.
  factory LocalPreferences.inMemory({bool swipeTutorialSeen = false}) {
    final prefs = LocalPreferences._(null);
    prefs._inMemorySwipeTutorialSeen = swipeTutorialSeen;
    return prefs;
  }

  ThemeMode readThemeMode() {
    final raw = _box?.get(_themeModeKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  /// Writes the selected ThemeMode so it survives cold restarts.
  Future<void> saveThemeMode(ThemeMode mode) async {
    final box = _box;
    if (box == null) return;
    await box.put(_themeModeKey, mode.name);
  }

  /// Returns true once the user has dismissed the first-time Discover swipe tutorial.
  bool hasSeenSwipeTutorial() {
    final box = _box;
    if (box == null) return _inMemorySwipeTutorialSeen;
    return box.get(_swipeTutorialSeenKey) == 'true';
  }

  /// Marks the first-time Discover swipe tutorial as completed across restarts.
  Future<void> markSwipeTutorialSeen() async {
    _inMemorySwipeTutorialSeen = true;
    final box = _box;
    if (box == null) return;
    await box.put(_swipeTutorialSeenKey, 'true');
  }
}
