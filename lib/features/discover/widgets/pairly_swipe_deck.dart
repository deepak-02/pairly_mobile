import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../../theme/theme_tokens.dart';

/// Swipe directions supported by PairlySwipeDeck (left = decline, right/up = accept).
enum PairlySwipeDirection { left, right, up }

/// Controller allowing external Accept/Decline buttons to trigger the card's exit animation.
class PairlySwipeDeckController {
  void Function(PairlySwipeDirection direction)? _onSwipe;

  /// Attaches the active deck state handler.
  void _attach(void Function(PairlySwipeDirection direction) handler) {
    _onSwipe = handler;
  }

  /// Detaches the handler when the deck unmounts or swaps controllers.
  void _detach() {
    _onSwipe = null;
  }

  /// Triggers an animated left (decline), right (accept), or up (accept) exit.
  void swipe(PairlySwipeDirection direction) {
    _onSwipe?.call(direction);
  }
}

/// Tracks one card flying off-screen independently so rapid swipes never block the next card.
class _ExitingCard<T> {
  _ExitingCard({
    required this.id,
    required this.item,
    required this.direction,
    required this.startOffset,
    required this.targetOffset,
    required this.controller,
  });

  final String id;
  final T item;
  final PairlySwipeDirection direction;
  final Offset startOffset;
  final Offset targetOffset;
  final AnimationController controller;
}

/// Physics-driven card stack supporting rapid non-blocking swipes, rotation, depth lift, and haptics.
class PairlySwipeDeck<T> extends StatefulWidget {
  const PairlySwipeDeck({
    super.key,
    required this.items,
    required this.itemId,
    required this.cardBuilder,
    required this.onSwipeCommit,
    this.controller,
    this.enabled = true,
  });

  final List<T> items;
  final String Function(T item) itemId;
  final Widget Function(BuildContext context, T item, int depth) cardBuilder;
  final void Function(T item, PairlySwipeDirection direction) onSwipeCommit;
  final PairlySwipeDeckController? controller;
  final bool enabled;

  @override
  State<PairlySwipeDeck<T>> createState() => _PairlySwipeDeckState<T>();
}

