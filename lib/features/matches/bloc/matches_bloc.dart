import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_failure.dart';
import '../matches_repository.dart';
import '../models/match_record.dart';

part 'matches_event.dart';
part 'matches_state.dart';

class MatchesBloc extends Bloc<MatchesEvent, MatchesState> {
  final MatchesRepository _repository;
  StreamSubscription<List<MatchRecord>>? _subscription;

  MatchesBloc({required this._repository}) : super(MatchesInitial()) {
    // ── Subscribe to Matches ──────────────────────────────────────────────────
    on<MatchesSubscriptionRequested>((event, emit) async {
      await _subscription?.cancel();
      emit(MatchesLoading());
      _subscription = _repository
          .watchMatches(currentUid: event.currentUid)
          .listen(
            (matches) => add(_MatchesUpdated(matches)),
            onError: (Object error) {
              final message = error is AppFailure
                  ? error.message
                  : AppFailure.server().message;
              add(_MatchesFailed(message));
            },
          );
    });

    // ── Matches Snapshot Received ─────────────────────────────────────────────
    on<_MatchesUpdated>((event, emit) {
      emit(MatchesLoaded(matches: event.matches));
    });

    // ── Matches Stream Error ──────────────────────────────────────────────────
    on<_MatchesFailed>((event, emit) {
      final existing = switch (state) {
        MatchesLoaded(:final matches) => matches,
        MatchesError(:final matches) => matches,
        _ => const <MatchRecord>[],
      };
      emit(MatchesError(message: event.message, matches: existing));
    });

    // ── Clear Session Matches ─────────────────────────────────────────────────
    on<MatchesCleared>((event, emit) async {
      await _subscription?.cancel();
      _subscription = null;
      _repository.clear();
      emit(MatchesInitial());
    });
  }

  void resetMatches() => _repository.resetMatches();

  Future<void> refresh() => _repository.refresh();

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    return super.close();
  }
}
