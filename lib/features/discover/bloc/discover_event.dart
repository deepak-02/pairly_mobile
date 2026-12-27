part of 'discover_bloc.dart';

@immutable
sealed class DiscoverEvent {}

class DiscoverLoadRequested extends DiscoverEvent {
  final String currentUid;

  final bool startFresh;
  DiscoverLoadRequested({required this.currentUid, this.startFresh = false});
}

class DiscoverLoadMoreRequested extends DiscoverEvent {
  final String currentUid;

  DiscoverLoadMoreRequested({required this.currentUid});
}

class DiscoverDecisionRequested extends DiscoverEvent {
  final String currentUid;
  final DiscoverProfile target;
  final DiscoverDecision decision;

  DiscoverDecisionRequested({
    required this.currentUid,
    required this.target,
    required this.decision,
  });
}

class DiscoverAgeFilterChanged extends DiscoverEvent {
  final int minAge;
  final int maxAge;

  DiscoverAgeFilterChanged({required this.minAge, required this.maxAge});
}

class DiscoverAgeFilterReset extends DiscoverEvent {}

class DiscoverMatchNoticeCleared extends DiscoverEvent {}

class DiscoverCleared extends DiscoverEvent {}
