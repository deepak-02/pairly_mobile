import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairly/core/api/api_client.dart';
import 'package:pairly/core/cache/session_cache.dart';
import 'package:pairly/features/matches/matches_repository.dart';
import 'package:pairly/features/matches/models/match_record.dart';

class _DelayedApi extends Fake implements ApiClient {
  final response = Completer<List<Map<String, dynamic>>>();
  @override
  Future<List<Map<String, dynamic>>> getMatchesArray({Object? cancelToken}) =>
      response.future;
}

void main() {
  late _DelayedApi api;
  late StreamController<List<MatchRecord>> live;
  late MatchesRepository repository;
  final record = MatchRecord.fromRestJson({
    'matchId': 'pair',
    'firstName': 'Riya',
  });
  setUp(() {
    api = _DelayedApi();
    live = StreamController.broadcast();
    repository = MatchesRepository(
      apiClient: api,
      sessionCache: SessionCache.inMemory(),
      realtimeStreamFactory: (_) => live.stream,
    );
  });
  tearDown(() async {
    repository.dispose();
    await live.close();
  });

  test('A slow REST response cannot overwrite a live match', () async {
    final results = <List<MatchRecord>>[];
    final subscription = repository
        .watchMatches(currentUid: 'a')
        .listen(results.add);
    live.add([record, record]);
    await pumpEventQueue();
    expect(results.last, [record]);
    api.response.complete([]);
    await pumpEventQueue();
    expect(repository.currentMatches, [record]);
    await subscription.cancel();
    expect(live.hasListener, isFalse);
  });

  test('Logout ignores late REST data and closes the live listener', () async {
    final subscription = repository
        .watchMatches(currentUid: 'a')
        .listen((_) {});
    repository.clear();
    api.response.complete([record.toCacheJson()]);
    await pumpEventQueue();
    expect(repository.currentMatches, isEmpty);
    expect(live.hasListener, isFalse);
    await subscription.cancel();
  });

  test('REST remains available if live updates fail', () async {
    final first = repository.watchMatches(currentUid: 'a').first;
    live.addError(StateError('offline'));
    api.response.complete([record.toCacheJson()]);
    expect(await first, [record]);
  });
}
