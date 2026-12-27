import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pairly/core/bloc/connectivity_cubit.dart';
import 'package:pairly/features/profile/bloc/profile_bloc.dart';
import 'package:pairly/features/profile/widgets/profile_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pairly/main.dart';
import 'package:pairly/core/cache/local_preferences.dart';
import 'package:pairly/features/auth/auth_repository.dart';
import 'package:pairly/features/auth/models/auth_user.dart';
import 'package:pairly/features/discover/discover_repository.dart';
import 'package:pairly/features/discover/models/discover_profile.dart';
import 'package:pairly/features/matches/matches_repository.dart';
import 'package:pairly/features/matches/models/match_record.dart';
import 'package:pairly/features/profile/profile_repository.dart';
import 'package:pairly/features/profile/models/user_profile.dart';
import 'package:pairly/widgets/pairly_avatar.dart';

class _TestAuthRepo implements AuthRepository {
  AuthUser? _user;

  @override
  Future<AuthUser?> restoreSession() async => _user;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    _user = AuthUser(
      uid: 'test_maya',
      email: email,
      dateOfBirth: DateTime.utc(1999, 5, 14),
      profileComplete: true,
    );
    return _user!;
  }

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
    required DateTime dateOfBirth,
  }) async {
    _user = AuthUser(
      uid: 'test_new',
      email: email,
      dateOfBirth: dateOfBirth,
      profileComplete: false,
    );
    return _user!;
  }

  @override
  Future<AuthUser> markProfileComplete() async {
    _user = _user!.copyWith(profileComplete: true);
    return _user!;
  }

  @override
  Future<void> signOut() async => _user = null;
}

class _TestProfileRepo implements ProfileRepository {
  UserProfile _profile = UserProfile(
    uid: 'test_maya',
    fullName: 'Maya Nair',
    age: 27,
    dateOfBirth: DateTime.utc(1999, 5, 14),
    gender: 'Female',
    city: 'Kochi',
    bio: 'Coffee and books.',
    interests: const ['Coffee', 'Books'],
    profileComplete: true,
  );

  @override
  Future<UserProfile> fetchProfile({required String uid}) async => _profile;

  @override
  Future<UserProfile> createProfile({
    required String fullName,
    DateTime? dateOfBirth,
    required String gender,
    required String city,
    required String bio,
    required List<String> interests,
  }) async {
    _profile = UserProfile(
      uid: 'test_new',
      fullName: fullName,
      age: 25,
      dateOfBirth: dateOfBirth,
      gender: gender,
      city: city,
      bio: bio,
      interests: interests,
      profileComplete: true,
    );
    return _profile;
  }

  @override
  Future<UserProfile> updateProfile({
    required String fullName,
    required String gender,
    required String city,
    required String bio,
    required List<String> interests,
  }) async {
    _profile = _profile.copyWith(
      fullName: fullName,
      gender: gender,
      city: city,
      bio: bio,
      interests: interests,
    );
    return _profile;
  }

  @override
  Future<UploadedImageResult> uploadImage({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) async => const UploadedImageResult(imageId: 'img_test', imageUrl: null);

  @override
  Future<void> removeImage() async {}

  @override
  void clear() {}
}

class _TestMatchesRepo implements MatchesRepository {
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
  List<MatchRecord> get currentMatches => List.unmodifiable(_matches);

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

class _TestDiscoverRepo implements DiscoverRepository {
  @override
  Future<void> resetDecisions(String uid) async {
    _decided.clear();
  }

  _TestDiscoverRepo({required this.onMutualMatch});

  final void Function(MatchRecord match) onMutualMatch;
  int fetchCount = 0;
  final Set<String> _decided = {};

  static const _items = [
    DiscoverProfile(
      uid: 'u_aarav',
      firstName: 'Aarav',
      age: 27,
      gender: 'Male',
      city: 'Kochi',
      bio: 'Pour-over coffee.',
      interests: ['Coffee'],
    ),
    DiscoverProfile(
      uid: 'u_meera',
      firstName: 'Meera',
      age: 26,
      gender: 'Female',
      city: 'Thrissur',
      bio: 'Book lover.',
      interests: ['Books'],
    ),
  ];

  @override
  Future<DiscoverPage> fetchProfiles({
    required String currentUid,
    int limit = 20,
    String? cursor,
  }) async {
    fetchCount++;
    return DiscoverPage(
      profiles: _items.where((p) => !_decided.contains(p.uid)).toList(),
      nextCursor: null,
      hasMore: false,
    );
  }

  @override
  Future<MatchRecord?> submitDecision({
    required DiscoverProfile target,
    required DiscoverDecision decision,
  }) async {
    _decided.add(target.uid);
    MatchRecord? match;
    if (decision == DiscoverDecision.accept && target.uid == 'u_aarav') {
      match = MatchRecord(
        matchId: 'pair_test',
        firstName: target.firstName,
        age: target.age,
        city: target.city,
        matchedAt: DateTime.now(),
      );
      onMutualMatch(match);
    }
    return match;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Avatar crops a portrait without decoding it as a square', (
    tester,
  ) async {
    final bytes = await tester.runAsync(() async {
      final portrait = await createTestImage(width: 320, height: 640);
      final png = await portrait.toByteData(format: ui.ImageByteFormat.png);
      portrait.dispose();
      return png!.buffer.asUint8List();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: PairlyAvatar(
            size: 80,
            localBytes: bytes,
            semanticLabel: 'Photo',
          ),
        ),
      ),
    );

    final photo = tester.widget<Image>(find.byType(Image));
    expect(tester.getSize(find.byType(PairlyAvatar)), const Size.square(80));
    expect(photo.fit, BoxFit.cover);
    expect(photo.alignment, Alignment.center);
    expect((photo.image as ResizeImage).height, isNull);
  });

