import 'package:flutter_test/flutter_test.dart';
import 'package:pairly/core/api/api_client.dart';
import 'package:pairly/core/cache/session_cache.dart';
import 'package:pairly/core/errors/app_failure.dart';
import 'package:pairly/features/discover/discover_repository.dart';
import 'package:pairly/features/discover/models/discover_profile.dart';
import 'package:pairly/features/matches/models/match_record.dart';

class _TimeoutApi extends Fake implements ApiClient {
  _TimeoutApi(this.status);
  final Map<String, dynamic> status;
  final paths = <String>[];

  @override
  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
  }) async {
    paths.add('$method $path');
    if (method == 'POST') throw AppFailure.network();
    expect(queryParameters, {'targetUid': 'b'});
    return status;
  }
}

void main() {
  const target = DiscoverProfile(
    uid: 'b',
    firstName: 'Maya',
    age: 26,
    city: 'Kochi',
    gender: 'Female',
    bio: '',
    interests: ['Music'],
  );
  test(
    'A timed-out accept reconciles a saved match without posting twice',
    () async {
      final api = _TimeoutApi({
        'decision': 'accept',
        'matched': true,
        'matchId': 'ab',
        'matchedAt': '2026-12-04T10:00:00Z',
      });
      final published = <MatchRecord>[];
      final repository = DiscoverRepository(
        apiClient: api,
        sessionCache: SessionCache.inMemory(),
        onMutualMatch: published.add,
      );
      final match = await repository.submitDecision(
        target: target,
        decision: DiscoverDecision.accept,
      );
      expect(api.paths, ['POST /decisions', 'GET /decisions/status']);
      expect(match?.matchId, 'ab');
      expect(published.single, match);
    },
  );

  test('A timeout without a saved decision remains retryable', () async {
    final api = _TimeoutApi({'decision': null, 'matched': false});
    final repository = DiscoverRepository(
      apiClient: api,
      sessionCache: SessionCache.inMemory(),
    );
    await expectLater(
      repository.submitDecision(
        target: target,
        decision: DiscoverDecision.decline,
      ),
      throwsA(AppFailure.network()),
    );
  });
}
