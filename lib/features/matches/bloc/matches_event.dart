part of 'matches_bloc.dart';

@immutable
sealed class MatchesEvent {}

class MatchesSubscriptionRequested extends MatchesEvent {
  final String currentUid;

  MatchesSubscriptionRequested({required this.currentUid});
}

class _MatchesUpdated extends MatchesEvent {
  final List<MatchRecord> matches;

  _MatchesUpdated(this.matches);
}

class _MatchesFailed extends MatchesEvent {
  final String message;

  _MatchesFailed(this.message);
}

class MatchesCleared extends MatchesEvent {}
