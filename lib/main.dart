import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/router/app_router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_cubit.dart';
import 'core/bloc/connectivity_cubit.dart';
import 'core/cache/authenticated_image_cache.dart';
import 'core/cache/local_preferences.dart';
import 'core/cache/session_cache.dart';
import 'core/api/api_client.dart';
import 'core/api/secure_token_store.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/discover/discover_repository.dart';
import 'features/discover/bloc/discover_bloc.dart';
import 'features/matches/matches_repository.dart';
import 'features/matches/bloc/matches_bloc.dart';
import 'features/profile/profile_repository.dart';
import 'features/profile/bloc/profile_bloc.dart';

/// Application entry point initializing Firebase, Hive caches, secure token storage, and API client.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  final preferences = await LocalPreferences.open();
  final sessionCache = await SessionCache.open();
  final tokenStore = SecureTokenStore();
  final connectivityCubit = ConnectivityCubit();
  await connectivityCubit.startMonitoring();

  final sessionExpiredController = StreamController<void>.broadcast();
  final apiClient = ApiClient(
    tokenStore: tokenStore,
    externalTokenProvider: ({bool forceRefresh = false}) async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != (await tokenStore.read())?.uid) {
        return null;
      }
      try {
        return await user.getIdToken(forceRefresh);
      } on FirebaseAuthException {
        return null;
      }
    },
    onConnectivitySignal: (isOnline) {
      if (isOnline) {
        connectivityCubit.markSynced();
      } else {
        connectivityCubit.setOnline(false);
      }
    },
    onSessionExpired: () {
      if (!sessionExpiredController.isClosed) {
        sessionExpiredController.add(null);
      }
    },
  );

  final imageCache = AuthenticatedImageCache(
    apiClient: apiClient,
    isOnline: () => connectivityCubit.state.isOnline,
  );
  final authRepository = AuthRepository(
    apiClient: apiClient,
    tokenStore: tokenStore,
    sessionCache: sessionCache,
    imageCache: imageCache,
    onFirebaseSignIn: (email, password) => FirebaseAuth.instance
        .signInWithEmailAndPassword(email: email, password: password),
    onFirebaseSignOut: () => FirebaseAuth.instance.signOut(),
  );
  final profileRepository = ProfileRepository(
    apiClient: apiClient,
    sessionCache: sessionCache,
  );
  final matchesRepository = MatchesRepository(
    apiClient: apiClient,
    sessionCache: sessionCache,
    imageCache: imageCache,
    realtimeStreamFactory: firestoreMatchesStream,
  );
  final discoverRepository = DiscoverRepository(
    apiClient: apiClient,
    sessionCache: sessionCache,
    imageCache: imageCache,
    onMutualMatch: matchesRepository.addMatch,
  );

  runApp(
    PairlyApp(
      preferences: preferences,
      authRepository: authRepository,
      profileRepository: profileRepository,
      discoverRepository: discoverRepository,
      matchesRepository: matchesRepository,
      imageCache: imageCache,
      connectivityCubit: connectivityCubit,
      sessionExpiredEvents: sessionExpiredController.stream,
    ),
  );
}

/// Root widget wiring repositories, BLoCs/Cubits, themes, image cache, and auth-gated routing.
class PairlyApp extends StatefulWidget {
  const PairlyApp({
    super.key,
    required this.preferences,
    required this.authRepository,
    required this.profileRepository,
    required this.discoverRepository,
    required this.matchesRepository,
    this.imageCache,
    this.connectivityCubit,
    this.sessionExpiredEvents,
    this.initialOnline = true,
  });

  final LocalPreferences preferences;
  final AuthRepository authRepository;
  final ProfileRepository profileRepository;
  final DiscoverRepository discoverRepository;
  final MatchesRepository matchesRepository;
  final AuthenticatedImageCache? imageCache;
  final ConnectivityCubit? connectivityCubit;
  final Stream<void>? sessionExpiredEvents;
  final bool initialOnline;

