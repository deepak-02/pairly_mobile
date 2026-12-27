import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_failure.dart';
import '../../matches/models/match_record.dart';
import '../discover_repository.dart';
import '../models/discover_profile.dart';

part 'discover_event.dart';
part 'discover_state.dart';

class DiscoverBloc extends Bloc<DiscoverEvent, DiscoverState> {
  final DiscoverRepository _repository;

  Future<void> resetDecisions(String uid) async {
    final current = state;
    if (current is DiscoverLoading ||
        (current is DiscoverLoaded &&
            (current.isSavingDecisions || current.isLoadingMore))) {
      throw AppFailure.server(
        'Wait for pending profile updates to finish and try again.',
      );
    }
    await _repository.resetDecisions(uid);
    if (!isClosed) {
      add(DiscoverLoadRequested(currentUid: uid, startFresh: true));
    }
  }

  DiscoverBloc({required this._repository}) : super(DiscoverInitial()) {
    // ── Load First Page ───────────────────────────────────────────────────────
    on<DiscoverLoadRequested>((event, emit) async {
      final prev = !event.startFresh && state is DiscoverLoaded
          ? state as DiscoverLoaded
          : null;
      try {
        emit(DiscoverLoading());
        final page = await _repository.fetchProfiles(
          currentUid: event.currentUid,
        );
        emit(
          DiscoverLoaded(
            profiles: page.profiles,
            nextCursor: page.nextCursor,
            hasMore: page.hasMore,
            minAge: prev?.minAge ?? 18,
            maxAge: prev?.maxAge ?? 99,
          ),
        );
      } on AppFailure catch (failure) {
        emit(DiscoverError(message: failure.message));
      } catch (e) {
        debugPrint('Discover load failed (${e.runtimeType})');
        emit(DiscoverError(message: AppFailure.server().message));
      }
    });

    // ── Prefetch Next Page ────────────────────────────────────────────────────
    on<DiscoverLoadMoreRequested>((event, emit) async {
      final current = state;
      if (current is! DiscoverLoaded ||
          current.isLoadingMore ||
          !current.hasMore ||
          current.nextCursor == null) {
        return;
      }

      emit(current.copyWith(isLoadingMore: true));
      try {
        final page = await _repository.fetchProfiles(
          currentUid: event.currentUid,
          cursor: current.nextCursor,
        );
        final latest = state;
        if (latest is! DiscoverLoaded) return;

        final existingUids = latest.profiles.map((p) => p.uid).toSet();
        final appended = page.profiles
            .where((p) => !existingUids.contains(p.uid))
            .toList(growable: false);
        emit(
          latest.copyWith(
            profiles: [...latest.profiles, ...appended],
            nextCursor: page.nextCursor,
            clearCursor: page.nextCursor == null,
            hasMore: page.hasMore,
            isLoadingMore: false,
          ),
        );
      } catch (_) {
        final latest = state;
        if (latest is DiscoverLoaded) {
          emit(latest.copyWith(isLoadingMore: false));
        }
      }
    });

    // ── Submit Decision ───────────────────────────────────────────────────────
    on<DiscoverDecisionRequested>((event, emit) async {
      final current = state;
      if (current is! DiscoverLoaded) return;

      final targetUid = event.target.uid;
      if (current.pendingUids.contains(targetUid)) return;
      if (!current.profiles.any((profile) => profile.uid == targetUid)) return;

      emit(
        current.copyWith(
          pendingUids: {...current.pendingUids, targetUid},
          clearError: true,
        ),
      );

      try {
        final match = await _repository.submitDecision(
          target: event.target,
          decision: event.decision,
        );
        final latest = state;
        if (latest is! DiscoverLoaded) return;

        final updatedPending = {...latest.pendingUids}..remove(targetUid);
        final remaining = latest.profiles
            .where((profile) => profile.uid != targetUid)
            .toList(growable: false);
        final updatedMatches = match != null
            ? [...latest.pendingMatches, match]
            : latest.pendingMatches;

        emit(
          latest.copyWith(
            profiles: remaining,
            pendingUids: updatedPending,
            pendingMatches: updatedMatches,
          ),
        );

        if (remaining.length <= 4 && latest.hasMore && !latest.isLoadingMore) {
          add(DiscoverLoadMoreRequested(currentUid: event.currentUid));
        }
      } on AppFailure catch (failure) {
        final latest = state;
        if (latest is! DiscoverLoaded) return;
        final updatedPending = {...latest.pendingUids}..remove(targetUid);
        emit(
          latest.copyWith(
            pendingUids: updatedPending,
            errorMessage: failure.message,
          ),
        );
      } catch (e) {
        debugPrint('Decision failed (${e.runtimeType})');
        final latest = state;
        if (latest is! DiscoverLoaded) return;
        final updatedPending = {...latest.pendingUids}..remove(targetUid);
        emit(
          latest.copyWith(
            pendingUids: updatedPending,
            errorMessage: AppFailure.server().message,
          ),
        );
      }
    });

    // ── Age Filter ────────────────────────────────────────────────────────────
    on<DiscoverAgeFilterChanged>((event, emit) {
      final current = state;
      if (current is! DiscoverLoaded) return;
      final safeMin = event.minAge.clamp(18, 99);
      final safeMax = event.maxAge.clamp(safeMin, 99);
      emit(current.copyWith(minAge: safeMin, maxAge: safeMax));
    });

    on<DiscoverAgeFilterReset>((event, emit) {
      final current = state;
      if (current is! DiscoverLoaded) return;
      emit(current.copyWith(minAge: 18, maxAge: 99));
    });

    // ── Match Notice ──────────────────────────────────────────────────────────
    on<DiscoverMatchNoticeCleared>((event, emit) {
      final current = state;
      if (current is! DiscoverLoaded || current.pendingMatches.isEmpty) return;
      emit(current.copyWith(pendingMatches: current.pendingMatches.sublist(1)));
    });

    // ── Clear Session Discover ────────────────────────────────────────────────
    on<DiscoverCleared>((event, emit) {
      emit(DiscoverInitial());
    });
  }
}