class _PairlySwipeDeckState<T> extends State<PairlySwipeDeck<T>>
    with TickerProviderStateMixin {
  static const int _maxVisibleCards = 3;
  static const double _maxRotationRadians = 0.24;
  static const double _upCommitDistance = 100;
  static const double _commitVelocity = 700;
  static const double _depthScaleStep = 0.055;
  static const double _depthOffsetStep = 14;

  static const SpringDescription _snapBackSpring = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 28.0,
  );

  late final AnimationController _snapController;

  final List<_ExitingCard<T>> _exitingCards = <_ExitingCard<T>>[];

  Offset _dragOffset = Offset.zero;
  Offset _snapStartOffset = Offset.zero;
  Size _deckSize = const Size(350, 540);
  bool _wasPastThreshold = false;

  /// Attaches the external swipe controller when the deck mounts.
  @override
  void initState() {
    super.initState();
    _snapController = AnimationController.unbounded(vsync: this)
      ..addListener(_handleSnapTick);
    widget.controller?._attach(_triggerProgrammaticSwipe);
  }

  /// Re-attaches the external swipe controller when swapped by the parent widget.
  @override
  void didUpdateWidget(covariant PairlySwipeDeck<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      widget.controller?._attach(_triggerProgrammaticSwipe);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach();
    _snapController
      ..removeListener(_handleSnapTick)
      ..dispose();
    for (final exiting in _exitingCards) {
      exiting.controller.dispose();
    }
    _exitingCards.clear();
    super.dispose();
  }

  /// Interpolates drag offset smoothly during damped spring snap-back.
  void _handleSnapTick() {
    final t = _snapController.value;
    setState(() {
      _dragOffset =
          Offset.lerp(_snapStartOffset, Offset.zero, t) ?? Offset.zero;
    });
  }

  /// Computes horizontal commit distance relative to deck width.
  double get _horizontalThreshold =>
      (_deckSize.width * 0.28).clamp(88.0, 125.0);

  /// Determines dominant intent and normalized progress (0..1) from current drag offset.
  _SwipeIntent _resolveIntent(Offset offset) {
    final isUpward = offset.dy < -18 && offset.dy.abs() > offset.dx.abs() * 0.9;
    if (isUpward) {
      final progress = (-offset.dy / _upCommitDistance).clamp(0.0, 1.0);
      return _SwipeIntent(
        direction: PairlySwipeDirection.up,
        progress: progress,
      );
    }
    if (offset.dx > 0) {
      final progress = (offset.dx / _horizontalThreshold).clamp(0.0, 1.0);
      return _SwipeIntent(
        direction: PairlySwipeDirection.right,
        progress: progress,
      );
    }
    if (offset.dx < 0) {
      final progress = (-offset.dx / _horizontalThreshold).clamp(0.0, 1.0);
      return _SwipeIntent(
        direction: PairlySwipeDirection.left,
        progress: progress,
      );
    }
    return const _SwipeIntent(direction: null, progress: 0.0);
  }

  /// Starts tracking a fresh drag gesture when the deck is enabled.
  void _onPanStart(DragStartDetails details) {
    if (!widget.enabled || widget.items.isEmpty) return;
    _snapController.stop();
    _wasPastThreshold = false;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!widget.enabled || widget.items.isEmpty) return;
    final nextOffset = _dragOffset + details.delta;
    final intent = _resolveIntent(nextOffset);
    final pastThreshold = intent.progress >= 1.0;

    if (pastThreshold && !_wasPastThreshold) {
      HapticFeedback.selectionClick();
    }
    _wasPastThreshold = pastThreshold;

    setState(() => _dragOffset = nextOffset);
  }

  /// Commits an exit on distance or flick velocity, otherwise springs back cleanly.
  void _onPanEnd(DragEndDetails details) {
    if (!widget.enabled || widget.items.isEmpty) return;
    if (_dragOffset.dy > _dragOffset.dx.abs()) {
      _animateSpringBack();
      return;
    }
    final velocity = details.velocity.pixelsPerSecond;
    final commitDirection = _detectCommitDirection(_dragOffset, velocity);

    if (commitDirection != null) {
      _commitSwipe(commitDirection);
    } else {
      _animateSpringBack();
    }
  }

  /// Resolves whether a release position or flick velocity commits a decision.
  PairlySwipeDirection? _detectCommitDirection(Offset offset, Offset velocity) {
    final isUpGesture =
        offset.dy < -24 && offset.dy.abs() > offset.dx.abs() * 0.8;
    if (isUpGesture &&
        (offset.dy <= -_upCommitDistance || velocity.dy <= -_commitVelocity)) {
      return PairlySwipeDirection.up;
    }
    if (offset.dx >= _horizontalThreshold ||
        (offset.dx > 20 && velocity.dx >= _commitVelocity)) {
      return PairlySwipeDirection.right;
    }
    if (offset.dx <= -_horizontalThreshold ||
        (offset.dx < -20 && velocity.dx <= -_commitVelocity)) {
      return PairlySwipeDirection.left;
    }
    return null;
  }

  void _triggerProgrammaticSwipe(PairlySwipeDirection direction) {
    if (!widget.enabled || widget.items.isEmpty) return;
    _commitSwipe(direction);
  }

  void _animateSpringBack() {
    _wasPastThreshold = false;
    _snapStartOffset = _dragOffset;
    _snapController.stop();
    final simulation = SpringSimulation(_snapBackSpring, 0.0, 1.0, 0.0);
    _snapController.animateWith(simulation);
  }

  /// Spawns an independent exit animation and commits the decision immediately so nothing drops.
  void _commitSwipe(PairlySwipeDirection direction) {
    final topItem = widget.items.first;
    final topId = widget.itemId(topItem);
    final startOffset = _dragOffset;

    final targetOffset = switch (direction) {
      PairlySwipeDirection.left => Offset(-_deckSize.width * 1.45, 42),
      PairlySwipeDirection.right => Offset(_deckSize.width * 1.45, 42),
      PairlySwipeDirection.up => Offset(
        startOffset.dx * 0.25,
        -_deckSize.height * 1.35,
      ),
    };

    final exitController = AnimationController(
      vsync: this,
      duration: PairlyMotion.cardTransition,
    );
    final exiting = _ExitingCard<T>(
      id: topId,
      item: topItem,
      direction: direction,
      startOffset: startOffset,
      targetOffset: targetOffset,
      controller: exitController,
    );

    HapticFeedback.mediumImpact();
    _snapController.stop();
    setState(() {
      _exitingCards.add(exiting);
      _dragOffset = Offset.zero;
      _snapStartOffset = Offset.zero;
      _wasPastThreshold = false;
    });

    // Notify caller right away so the next card promotes immediately while the save runs.
    widget.onSwipeCommit(topItem, direction);

    exitController.forward().whenComplete(() {
      if (mounted) {
        setState(() => _exitingCards.remove(exiting));
      }
      exitController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty && _exitingCards.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final safeWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 350.0;
        final safeHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 540.0;
        _deckSize = Size(safeWidth, safeHeight);

        final visibleCount = math.min(widget.items.length, _maxVisibleCards);
        final intent = _resolveIntent(_dragOffset);
        final liftProgress = intent.progress;

        final layers = <Widget>[];
        for (var i = visibleCount - 1; i >= 0; i--) {
          final item = widget.items[i];
          final id = widget.itemId(item);
          if (i == 0) {
            layers.add(
              Positioned.fill(
                key: ValueKey('deck_$id'),
                child: _buildInteractiveTopCard(context, item, intent),
              ),
            );
          } else {
            final depthFactor = (i - liftProgress).clamp(0.0, 2.0);
            final scale = 1.0 - (depthFactor * _depthScaleStep);
            final translateY = depthFactor * _depthOffsetStep;
            final opacity = (1.0 - (depthFactor * 0.14)).clamp(0.68, 1.0);
            layers.add(
              Positioned.fill(
                key: ValueKey('deck_$id'),
                child: IgnorePointer(
                  child: Transform.translate(
                    offset: Offset(0, translateY),
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.bottomCenter,
                      child: Opacity(
                        opacity: opacity,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: widget.cardBuilder(context, item, i),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
        }

        // Render exiting cards above the interactive stack so rapid swipes animate concurrently.
        for (final exiting in _exitingCards) {
          layers.add(
            Positioned.fill(
              key: ValueKey('exiting_${exiting.id}_${exiting.hashCode}'),
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: exiting.controller,
                  builder: (context, _) {
                    final t = Curves.easeOutCubic.transform(
                      exiting.controller.value,
                    );
                    final offset =
                        Offset.lerp(
                          exiting.startOffset,
                          exiting.targetOffset,
                          t,
                        ) ??
                        exiting.targetOffset;
                    final rotation =
                        (offset.dx / _deckSize.width) * _maxRotationRadians;
                    return Transform.translate(
                      offset: offset,
                      child: Transform.rotate(
                        angle: rotation,
                        alignment: const Alignment(0, 0.85),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Stack(
                            children: [
                              widget.cardBuilder(context, exiting.item, 0),
                              Positioned.fill(
                                child: _SwipeIntentOverlay(
                                  direction: exiting.direction,
                                  progress: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        }

        return Stack(clipBehavior: Clip.none, children: layers);
      },
    );
  }

  /// Wraps the top card with drag gestures, bottom-anchored pivot rotation, and intent overlay.
  Widget _buildInteractiveTopCard(
    BuildContext context,
    T item,
    _SwipeIntent intent,
  ) {
    final rotation = (_dragOffset.dx / _deckSize.width) * _maxRotationRadians;

    return RepaintBoundary(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: widget.enabled ? _onPanStart : null,
        onPanUpdate: widget.enabled ? _onPanUpdate : null,
        onPanEnd: widget.enabled ? _onPanEnd : null,
        onPanCancel: widget.enabled ? _animateSpringBack : null,
        child: Transform.translate(
          offset: _dragOffset,
          child: Transform.rotate(
            angle: rotation,
            alignment: const Alignment(0, 0.85),
            child: Align(
              alignment: Alignment.topCenter,
              child: Stack(
                children: [
                  widget.cardBuilder(context, item, 0),
                  if (intent.direction != null && intent.progress > 0.02)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: _SwipeIntentOverlay(
                          direction: intent.direction!,
                          progress: intent.progress,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeIntent {
  const _SwipeIntent({required this.direction, required this.progress});

  final PairlySwipeDirection? direction;
  final double progress;
}

/// Progressive edge glow and stamped badge scaling with drag progress.
class _SwipeIntentOverlay extends StatelessWidget {
  const _SwipeIntentOverlay({required this.direction, required this.progress});

  final PairlySwipeDirection direction;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.pairlyColors;

    final Color accent;
    final String label;
    final IconData icon;
    final Alignment alignment;
    final double badgeAngle;

    switch (direction) {
      case PairlySwipeDirection.right:
        accent = semantic.success;
        label = 'ACCEPT';
        icon = Icons.check;
        alignment = Alignment.topLeft;
        badgeAngle = -0.18;
      case PairlySwipeDirection.left:
        accent = scheme.error;
        label = 'DECLINE';
        icon = Icons.close;
        alignment = Alignment.topRight;
        badgeAngle = 0.18;
      case PairlySwipeDirection.up:
        accent = semantic.success;
        label = 'ACCEPT';
        icon = Icons.arrow_upward;
        alignment = Alignment.bottomCenter;
        badgeAngle = 0.0;
    }

    final opacity = Curves.easeOut.transform(progress);
    final badgeScale = 0.78 + (0.22 * opacity);

    return ClipRRect(
      borderRadius: PairlyRadius.xlAll,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: PairlyRadius.xlAll,
          border: Border.all(
            color: accent.withValues(alpha: 0.55 * opacity),
            width: 2.5,
          ),
          gradient: LinearGradient(
            begin: direction == PairlySwipeDirection.up
                ? Alignment.bottomCenter
                : direction == PairlySwipeDirection.right
                ? Alignment.centerLeft
                : Alignment.centerRight,
            end: direction == PairlySwipeDirection.up
                ? Alignment.topCenter
                : direction == PairlySwipeDirection.right
                ? Alignment.centerRight
                : Alignment.centerLeft,
            colors: [
              accent.withValues(alpha: 0.24 * opacity),
              accent.withValues(alpha: 0.0),
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(
            direction == PairlySwipeDirection.up
                ? PairlySpacing.xl
                : PairlySpacing.lg,
          ),
          child: Align(
            alignment: alignment,
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: badgeScale,
                child: Transform.rotate(
                  angle: badgeAngle,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: 0.92),
                      borderRadius: PairlyRadius.standardAll,
                      border: Border.all(color: accent, width: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 18, color: accent),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: context.textTheme.labelLarge?.copyWith(
                            color: accent,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
