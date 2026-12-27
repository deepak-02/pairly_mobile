import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/connectivity_cubit.dart';
import '../../../core/cache/authenticated_image_cache.dart';
import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_app_bar.dart';
import '../../../widgets/pairly_skeleton.dart';
import '../../../widgets/pairly_state_view.dart';
import '../../../widgets/pairly_status_banner.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/matches_bloc.dart';
import '../widgets/pairly_match_tile.dart';

class MatchesScreen extends StatelessWidget {
  const MatchesScreen({super.key, required this.onDiscoverPeople});

  final VoidCallback onDiscoverPeople;

  /// Re-subscribes to the matches stream after an error or offline retry.
  void _retry(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;
    context.read<MatchesBloc>().add(
      MatchesSubscriptionRequested(currentUid: authState.user.uid),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final connectivity = context.watch<ConnectivityCubit>().state;

    return BlocBuilder<MatchesBloc, MatchesState>(
      builder: (context, state) {
        final matches = switch (state) {
          MatchesLoaded(:final matches) => matches,
          MatchesError(:final matches) => matches,
          _ => const [],
        };
        final hasMatches = matches.isNotEmpty;

        return Scaffold(
          appBar: PairlyAppBar(
            title: Text('My Matches', style: context.textTheme.headlineMedium),
            actions: [
              if (!connectivity.isOnline)
                const PairlyOfflinePill()
              else if (hasMatches)
                Text(
                  '${matches.length} mutual',
                  style: context.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              final cache = context.read<AuthenticatedImageCache?>();
              await context.read<MatchesBloc>().refresh();
              if (context.mounted) cache?.retryMissing();
            },
            child: _buildBody(context, state, connectivity),
          ),
        );
      },
    );
  }

  /// Selects the appropriate state surface without conflating empty results and errors.
  Widget _buildBody(
    BuildContext context,
    MatchesState state,
    ConnectivityState connectivity,
  ) {
    final matches = switch (state) {
      MatchesLoaded(:final matches) => matches,
      MatchesError(:final matches) => matches,
      _ => const [],
    };
    final hasMatches = matches.isNotEmpty;

    if (!connectivity.isOnline && !hasMatches) {
      return PairlyStateView.noInternet(onRetry: () => _retry(context));
    }

    if (state is MatchesError && !hasMatches) {
      return PairlyStateView.error(onRetry: () => _retry(context));
    }

    if ((state is MatchesInitial || state is MatchesLoading) && !hasMatches) {
      return ListView.separated(
        padding: const EdgeInsets.all(PairlySpacing.lg),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: PairlySpacing.sm),
        itemBuilder: (_, _) => const PairlyMatchTileSkeleton(),
      );
    }

    if (!hasMatches) {
      return PairlyStateView.noMatches(onDiscoverPeople: onDiscoverPeople);
    }

    return Column(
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
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(PairlySpacing.lg),
            itemCount: matches.length + (connectivity.isOnline ? 1 : 0),
            separatorBuilder: (_, _) =>
                const SizedBox(height: PairlySpacing.sm),
            itemBuilder: (_, index) {
              if (index == matches.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: PairlySpacing.sm),
                  child: Text(
                    'New mutual matches appear automatically in real time.',
                    textAlign: TextAlign.center,
                    style: context.textTheme.labelSmall,
                  ),
                );
              }
              final match = matches[index];
              return PairlyMatchTile(
                firstName: match.firstName,
                age: match.age,
                city: match.city,
                imageId: match.imageId,
                matchedDateLabel: match.formattedDate(),
              );
            },
          ),
        ),
      ],
    );
  }
}