  @override
  State<PairlyApp> createState() => _PairlyAppState();
}

class _PairlyAppState extends State<PairlyApp> {
  late final AuthBloc _authBloc;
  late final ProfileBloc _profileBloc;
  late final DiscoverBloc _discoverBloc;
  late final MatchesBloc _matchesBloc;
  late final ConnectivityCubit _connectivityCubit;
  StreamSubscription<void>? _sessionExpiredSub;
  bool _ownsConnectivityCubit = false;

  @override
  void initState() {
    super.initState();
    if (widget.connectivityCubit != null) {
      _connectivityCubit = widget.connectivityCubit!;
    } else {
      _connectivityCubit = ConnectivityCubit(
        initialOnline: widget.initialOnline,
      );
      _ownsConnectivityCubit = true;
    }

    _authBloc = AuthBloc(repository: widget.authRepository)
      ..add(AuthCheckRequested());
    _profileBloc = ProfileBloc(repository: widget.profileRepository);
    _discoverBloc = DiscoverBloc(repository: widget.discoverRepository);
    _matchesBloc = MatchesBloc(repository: widget.matchesRepository);

    _sessionExpiredSub = widget.sessionExpiredEvents?.listen((_) {
      _authBloc.add(SessionExpired());
    });
  }

  @override
  void dispose() {
    _sessionExpiredSub?.cancel();
    _authBloc.close();
    _profileBloc.close();
    _discoverBloc.close();
    _matchesBloc.close();
    if (_ownsConnectivityCubit) {
      _connectivityCubit.close();
    }
    super.dispose();
  }

  void _handleAuthChanged(BuildContext context, AuthState state) {
    if (state is AuthAuthenticated && !state.needsOnboarding) {
      final user = state.user;
      _profileBloc.add(ProfileLoadRequested(uid: user.uid));
      _discoverBloc.add(DiscoverLoadRequested(currentUid: user.uid));
      _matchesBloc.add(MatchesSubscriptionRequested(currentUid: user.uid));
    } else if (state is AuthUnauthenticated) {
      _profileBloc.add(ProfileCleared());
      _discoverBloc.add(DiscoverCleared());
      _matchesBloc.add(MatchesCleared());
    }
  }

  @override
  Widget build(BuildContext context) {
    final childTree = MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(
          create: (_) => ThemeCubit(preferences: widget.preferences),
        ),
        BlocProvider<ConnectivityCubit>.value(value: _connectivityCubit),
        BlocProvider<AuthBloc>.value(value: _authBloc),
        BlocProvider<ProfileBloc>.value(value: _profileBloc),
        BlocProvider<DiscoverBloc>.value(value: _discoverBloc),
        BlocProvider<MatchesBloc>.value(value: _matchesBloc),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (prev, curr) {
          final prevUid = prev is AuthAuthenticated ? prev.user.uid : null;
          final currUid = curr is AuthAuthenticated ? curr.user.uid : null;
          final prevOnboarding = prev is AuthAuthenticated
              ? prev.needsOnboarding
              : null;
          final currOnboarding = curr is AuthAuthenticated
              ? curr.needsOnboarding
              : null;
          return prev.runtimeType != curr.runtimeType ||
              prevUid != currUid ||
              prevOnboarding != currOnboarding;
        },
        listener: _handleAuthChanged,
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return MaterialApp(
              title: 'Pairly',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: themeMode,
              builder: (context, child) => GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: child ?? const SizedBox.shrink(),
              ),
              home: BlocListener<ConnectivityCubit, ConnectivityState>(
                listenWhen: (before, after) =>
                    !before.isOnline && after.isOnline,
                listener: (_, _) => widget.imageCache?.retryMissing(),
                child: const AppRouter(),
              ),
            );
          },
        ),
      ),
    );

    final imageCache = widget.imageCache;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<LocalPreferences>.value(value: widget.preferences),
        if (imageCache != null)
          RepositoryProvider<AuthenticatedImageCache>.value(value: imageCache),
      ],
      child: childTree,
    );
  }
}
