import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

/// UID-scoped Hive display cache for offline read-only browsing (never stores tokens or DOB).
class SessionCache {
  SessionCache._(this._box);

  static const String _boxName = 'pairly_session_cache';
  static const int _maxCachedDiscover = 50;

  final Box<String>? _box;

  static Future<SessionCache> open() async {
    final box = await Hive.openBox<String>(_boxName);
    return SessionCache._(box);
  }

  factory SessionCache.inMemory() => SessionCache._(null);

  Future<void> _save(String key, String uid, Object data) async {
    if (uid.isEmpty || _box == null) return;
    await _box.put('${key}_$uid', jsonEncode(data));
  }

  Object? _read(String key) {
    final raw = _box?.get(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  Future<void> saveProfile(String uid, Map<String, dynamic> profile) =>
      _save('profile', uid, Map.of(profile)..remove('dob'));

  Map<String, dynamic>? readProfile(String uid) {
    final data = _read('profile_$uid');
    return data is Map<String, dynamic> ? data : null;
  }

  Future<void> saveDiscover(String uid, List<Map<String, dynamic>> profiles) =>
      _save('discover', uid, profiles.take(_maxCachedDiscover).toList());

  Future<void> saveMatches(String uid, List<Map<String, dynamic>> matches) =>
      _save('matches', uid, matches);

  List<Map<String, dynamic>> _readList(String key) {
    final data = _read(key);
    return data is List
        ? data.whereType<Map<String, dynamic>>().toList()
        : const [];
  }

  List<Map<String, dynamic>> readDiscover(String uid) =>
      _readList('discover_$uid');
  List<Map<String, dynamic>> readMatches(String uid) =>
      _readList('matches_$uid');

  Future<void> clearAll() async {
    await _box?.clear();
  }
}
