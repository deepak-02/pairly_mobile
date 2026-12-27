import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/connectivity_cubit.dart';
import '../../../core/errors/app_failure.dart';
import '../../discover/bloc/discover_bloc.dart';
import '../../matches/bloc/matches_bloc.dart';
import '../../../theme/theme_cubit.dart';
import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_app_bar.dart';
import '../../../widgets/pairly_avatar.dart';
import '../../../widgets/pairly_chip.dart';
import '../../../widgets/pairly_modal_dialog.dart';
import '../../../widgets/pairly_skeleton.dart';
import '../../../widgets/pairly_state_view.dart';
import '../../../widgets/pairly_status_banner.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/profile_bloc.dart';
import 'appearance_settings_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.onLogoutConfirmed,
    required this.onReset,
  });

  final VoidCallback onLogoutConfirmed;
  final VoidCallback onReset;

  Future<void> _confirmReset(BuildContext context) async {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthAuthenticated) return;
    final uid = auth.user.uid;
    final discover = context.read<DiscoverBloc>();
    final matches = context.read<MatchesBloc>();
    bool saving = false;
    String? error;
    final done = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (_, update) {
          Future<void> reset() async {
            if (saving || !context.mounted) return;
            update(() {
              saving = true;
              error = null;
            });
            try {
              await discover.resetDecisions(uid);
              if (context.mounted) matches.resetMatches();
              if (dialog.mounted) Navigator.pop(dialog, true);
            } catch (e) {
              if (!dialog.mounted) return;
              update(() {
                saving = false;
                error = e is AppFailure
                    ? e.message
                    : 'Could not reset matches. Try again.';
              });
            }
          }

          return PopScope(
            canPop: !saving,
            child: AlertDialog(
              title: const Text('Reset matches?'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Clear your accepts and skips and remove all matches from both people’s lists? Your profile and other people’s choices will stay the same. This cannot be undone.',
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(color: context.colorScheme.error),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialog),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: context.colorScheme.error,
                    foregroundColor: context.colorScheme.onError,
                  ),
                  onPressed: saving ? null : reset,
                  child: Text(saving ? 'Resetting...' : 'Start Fresh'),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (done == true && context.mounted) {
      onReset();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Matches and decisions reset.')),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showPairlyLogoutDialog(context);
    if (confirmed && context.mounted) {
      onLogoutConfirmed();
    }
  }

  void _openEditProfile(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const EditProfileScreen()));
  }

  void _openAppearance(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AppearanceSettingsScreen()),
    );
  }

  void _retryLoad(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;
    context.read<ProfileBloc>().add(
      ProfileLoadRequested(uid: authState.user.uid),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final connectivity = context.watch<ConnectivityCubit>().state;
    final themeMode = context.watch<ThemeCubit>().state;
    final syncLabel = connectivity.lastSyncedLabel.isEmpty
        ? null
        : connectivity.lastSyncedLabel;

    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        final profile = profileFromState(state);
        return Scaffold(
          appBar: PairlyAppBar(
            title: Text('Profile', style: context.textTheme.headlineMedium),
            actions: [
              if (!connectivity.isOnline) const PairlyOfflinePill(),
              TextButton.icon(
                onPressed: profile == null
                    ? null
                    : () => _openEditProfile(context),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, PairlySpacing.minTouchTarget),
                  foregroundColor: scheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: PairlyRadius.mdAll,
                  ),
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(
                  'Edit Profile',
                  style: context.textTheme.labelLarge?.copyWith(
                    color: profile == null
                        ? scheme.onSurfaceVariant
                        : scheme.primary,
                  ),
                ),
              ),
            ],
          ),
          body: _buildBody(context, state, connectivity, themeMode, syncLabel),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ProfileState state,
    ConnectivityState connectivity,
    ThemeMode themeMode,
    String? syncLabel,
  ) {
    final scheme = context.colorScheme;
    final profile = profileFromState(state);

    if (profile == null && state is ProfileError) {
      return PairlyStateView.error(onRetry: () => _retryLoad(context));
    }
    if (profile == null && !connectivity.isOnline) {
      return PairlyStateView.noInternet(onRetry: () => _retryLoad(context));
    }
    if (profile == null) {
      return const PairlyProfileSkeleton();
    }

    return Column(
      children: [
        if (!connectivity.isOnline)
          PairlyStatusBanner(
            message: "You're offline. Showing saved data.",
            variant: PairlyBannerVariant.offline,
            trailingLabel: syncLabel,
            fullWidthBar: true,
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => _retryLoad(context),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(PairlySpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(PairlySpacing.lg),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: PairlyRadius.xlAll,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            PairlyAvatar(
                              imageId: profile.imageId,
                              size: 80,
                              semanticLabel: profile.fullName,
                            ),
                            const SizedBox(width: PairlySpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${profile.fullName}, ${profile.age}',
                                    style: context.textTheme.headlineMedium
                                        ?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.location_on_outlined,
                                        size: 16,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 2),
                                      Expanded(
                                        child: Text(
                                          profile.city,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.textTheme.bodyMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (profile.bio.trim().isNotEmpty) ...[
                          const SizedBox(height: PairlySpacing.md),
                          Text(
                            profile.bio,
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ],
                        if (profile.interests.isNotEmpty) ...[
                          const SizedBox(height: PairlySpacing.md),
                          Wrap(
                            spacing: PairlySpacing.xs,
                            runSpacing: PairlySpacing.xs,
                            children: [
                              for (final interest in profile.interests)
                                PairlyInterestChip(label: interest),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: PairlySpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PairlySpacing.xs,
                    ),
                    child: Text(
                      'Settings',
                      style: context.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: PairlySpacing.sm),
                  Material(
                    color: scheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: PairlyRadius.xlAll,
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        InkWell(
                          onTap: () => _openAppearance(context),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 56),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: PairlySpacing.lg,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.contrast,
                                    size: 22,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: PairlySpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Appearance',
                                          style: context.textTheme.titleMedium,
                                        ),
                                        Text(
                                          ThemeCubit.labelFor(themeMode),
                                          style: context.textTheme.bodyMedium,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right,
                                    size: 20,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Divider(color: scheme.outlineVariant, height: 1),
                        ListTile(
                          enabled: connectivity.isOnline,
                          leading: const Icon(Icons.restart_alt, size: 22),
                          title: Text(
                            'Reset Matches',
                            style: context.textTheme.titleMedium,
                          ),
                          onTap: () => _confirmReset(context),
                        ),
                        Divider(color: scheme.outlineVariant, height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.logout,
                            size: 22,
                            color: scheme.error,
                          ),
                          title: Text(
                            'Log Out',
                            style: context.textTheme.titleMedium?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                          onTap: () => _confirmLogout(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
