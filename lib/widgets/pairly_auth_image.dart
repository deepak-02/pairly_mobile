import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/cache/authenticated_image_cache.dart';
import '../theme/theme_tokens.dart';
import 'pairly_skeleton.dart';

class PairlyAuthImage extends StatefulWidget {
  const PairlyAuthImage({
    super.key,
    this.imageId,
    this.localBytes,
    required this.semanticLabel,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.topCenter,
    this.fallbackIconSize = 32,
    this.cacheWidthPx,
  });

  final String? imageId;
  final Uint8List? localBytes;
  final String semanticLabel;
  final BoxFit fit;
  final Alignment alignment;
  final double fallbackIconSize;
  final int? cacheWidthPx;

  @override
  State<PairlyAuthImage> createState() => _PairlyAuthImageState();
}

class _PairlyAuthImageState extends State<PairlyAuthImage> {
  AuthenticatedImageCache? _cache;
  int _request = 0;
  Uint8List? _bytes;
  bool _loading = false;
  bool _fromNetwork = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextCache = context.watch<AuthenticatedImageCache?>();
    if (_cache != nextCache) {
      _cache?.retries.removeListener(_retryMissing);
      _cache = nextCache;
      _cache?.retries.addListener(_retryMissing);
      _loadIfNeeded();
    }
  }

  @override
  void didUpdateWidget(covariant PairlyAuthImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageId != widget.imageId ||
        oldWidget.localBytes != widget.localBytes) {
      _loadIfNeeded();
    }
  }

  @override
  void dispose() {
    _cache?.retries.removeListener(_retryMissing);
    super.dispose();
  }

  void _retryMissing() {
    if (!_loading && _bytes == null && widget.imageId != null) {
      _loadIfNeeded();
    }
  }

  Future<void> _loadIfNeeded() async {
    final request = ++_request;
    final id = widget.imageId;
    final cache = _cache;
    final hasId = id != null && id.isNotEmpty && cache != null;
    final hit = widget.localBytes ?? (hasId ? cache.peekMemory(id) : null);
    setState(() {
      _bytes = hit;
      _fromNetwork = false;
      _loading = hasId && hit == null;
    });
    if (!hasId || hit != null) return;

    final attempt = cache.retries.value;
    final bytes = await cache.getImage(id);
    if (!mounted || request != _request) return;
    // A refresh may have arrived while an offline request was still failing.
    if (bytes == null && cache.retries.value != attempt) {
      return _loadIfNeeded();
    }
    setState(() {
      _bytes = bytes;
      _loading = false;
      _fromNetwork = bytes != null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final bytes = widget.localBytes ?? _bytes;

    if (_loading && bytes == null) {
      return const PairlyImageSkeleton(
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (bytes == null || bytes.isEmpty) {
      return ColoredBox(
        color: scheme.surfaceContainerHigh,
        child: Center(
          child: Icon(
            Icons.person_outline,
            size: widget.fallbackIconSize,
            color: scheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final img = Image.memory(
      bytes,
      fit: widget.fit,
      alignment: widget.alignment,
      semanticLabel: widget.semanticLabel,
      gaplessPlayback: true,
      // Let the decoder preserve the photo's aspect ratio before BoxFit crops it.
      cacheWidth: widget.cacheWidthPx,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => ColoredBox(
        color: scheme.surfaceContainerHigh,
        child: Center(
          child: Icon(
            Icons.person_outline,
            size: widget.fallbackIconSize,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );

    if (!_fromNetwork) {
      return RepaintBoundary(child: img);
    }
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: PairlyMotion.surfaceEnter,
        curve: PairlyMotion.enterCurve,
        builder: (_, value, child) => Opacity(opacity: value, child: child),
        child: img,
      ),
    );
  }
}
