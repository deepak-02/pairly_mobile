part of 'matches_bloc.dart';

@immutable
sealed class MatchesState {}

final class MatchesInitial extends MatchesState {}

class MatchesLoading extends MatchesState {}

class MatchesLoaded extends MatchesState {
  final List<MatchRecord> matches;

  MatchesLoaded({required this.matches});
}

class MatchesError extends MatchesState {
  final String message;
  final List<MatchRecord> matches;

  MatchesError({required this.message, this.matches = const []});
}
