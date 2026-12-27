import 'dart:async';

import '../../core/api/api_client.dart';
import '../../core/cache/authenticated_image_cache.dart';
import '../../core/cache/session_cache.dart';
import '../../core/errors/app_failure.dart';
import '../matches/models/match_record.dart';
import 'models/discover_profile.dart';

/// Paginated response returned by `GET /profiles/discover`.
class DiscoverPage {
  const DiscoverPage({
    required this.profiles,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<DiscoverProfile> profiles;
  final String? nextCursor;
  final bool hasMore;
}

class DiscoverRepository {
  DiscoverRepository({
    required this._apiClient,
    required this._sessionCache,
    this._imageCache,
    this._onMutualMatch,
  });

  final ApiClient _apiClient;
  final SessionCache _sessionCache;
  final AuthenticatedImageCache? _imageCache;
  final void Function(MatchRecord match)? _onMutualMatch;

  Future<void> resetDecisions(String uid) async {
    await _apiClient.request(
      'POST',
      '/decisions/reset',
      data: {'confirm': true},
    );
    await Future.wait([
      _sessionCache.saveDiscover(uid, []),
      _sessionCache.saveMatches(uid, []),
    ]);
  }

  Future<DiscoverPage> fetchProfiles({
    required String currentUid,
    int limit = 20,
    String? cursor,
  }) async {
    try {
      final data = await _apiClient.request(
        'GET',
        '/profiles/discover',
        queryParameters: {
          'limit': limit,
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        },
      );
      final rawList = data['profiles'];
      final profiles = rawList is List
          ? rawList
                .whereType<Map>()
                .map(
                  (item) =>
                      DiscoverProfile.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList(growable: false)
          : const <DiscoverProfile>[];

      if (cursor == null) {
        unawaited(
          _imageCache?.prefetch(currentUid, profiles.map((p) => p.imageId)),
        );
        await _sessionCache.saveDiscover(
          currentUid,
          profiles.map((p) => p.toCacheJson()).toList(growable: false),
        );
      }

      return DiscoverPage(
        profiles: profiles,
        nextCursor: data['nextCursor'] as String?,
        hasMore: data['hasMore'] == true,
      );
    } on AppFailure catch (failure) {
      if (failure.type == FailureType.network && cursor == null) {
        final cached = _sessionCache.readDiscover(currentUid);
        if (cached.isNotEmpty) {
          return DiscoverPage(
            profiles: cached
                .map(DiscoverProfile.fromJson)
                .toList(growable: false),
            nextCursor: null,
            hasMore: false,
          );
        }
      }
      rethrow;
    }
  }

  /// A successful decision removes the card. Only a confirmed match has a payload.
  Future<MatchRecord?> submitDecision({
    required DiscoverProfile target,
    required DiscoverDecision decision,
  }) async {
    Map<String, dynamic> data;
    try {
      data = await _apiClient.request(
        'POST',
        '/decisions',
        data: {'targetUid': target.uid, 'decision': decision.name},
      );
    } on AppFailure catch (failure) {
      if (failure.statusCode == 409 && failure.code == 'DECISION_CONFLICT') {
        return null;
      }
      if (failure.type != FailureType.network) rethrow;
      // A timeout can happen after Firestore committed. Check before restoring the card.
      try {
        data = await _apiClient.request(
          'GET',
          '/decisions/status',
          queryParameters: {'targetUid': target.uid},
        );
      } catch (_) {
        throw failure;
      }
      if (data['decision'] == null) rethrow;
    }

    if (data['matched'] != true) return null;
    final match = MatchRecord(
      matchId: (data['matchId'] as String?) ?? '${target.uid}_match',
      firstName: target.firstName,
      age: target.age,
      city: target.city,
      imageId: target.imageId,
      imageUrl: target.imageUrl,
      matchedAt:
          DateTime.tryParse(data['matchedAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
    _onMutualMatch?.call(match);
    return match;
  }
}
