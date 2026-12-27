part of 'discover_bloc.dart';

@immutable
sealed class DiscoverState {}

final class DiscoverInitial extends DiscoverState {}

class DiscoverLoading extends DiscoverState {}

class DiscoverLoaded extends DiscoverState {
  final List<DiscoverProfile> profiles;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoadingMore;
  final int minAge;
  final int maxAge;
  final Set<String> pendingUids;
  final List<MatchRecord> pendingMatches;
  final String? errorMessage;

  DiscoverLoaded({
    required this.profiles,
    this.nextCursor,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.minAge = 18,
    this.maxAge = 99,
    this.pendingUids = const {},
    this.pendingMatches = const [],
    this.errorMessage,
  });

  bool get hasActiveFilter => minAge != 18 || maxAge != 99;
  bool get isSavingDecisions => pendingUids.isNotEmpty;
  MatchRecord? get latestMatch =>
      pendingMatches.isEmpty ? null : pendingMatches.first;

  List<DiscoverProfile> get filteredProfiles => profiles
      .where(
        (p) =>
            p.age >= minAge && p.age <= maxAge && !pendingUids.contains(p.uid),
      )
      .toList(growable: false);

  int countMatchingRange(int min, int max) => profiles
      .where(
        (p) => p.age >= min && p.age <= max && !pendingUids.contains(p.uid),
      )
      .length;

  DiscoverLoaded copyWith({
    List<DiscoverProfile>? profiles,
    String? nextCursor,
    bool clearCursor = false,
    bool? hasMore,
    bool? isLoadingMore,
    int? minAge,
    int? maxAge,
    Set<String>? pendingUids,
    List<MatchRecord>? pendingMatches,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DiscoverLoaded(
      profiles: profiles ?? this.profiles,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      minAge: minAge ?? this.minAge,
      maxAge: maxAge ?? this.maxAge,
      pendingUids: pendingUids ?? this.pendingUids,
      pendingMatches: pendingMatches ?? this.pendingMatches,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DiscoverError extends DiscoverState {
  final String message;

  DiscoverError({required this.message});
}
