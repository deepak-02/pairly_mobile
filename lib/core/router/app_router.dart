import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/discover/bloc/discover_bloc.dart';
import '../../features/discover/screens/discover_screen.dart';
import '../../features/matches/bloc/matches_bloc.dart';
import '../../features/matches/screens/matches_screen.dart';
import '../../features/profile/bloc/profile_bloc.dart';
import '../../features/profile/screens/complete_profile_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../widgets/pairly_bottom_nav.dart';

/// Guards top-level navigation strictly from AuthBloc state (checking, signed out, onboarding, shell).
class AppRouter extends StatelessWidget {
  const AppRouter({super.key});

  /// Switches between Splash, Login, Complete Profile, and the 3-tab shell cleanly.
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (prev, curr) {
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
      builder: (context, state) {
        if (state is AuthInitial || state is AuthLoading) {
          return const SplashScreen();
        }
        if (state is! AuthAuthenticated) {
          return const LoginScreen();
        }
        if (state.needsOnboarding) {
          return CompleteProfileScreen(authUser: state.user);
        }
        return _AuthenticatedShell(key: ValueKey(state.user.uid));
      },
    );
  }
}

/// Three-tab authenticated shell preserving each tab's state with IndexedStack.
class _AuthenticatedShell extends StatefulWidget {
  const _AuthenticatedShell({super.key});

  @override
  State<_AuthenticatedShell> createState() => _AuthenticatedShellState();
}

class _AuthenticatedShellState extends State<_AuthenticatedShell> {
  int _currentIndex = 0;

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  void _handleLogout() {
    context.read<ProfileBloc>().add(ProfileCleared());
    context.read<DiscoverBloc>().add(DiscoverCleared());
    context.read<MatchesBloc>().add(MatchesCleared());
    context.read<AuthBloc>().add(LogoutRequested());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DiscoverScreen(onViewMatches: () => _selectTab(1)),
          MatchesScreen(onDiscoverPeople: () => _selectTab(0)),
          ProfileScreen(
            onLogoutConfirmed: _handleLogout,
            onReset: () => _selectTab(0),
          ),
        ],
      ),
      bottomNavigationBar: PairlyBottomNav(
        currentIndex: _currentIndex,
        onSelect: _selectTab,
      ),
    );
  }
}
