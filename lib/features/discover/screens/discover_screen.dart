import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/connectivity_cubit.dart';
import '../../../core/cache/local_preferences.dart';
import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_app_bar.dart';
import '../../../widgets/pairly_button.dart';
import '../../../widgets/pairly_logo_mark.dart';
import '../../../widgets/pairly_modal_dialog.dart';
import '../../../widgets/pairly_skeleton.dart';
import '../../../widgets/pairly_state_view.dart';
import '../../../widgets/pairly_status_banner.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../profile/bloc/profile_bloc.dart';
import '../bloc/discover_bloc.dart';
import '../models/discover_profile.dart';
import '../widgets/age_filter_sheet.dart';
import '../widgets/pairly_discover_card.dart';
import '../widgets/pairly_swipe_deck.dart';
import '../widgets/pairly_swipe_tutorial.dart';

/// Discover tab with swipeable card deck, tutorial overlay, filters, and match celebration.
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, required this.onViewMatches});

  final VoidCallback onViewMatches;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final PairlySwipeDeckController _deckController = PairlySwipeDeckController();
  late bool _showTutorial;
  bool _matchDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _showTutorial = !context.read<LocalPreferences>().hasSeenSwipeTutorial();
  }

  /// Dismisses the first-time tutorial and persists completion across restarts.
  Future<void> _dismissTutorial() async {
    if (!_showTutorial) return;
    setState(() => _showTutorial = false);
    await context.read<LocalPreferences>().markSwipeTutorialSeen();
  }

  /// Triggers a reload of eligible profiles for the current authenticated user.
  Future<void> _reload(BuildContext context) async {
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;
    final bloc = context.read<DiscoverBloc>();
    final state = bloc.state;
    if (state is DiscoverLoading) return;
    if (state is DiscoverLoaded &&
        (state.isSavingDecisions ||
            state.isLoadingMore ||
            state.latestMatch != null)) {
      return;
    }
    final finished = bloc.stream.firstWhere(
      (s) => s is! DiscoverLoading,
      orElse: () => bloc.state,
    );
    bloc.add(DiscoverLoadRequested(currentUid: authState.user.uid));
    await finished;
  }

  /// Dispatches an Accept or Decline decision once the card's swipe exit completes.
  void _decide(
    BuildContext context,
    DiscoverProfile target,
    DiscoverDecision decision,
  ) {
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;
    context.read<DiscoverBloc>().add(
      DiscoverDecisionRequested(
        currentUid: authState.user.uid,
        target: target,
        decision: decision,
      ),
    );
  }

  void _handleSwipeComplete(
    BuildContext context,
    DiscoverProfile target,
    PairlySwipeDirection direction,
  ) {
    final decision = direction == PairlySwipeDirection.left
        ? DiscoverDecision.decline
        : DiscoverDecision.accept;
    _decide(context, target, decision);
  }

  Future<void> _openAgeFilterSheet(BuildContext context) async {
    final discoverBloc = context.read<DiscoverBloc>();
    final current = discoverBloc.state;
    if (current is! DiscoverLoaded) return;
    final result = await showModalBottomSheet<AgeRangeResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AgeFilterBottomSheet(state: current),
    );
    if (result == null || !context.mounted) return;
    if (result.reset) {
      discoverBloc.add(DiscoverAgeFilterReset());
    } else {
      discoverBloc.add(
        DiscoverAgeFilterChanged(minAge: result.minAge, maxAge: result.maxAge),
      );
    }
  }

  Future<void> _showMatchDialog(
    BuildContext context,
    DiscoverLoaded state,
  ) async {
    if (_matchDialogOpen) return;
    final match = state.latestMatch;
    if (match == null) return;
    _matchDialogOpen = true;
    final profile = profileFromState(context.read<ProfileBloc>().state);
    final discoverBloc = context.read<DiscoverBloc>();

    try {
      final shouldViewMatches = await showPairlyMutualMatchDialog(
        context,
        currentUserName: profile?.firstName ?? 'You',
        currentUserImageId: profile?.imageId,
        matchedFirstName: match.firstName,
        matchedImageId: match.imageId,
      );
      if (!mounted) return;
      discoverBloc.add(DiscoverMatchNoticeCleared());
      if (shouldViewMatches) {
        widget.onViewMatches();
      }
    } finally {
      _matchDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final connectivity = context.watch<ConnectivityCubit>().state;

    return Scaffold(
      appBar: PairlyAppBar(
        title: const PairlyWordmark(iconSize: 24),
        actions: [
          if (!connectivity.isOnline)
            const PairlyOfflinePill()
          else
            BlocSelector<DiscoverBloc, DiscoverState, bool>(
              selector: (s) => s is DiscoverLoaded && s.hasActiveFilter,
              builder: (context, hasFilter) {
                return Semantics(
                  button: true,
                  label: 'Filter by age',
                  child: InkWell(
                    onTap: () => _openAgeFilterSheet(context),
                    borderRadius: PairlyRadius.fullAll,
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: PairlySpacing.minTouchTarget,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: hasFilter
                            ? scheme.primaryContainer
                            : scheme.surface,
                        borderRadius: PairlyRadius.fullAll,
                        border: Border.all(
                          color: hasFilter
                              ? scheme.primary
                              : scheme.outlineVariant,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.tune,
                            size: 18,
                            color: hasFilter
                                ? scheme.onPrimaryContainer
                                : scheme.onSurface,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Filter',
                            style: context.textTheme.labelMedium?.copyWith(
                              color: hasFilter
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: BlocConsumer<DiscoverBloc, DiscoverState>(
        listenWhen: (prev, curr) {
          if (curr is! DiscoverLoaded || curr.latestMatch == null) {
            return false;
          }
          final prevMatch = prev is DiscoverLoaded ? prev.latestMatch : null;
          return curr.latestMatch != prevMatch || !_matchDialogOpen;
        },
        listener: (context, state) {
          if (state is DiscoverLoaded) {
            _showMatchDialog(context, state);
          }
        },
        builder: (context, state) {
          final loaded = state is DiscoverLoaded ? state : null;
          final hasCached = loaded != null && loaded.profiles.isNotEmpty;

          if (!connectivity.isOnline && !hasCached) {
            return PairlyStateView.noInternet(
              message:
                  'Pairly needs a connection to load new profiles or submit Accept and Decline decisions.',
              onRetry: () => _reload(context),
            );
          }

          if (state is DiscoverError) {
            return PairlyStateView.error(onRetry: () => _reload(context));
          }

          if (loaded == null) {
            return const SingleChildScrollView(
              padding: EdgeInsets.all(PairlySpacing.lg),
              child: PairlyDiscoverSkeleton(),
            );
          }

          final filteredProfiles = loaded.filteredProfiles;
          final actionsEnabled =
              connectivity.isOnline && filteredProfiles.isNotEmpty;

          return Stack(
            children: [
              Column(
                children: [
                  if (!connectivity.isOnline)
                    PairlyStatusBanner(
                      message: "You're offline. Showing saved data.",
                      variant: PairlyBannerVariant.offline,
                      trailingLabel: connectivity.lastSyncedLabel.isEmpty
                          ? null
                          : connectivity.lastSyncedLabel,
                      fullWidthBar: true,
                    ),
                  Expanded(
                    child: filteredProfiles.isEmpty && loaded.isSavingDecisions
                        ? const SingleChildScrollView(
                            padding: EdgeInsets.all(PairlySpacing.lg),
                            child: PairlyDiscoverSkeleton(),
                          )
                        : filteredProfiles.isEmpty
                        ? RefreshIndicator(
                            onRefresh: () => _reload(context),
                            child: PairlyStateView.allCaughtUp(
                              onAdjustFilter: () =>
                                  _openAgeFilterSheet(context),
                              onViewMatches: widget.onViewMatches,
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.all(PairlySpacing.lg),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (loaded.errorMessage != null) ...[
                                  PairlyStatusBanner(
                                    message: loaded.errorMessage!,
                                    variant: PairlyBannerVariant.error,
                                  ),
                                  const SizedBox(height: PairlySpacing.md),
                                ],
                                Expanded(
                                  child: Padding(
                                    // Leaves room below the top card for the stacked deck depth peek.
                                    padding: const EdgeInsets.only(bottom: 24),
                                    child: PairlySwipeDeck<DiscoverProfile>(
                                      controller: _deckController,
                                      items: filteredProfiles,
                                      itemId: (profile) => profile.uid,
                                      enabled: actionsEnabled,
                                      onSwipeCommit: (profile, direction) =>
                                          _handleSwipeComplete(
                                            context,
                                            profile,
                                            direction,
                                          ),
                                      cardBuilder: (context, profile, depth) {
                                        return PairlyDiscoverCard(
                                          firstName: profile.firstName,
                                          age: profile.age,
                                          city: profile.city,
                                          bio: profile.bio,
                                          interests: profile.interests,
                                          imageId: profile.imageId,
                                          showInterests: connectivity.isOnline,
                                          maxImageHeight: connectivity.isOnline
                                              ? 380
                                              : 340,
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(height: PairlySpacing.md),
                                Row(
                                  children: [
                                    Expanded(
                                      child: PairlyButton(
                                        label: 'Decline',
                                        icon: Icons.close,
                                        variant: PairlyButtonVariant.secondary,
                                        minHeight: 52,
                                        onPressed: !actionsEnabled
                                            ? null
                                            : () => _deckController.swipe(
                                                PairlySwipeDirection.left,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: PairlySpacing.md),
                                    Expanded(
                                      child: PairlyButton(
                                        label: 'Accept',
                                        icon: Icons.check,
                                        variant: PairlyButtonVariant.primary,
                                        minHeight: 52,
                                        onPressed: !actionsEnabled
                                            ? null
                                            : () => _deckController.swipe(
                                                PairlySwipeDirection.right,
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (!connectivity.isOnline) ...[
                                  const SizedBox(height: PairlySpacing.xs),
                                  Text(
                                    'Reconnect to the internet to accept or decline profiles.',
                                    textAlign: TextAlign.center,
                                    style: context.textTheme.labelSmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                  ),
                ],
              ),
              if (_showTutorial &&
                  connectivity.isOnline &&
                  filteredProfiles.isNotEmpty)
                PairlySwipeTutorialOverlay(onDismiss: _dismissTutorial),
            ],
          );
        },
      ),
    );
  }
}
