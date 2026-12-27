import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/api/api_client.dart';
import '../../core/cache/authenticated_image_cache.dart';
import '../../core/cache/session_cache.dart';
import '../../core/errors/app_failure.dart';
import 'models/match_record.dart';

typedef RealtimeMatchesStreamFactory =
    Stream<List<MatchRecord>> Function(String currentUid);

Stream<List<MatchRecord>> firestoreMatchesStream(String currentUid) {
  return FirebaseFirestore.instance
      .collection('matches')
      .where('participantIds', arrayContains: currentUid)
      .orderBy('matchedAt', descending: true)
      .snapshots(includeMetadataChanges: true)
      .where((snapshot) => !snapshot.metadata.isFromCache)
      .map(
        (snapshot) => snapshot.docs
            .map(
              (doc) =>
                  MatchRecord.fromFirestoreDoc(doc.id, doc.data(), currentUid),
            )
            .where((record) => record.matchId.isNotEmpty)
            .toList(growable: false),
      );
}

class MatchesRepository {
  MatchesRepository({
    required this._apiClient,
    required this._sessionCache,
    this._imageCache,
    this._realtimeStreamFactory,
  });

  final ApiClient _apiClient;
  final SessionCache _sessionCache;
  final AuthenticatedImageCache? _imageCache;
  final RealtimeMatchesStreamFactory? _realtimeStreamFactory;

  final Map<String, MatchRecord> _byId = <String, MatchRecord>{};

  StreamController<List<MatchRecord>>? _updates;
  String? _activeUid;
  int _revision = 0;

  List<MatchRecord> get currentMatches {
    final sorted = _byId.values.toList()
      ..sort((a, b) => b.matchedAt.compareTo(a.matchedAt));
    return List.unmodifiable(sorted);
  }

  Stream<List<MatchRecord>> watchMatches({required String currentUid}) {
    if (_activeUid != null && _activeUid != currentUid) _byId.clear();
    _activeUid = currentUid;
    unawaited(_updates?.close());
    final updates = StreamController<List<MatchRecord>>();
    _updates = updates;
    StreamSubscription<List<MatchRecord>>? live;
    updates.onListen = () {
      final cached = _sessionCache.readMatches(currentUid);
      for (final row in cached) {
        final match = MatchRecord.fromRestJson(row);
        if (match.matchId.isNotEmpty) {
          _byId.putIfAbsent(match.matchId, () => match);
        }
      }
      if (_byId.isNotEmpty) updates.add(currentMatches);
      // Subscribe before starting REST so a slow response cannot replace a newer match.
      try {
        live = _realtimeStreamFactory
            ?.call(currentUid)
            .listen(
              (matches) {
                if (updates == _updates) _replace(matches);
              },
              onError: (Object error) {
                debugPrint("Live matches unavailable. Using REST results.");
              },
            );
      } catch (_) {
        debugPrint("Could not subscribe to live matches.");
      }
      unawaited(refresh());
    };
    updates.onCancel = () async {
      if (updates == _updates) _updates = null;
      await live?.cancel();
    };
    return updates.stream;
  }

  // Refresh the REST snapshot without replacing the Firestore subscription.
  Future<void> refresh() async {
    final updates = _updates;
    if (updates == null) return;
    final revision = ++_revision;
    try {
      final rows = await _apiClient.getMatchesArray();
      if (updates == _updates && revision == _revision) {
        _replace(rows.map(MatchRecord.fromRestJson).toList());
      }
    } catch (error) {
      if (updates == _updates && revision == _revision) {
        updates.addError(error is AppFailure ? error : AppFailure.server());
      }
    }
  }

  void _replace(List<MatchRecord> matches) {
    _byId.clear();
    for (final match in matches) {
      if (match.matchId.isNotEmpty) _byId[match.matchId] = match;
    }
    _publish();
  }

  void _publish() {
    _revision++;
    final matches = currentMatches;
    _updates?.add(matches);
    final uid = _activeUid;
    if (uid != null) {
      unawaited(_imageCache?.prefetch(uid, matches.map((m) => m.imageId)));
      unawaited(
        _sessionCache.saveMatches(
          uid,
          matches.map((m) => m.toCacheJson()).toList(),
        ),
      );
    }
  }

  void addMatch(MatchRecord match) {
    if (match.matchId.isEmpty || _byId.containsKey(match.matchId)) return;
    _byId[match.matchId] = match;
    _publish();
  }

  void resetMatches() {
    _byId.clear();
    _publish();
  }

  void clear() {
    _activeUid = null;
    _byId.clear();
    _updates?.add(const []);
    unawaited(_updates?.close());
    _updates = null;
  }

  void dispose() => clear();
}
