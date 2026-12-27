import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:path_provider/path_provider.dart';

import '../api/api_client.dart';

/// Each uploaded photo gets a new ID, so a cached file can be reused offline.
class AuthenticatedImageCache {
  AuthenticatedImageCache({
    required this._apiClient,
    this._supportDirectory = getApplicationSupportDirectory,
    this.isOnline,
  });

  static const int _maxMemoryEntries = 30;
  static final RegExp _safeImageId = RegExp(r'^[A-Za-z0-9_-]{3,80}$');

  final ApiClient _apiClient;
  final bool Function()? isOnline;
  final Future<Directory> Function() _supportDirectory;
  final LinkedHashMap<String, Uint8List> _memory = LinkedHashMap();
  final Map<String, Future<Uint8List?>> _inFlight = {};
  final retries = ValueNotifier<int>(0);
  String? _activeUid;
  Directory? _directory;
  CancelToken _session = CancelToken();

  void retryMissing() => retries.value++;

  Future<void> setActiveUid(String? uid) async {
    if (uid == _activeUid) return;
    // Restoring the same session after process death must preserve its files.
    if (_activeUid != null) await clear();
    if (uid == null || uid.isEmpty) return;
    _activeUid = uid;
    final session = _session;
    try {
      final root = await _supportDirectory();
      final safeUid = Uri.encodeComponent(uid).replaceAll('.', '%2E');
      final dir = Directory('${root.path}/pairly_images/$safeUid');
      if (session.isCancelled) return;
      await dir.create(recursive: true);
      if (!session.isCancelled) _directory = dir;
    } catch (_) {
      // Keep the memory cache available if the device cannot write files.
    }
  }

  Uint8List? peekMemory(String imageId) => _memory[imageId];

  // Cache off-screen photos one at a time without delaying the list.
  Future<void> prefetch(String uid, Iterable<String?> ids) async {
    final session = _session;
    for (final id in ids.whereType<String>().toSet()) {
      if (session.isCancelled ||
          uid != _activeUid ||
          isOnline?.call() == false) {
        return;
      }
      await getImage(id);
    }
  }

  Future<Uint8List?> getImage(String imageId) async {
    if (_activeUid == null || !_safeImageId.hasMatch(imageId)) return null;
    final hit = _memory.remove(imageId);
    if (hit != null) return _memory[imageId] = hit;

    final pending = _inFlight[imageId];
    if (pending != null) return pending;

    // The session owns the download. Several cards may share the same photo.
    final future = _loadImage(imageId, _session);
    _inFlight[imageId] = future;
    try {
      return await future;
    } finally {
      if (_inFlight[imageId] == future) _inFlight.remove(imageId);
    }
  }

  Future<Uint8List?> _loadImage(String id, CancelToken session) async {
    final dir = _directory;
    final file = dir == null ? null : File('${dir.path}/$id.webp');
    Uint8List? bytes;
    if (file != null) {
      try {
        bytes = await file.readAsBytes();
      } on FileSystemException {
        // First load or the device has removed the file.
      }
    }

    if (session.isCancelled) return null;
    if (bytes == null || bytes.isEmpty) {
      if (isOnline?.call() == false) return null;
      try {
        final result = await _apiClient.fetchImageBytes(
          id,
          cancelToken: session,
        );
        bytes = result.bytes;
      } catch (_) {
        return null;
      }
      if (session.isCancelled || bytes == null || bytes.isEmpty) return null;

      if (file != null) {
        try {
          // Never expose a partial image if the app closes during a download.
          final temp = File('${file.path}.tmp');
          await temp.writeAsBytes(bytes, flush: true);
          if (session.isCancelled) return null;
          await temp.rename(file.path);
        } on FileSystemException {
          // The downloaded image can still be displayed from memory.
        }
      }
    }

    if (session.isCancelled) return null;
    _memory[id] = bytes;
    if (_memory.length > _maxMemoryEntries) _memory.remove(_memory.keys.first);
    return bytes;
  }

  Future<void> clear() async {
    _session.cancel();
    _session = CancelToken();
    _activeUid = null;
    _directory = null;
    _memory.clear();
    _inFlight.clear();
    try {
      final support = await _supportDirectory();
      final root = Directory('${support.path}/pairly_images');
      if (await root.exists()) await root.delete(recursive: true);
    } catch (_) {
      // Storage may be unavailable during logout.
    }
  }
}
