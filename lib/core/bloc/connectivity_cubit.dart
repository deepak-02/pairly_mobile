import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Immutable snapshot of connectivity state and last confirmed server sync time.
class ConnectivityState extends Equatable {
  const ConnectivityState({required this.isOnline, this.lastSyncedLabel = ''});

  final bool isOnline;
  final String lastSyncedLabel;

  /// Creates a copy of ConnectivityState with optional updated fields.
  ConnectivityState copyWith({bool? isOnline, String? lastSyncedLabel}) {
    return ConnectivityState(
      isOnline: isOnline ?? this.isOnline,
      lastSyncedLabel: lastSyncedLabel ?? this.lastSyncedLabel,
    );
  }

  @override
  List<Object?> get props => [isOnline, lastSyncedLabel];
}

/// Tracks online/offline status using connectivity_plus and live API reachability signals.
class ConnectivityCubit extends Cubit<ConnectivityState> {
  ConnectivityCubit({bool initialOnline = true})
    : super(ConnectivityState(isOnline: initialOnline));

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  /// Starts listening to OS network changes (called from the live app, skipped in tests).
  Future<void> startMonitoring() async {
    await _subscription?.cancel();
    final connectivity = Connectivity();
    try {
      final initial = await connectivity.checkConnectivity();
      _applyResults(initial);
      _subscription = connectivity.onConnectivityChanged.listen(
        _applyResults,
        onError: (_) {},
      );
    } catch (_) {
      // Keep current state when platform channel is unavailable.
    }
  }

  void _applyResults(List<ConnectivityResult> results) {
    final online = results.any((r) => r != ConnectivityResult.none);
    setOnline(online);
  }

  /// Updates connectivity status and records a fresh sync timestamp when back online.
  void setOnline(bool isOnline) {
    if (isClosed || state.isOnline == isOnline) return;
    emit(
      state.copyWith(
        isOnline: isOnline,
        lastSyncedLabel: isOnline
            ? TimeOfDayHelper.formatNow()
            : state.lastSyncedLabel,
      ),
    );
  }

  /// Records the current time as the latest confirmed sync timestamp.
  void markSynced() {
    if (isClosed) return;
    emit(
      state.copyWith(
        isOnline: true,
        lastSyncedLabel: TimeOfDayHelper.formatNow(),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

/// Minimal clock formatter to avoid pulling in the intl package for one timestamp.
abstract final class TimeOfDayHelper {
  /// Formats the current local time as 12-hour `h:mm AM/PM` matching Stitch banners.
  static String formatNow() {
    final now = DateTime.now();
    final hour12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final suffix = now.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $suffix';
  }
}