  for (final editing in [false, true]) {
    testWidgets(
      'Profile form saves ${editing ? "edits" : "onboarding"} through the BLoC',
      (tester) async {
        final repo = _TestProfileRepo();
        final dob = DateTime.utc(1999, 5, 14);
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => ConnectivityCubit()),
              BlocProvider(create: (_) => ProfileBloc(repository: repo)),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: editing
                      ? ProfileForm.edit(
                          profile: repo._profile,
                          isSaving: false,
                          age: 27,
                        )
                      : ProfileForm.create(
                          dateOfBirth: dob,
                          photo: null,
                          isSaving: false,
                          age: 27,
                        ),
                ),
              ),
            ),
          ),
        );
        if (editing) expect(find.text('Maya Nair'), findsOneWidget);
        for (final label in [
          'Female',
          'Male',
          'Non-binary',
          'Dancing',
          'Gardening',
          'Gaming',
          'Badminton',
        ]) {
          expect(find.text(label), findsOneWidget);
        }
        await tester.ensureVisible(find.text('Male'));
        await tester.tap(find.text('Male'));
        await tester.pumpAndSettle();
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'Riya Paul');
        await tester.enterText(fields.at(1), 'Kochi');
        await tester.enterText(fields.at(2), 'I like photography and travel.');
        await tester.ensureVisible(find.text('Badminton'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Badminton'));
        await tester.pumpAndSettle();
        final save = find.text(
          editing ? 'Save Profile' : 'Save & Start Discovering',
        );
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(repo._profile.fullName, 'Riya Paul');
        expect(repo._profile.gender, 'Male');
        expect(repo._profile.uid, editing ? 'test_maya' : 'test_new');
        expect(repo._profile.dateOfBirth, dob);
        expect(
          repo._profile.interests,
          editing
              ? ['Coffee', 'Books', 'Badminton']
              : ['Coffee', 'Photography', 'Books', 'Badminton'],
        );
      },
    );
  }

  testWidgets(
    'Full connected UI flow: login, match celebration, matches, profile, dark mode',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 3, 884 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final matchesRepo = _TestMatchesRepo();
      addTearDown(matchesRepo.dispose);

      final discover = _TestDiscoverRepo(onMutualMatch: matchesRepo.addMatch);
      await tester.pumpWidget(
        PairlyApp(
          preferences: LocalPreferences.inMemory(swipeTutorialSeen: true),
          authRepository: _TestAuthRepo(),
          profileRepository: _TestProfileRepo(),
          discoverRepository: discover,
          matchesRepository: matchesRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'maya@example.com');
      await tester.enterText(fields.at(1), 'Pairly2026');
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Aarav, 27'), findsOneWidget);
      final before = discover.fetchCount;
      await tester.drag(find.text('Aarav, 27'), const Offset(0, 180));
      await tester.pumpAndSettle();
      expect(discover.fetchCount, before);
      expect(discover._decided, isEmpty);
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      expect(find.text("It's a match!"), findsOneWidget);

      await tester.tap(find.text('View Matches'));
      await tester.pumpAndSettle();
      expect(find.text('My Matches'), findsOneWidget);
      expect(find.text('Aarav, 27'), findsOneWidget);

      await tester.drag(find.text('Aarav, 27'), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(matchesRepo.refreshCount, 1);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Maya Nair, 27'), findsOneWidget);

      final reset = find.text('Reset Matches');
      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(discover._decided, contains('u_aarav'));
      await tester.tap(reset);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Fresh'));
      await tester.pumpAndSettle();
      expect(discover._decided, isEmpty);
      expect(matchesRepo.currentMatches, isEmpty);
      expect(find.text('Aarav, 27'), findsOneWidget);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Appearance'));
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.dark);
    },
  );

  testWidgets('Pull to refresh works on both empty tabs', (tester) async {
    final auth = _TestAuthRepo();
    await auth.signIn(email: 'maya@example.com', password: 'Pairly2026');
    final matches = _TestMatchesRepo();
    addTearDown(matches.dispose);
    final discover = _TestDiscoverRepo(onMutualMatch: matches.addMatch);
    discover._decided.addAll(['u_aarav', 'u_meera']);
    await tester.pumpWidget(
      PairlyApp(
        preferences: LocalPreferences.inMemory(swipeTutorialSeen: true),
        authRepository: auth,
        profileRepository: _TestProfileRepo(),
        discoverRepository: discover,
        matchesRepository: matches,
      ),
    );
    await tester.pumpAndSettle();
    final before = discover.fetchCount;
    await tester.drag(find.text("You're all caught up."), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(discover.fetchCount, before + 1);
    await tester.tap(find.text('View Matches'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('No matches yet'), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(matches.refreshCount, 1);
  });

  testWidgets('Offline state blocks sign-in with explanatory message', (
    tester,
  ) async {
    final matchesRepo = _TestMatchesRepo();
    addTearDown(matchesRepo.dispose);

    await tester.pumpWidget(
      PairlyApp(
        preferences: LocalPreferences.inMemory(swipeTutorialSeen: true),
        authRepository: _TestAuthRepo(),
        profileRepository: _TestProfileRepo(),
        discoverRepository: _TestDiscoverRepo(
          onMutualMatch: matchesRepo.addMatch,
        ),
        matchesRepository: matchesRepo,
        initialOnline: false,
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'maya@example.com');
    await tester.enterText(fields.at(1), 'Pairly2026');
    await tester.tap(find.text('Sign In'));
    await tester.pump();
    expect(find.text('Connect to the internet to sign in.'), findsOneWidget);
  });
}
