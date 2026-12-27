import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairly/theme/theme_cubit.dart';
import 'package:pairly/core/cache/local_preferences.dart';
import 'package:pairly/core/config/app_config.dart';
import 'package:pairly/core/errors/app_failure.dart';
import 'package:pairly/utils/input_validators.dart';
import 'package:pairly/features/auth/models/auth_user.dart';
import 'package:pairly/features/discover/discover_repository.dart';
import 'package:pairly/features/discover/models/discover_profile.dart';
import 'package:pairly/features/discover/bloc/discover_bloc.dart';
import 'package:pairly/features/matches/matches_repository.dart';
import 'package:pairly/features/matches/models/match_record.dart';
import 'package:pairly/features/matches/bloc/matches_bloc.dart';
import 'package:pairly/features/profile/models/user_profile.dart';

class _FakeMatchesRepository implements MatchesRepository {
  @override
  void resetMatches() => clear();

  int refreshCount = 0;
  @override
  Future<void> refresh() async {
    refreshCount++;
  }

  final List<MatchRecord> _matches = [];
  final StreamController<List<MatchRecord>> _ctrl =
      StreamController<List<MatchRecord>>.broadcast();

  @override
  List<MatchRecord> get currentMatches => List.unmodifiable(
    List<MatchRecord>.of(_matches)
      ..sort((a, b) => b.matchedAt.compareTo(a.matchedAt)),
  );

  @override
  Stream<List<MatchRecord>> watchMatches({required String currentUid}) async* {
    yield currentMatches;
    yield* _ctrl.stream;
  }

  @override
  void addMatch(MatchRecord match) {
    if (_matches.any((m) => m.matchId == match.matchId)) return;
    _matches.add(match);
    if (!_ctrl.isClosed) _ctrl.add(currentMatches);
  }

  @override
  void clear() {
    _matches.clear();
    if (!_ctrl.isClosed) _ctrl.add(const []);
  }

  @override
  void dispose() {
    if (!_ctrl.isClosed) _ctrl.close();
  }
}

class _FakeDiscoverRepository implements DiscoverRepository {
  @override
  Future<void> resetDecisions(String uid) async {}

  _FakeDiscoverRepository({
    required this.pageProfiles,
    this.preAcceptedUids = const {},
    this.delay = Duration.zero,
    this.onMutualMatch,
  });

  final List<DiscoverProfile> pageProfiles;
  final Set<String> preAcceptedUids;
  final Duration delay;
  final void Function(MatchRecord match)? onMutualMatch;
  final Set<String> _decided = {};

  @override
  Future<DiscoverPage> fetchProfiles({
    required String currentUid,
    int limit = 20,
    String? cursor,
  }) async {
    await Future<void>.delayed(delay);
    final items = pageProfiles
        .where((p) => p.uid != currentUid && !_decided.contains(p.uid))
        .toList(growable: false);
    return DiscoverPage(profiles: items, nextCursor: null, hasMore: false);
  }

  @override
  Future<MatchRecord?> submitDecision({
    required DiscoverProfile target,
    required DiscoverDecision decision,
  }) async {
    await Future<void>.delayed(delay);
    _decided.add(target.uid);
    MatchRecord? match;
    if (decision == DiscoverDecision.accept &&
        preAcceptedUids.contains(target.uid)) {
      match = MatchRecord(
        matchId: 'pair_${target.uid}',
        firstName: target.firstName,
        age: target.age,
        city: target.city,
        imageId: target.imageId,
        imageUrl: target.imageUrl,
        matchedAt: DateTime.now(),
      );
      onMutualMatch?.call(match);
    }
    return match;
  }
}

void main() {
  group('InputValidators (UTC aligned)', () {
    test('enforces exact 18th birthday boundary', () {
      final ref = DateTime.utc(2026, 12, 24);
      expect(
        InputValidators.validateDateOfBirth(
          DateTime.utc(2008, 12, 24),
          referenceDate: ref,
        ),
        isNull,
      );
      expect(
        InputValidators.validateDateOfBirth(
          DateTime.utc(2008, 12, 25),
          referenceDate: ref,
        ),
        contains('age 17'),
      );
      expect(
        InputValidators.validateDateOfBirth(
          DateTime.utc(2027, 1, 1),
          referenceDate: ref,
        ),
        contains('future'),
      );
    });

    test('validates email, password strength, and confirmation', () {
      expect(InputValidators.validateEmail('user@example.com'), isNull);
      expect(InputValidators.validateEmail('bad-email'), isNotNull);
      expect(InputValidators.validateSignUpPassword('Pairly2026'), isNull);
      expect(InputValidators.validateSignUpPassword('short1'), isNotNull);
      expect(InputValidators.validateSignUpPassword('lettersonly'), isNotNull);
      expect(
        InputValidators.validateConfirmPassword('Pairly2026', 'other'),
        isNotNull,
      );
    });
  });

  group('Backend DTO parsing & helpers', () {
    test('parses AppFailure from backend error envelope', () {
      final failure = AppFailure.fromBackendError(400, {
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Please check inputs.',
          'details': [
            {'field': 'dob', 'message': 'Must be 18+'},
          ],
        },
      });
      expect(failure.type, FailureType.validation);
      expect(failure.code, 'VALIDATION_ERROR');
      expect(failure.fieldErrors['dob'], 'Must be 18+');
    });

    test('extracts imageId and rewrites localhost origin for emulator', () {
      const raw = 'http://localhost:5000/images/profile?imageId=img_abc123';
      expect(AppConfig.extractImageId(raw), 'img_abc123');
      final resolved = AppConfig.resolveImageUrl(raw);
      expect(resolved, contains('/images/profile?imageId=img_abc123'));
    });

    test('parses AuthUser, UserProfile, DiscoverProfile, and MatchRecord', () {
      final authUser = AuthUser.fromBackend({
        'uid': 'u1',
        'email': 'u1@example.com',
        'profileComplete': false,
      });
      expect(authUser.uid, 'u1');
      expect(authUser.dateOfBirth, isNull);
      expect(authUser.profileComplete, isFalse);

      final profile = UserProfile.fromJson({
        'uid': 'u1',
        'fullName': 'Maya Nair',
        'dob': '1999-05-14',
        'age': 27,
        'gender': 'Female',
        'city': 'Kochi',
        'bio': 'Coffee lover',
        'interests': ['Coffee'],
        'imageId': 'img_123',
        'imageUrl': 'http://localhost:5000/images/profile?imageId=img_123',
        'profileComplete': true,
      });
      expect(profile.firstName, 'Maya');
      expect(profile.gender, 'Female');
      expect(profile.toCacheJson().containsKey('dob'), isFalse);

      final card = DiscoverProfile.fromJson({
        'uid': 'u2',
        'firstName': 'Aarav',
        'age': 27,
        'gender': 'Male',
        'city': 'Kochi',
        'bio': 'Hiking',
        'interests': ['Hiking'],
        'imageUrl': null,
      });
      expect(card.imageId, isNull);
      expect(card.gender, 'Male');

      final match = MatchRecord.fromRestJson({
        'matchId': 'pair_12',
        'firstName': 'Aarav',
        'age': 27,
        'city': 'Kochi',
        'image': 'http://localhost:5000/images/profile?imageId=img_456',
        'matchedAt': '2026-12-25T10:30:00.000Z',
      });
      expect(match.imageId, 'img_456');
      expect(match.matchId, 'pair_12');
    });
  });

  test('ThemeCubit defaults to system and updates mode', () async {
    final cubit = ThemeCubit(preferences: LocalPreferences.inMemory());
    expect(cubit.state, ThemeMode.system);
    await cubit.setThemeMode(ThemeMode.dark);
    expect(cubit.state, ThemeMode.dark);
    await cubit.close();
  });

  test(
    'Rapid consecutive swipes preserve every decision and mutual match',
    () async {
      final fixtures = [
        const DiscoverProfile(
          uid: 'u_aarav',
          firstName: 'Aarav',
          age: 27,
          gender: 'Male',
          city: 'Kochi',
          bio: 'Trail runner',
          interests: ['Hiking'],
        ),
        const DiscoverProfile(
          uid: 'u_meera',
          firstName: 'Meera',
          age: 26,
          gender: 'Female',
          city: 'Thrissur',
          bio: 'Reader',
          interests: ['Books'],
        ),
        const DiscoverProfile(
          uid: 'u_nikhil',
          firstName: 'Nikhil',
          age: 29,
          gender: 'Male',
          city: 'Kozhikode',
          bio: 'Cook',
          interests: ['Cooking'],
        ),
      ];

      final matchesRepo = _FakeMatchesRepository();
      final discoverRepo = _FakeDiscoverRepository(
        pageProfiles: fixtures,
        preAcceptedUids: const {'u_aarav'},
        delay: const Duration(milliseconds: 20),
        onMutualMatch: matchesRepo.addMatch,
      );
      final matchesBloc = MatchesBloc(repository: matchesRepo)
        ..add(MatchesSubscriptionRequested(currentUid: 'u_me'));
      final discoverBloc = DiscoverBloc(repository: discoverRepo)
        ..add(DiscoverLoadRequested(currentUid: 'u_me'));

      await Future.wait([
        matchesBloc.stream.firstWhere((s) => s is MatchesLoaded),
        discoverBloc.stream.firstWhere((s) => s is DiscoverLoaded),
      ]);

      final done = discoverBloc.stream.firstWhere(
        (s) =>
            s is DiscoverLoaded &&
            !s.isSavingDecisions &&
            s.profiles.length == 1,
      );
      discoverBloc
        ..add(
          DiscoverDecisionRequested(
            currentUid: 'u_me',
            target: fixtures[0],
            decision: DiscoverDecision.accept,
          ),
        )
        ..add(
          DiscoverDecisionRequested(
            currentUid: 'u_me',
            target: fixtures[1],
            decision: DiscoverDecision.decline,
          ),
        );
      await done;

      final loaded = discoverBloc.state as DiscoverLoaded;
      expect(loaded.filteredProfiles.single.firstName, 'Nikhil');
      expect(matchesRepo.currentMatches.map((m) => m.firstName), ['Aarav']);
      expect(loaded.latestMatch?.firstName, 'Aarav');

      // Duplicate match insertion must stay idempotent.
      matchesRepo.addMatch(loaded.latestMatch!);
      expect(matchesRepo.currentMatches.length, 1);

      await discoverBloc.close();
      await matchesBloc.close();
      matchesRepo.dispose();
    },
  );
}
