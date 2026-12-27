import 'dart:typed_data';

import 'package:dio/dio.dart';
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
    this.cacheHeightPx,
  });

  final String? imageId;
  final Uint8List? localBytes;
  final String semanticLabel;
  final BoxFit fit;
  final Alignment alignment;
  final double fallbackIconSize;
  final int? cacheWidthPx;
  final int? cacheHeightPx;

  @override
  State<PairlyAuthImage> createState() => _PairlyAuthImageState();
}

class _PairlyAuthImageState extends State<PairlyAuthImage> {
  AuthenticatedImageCache? _cache;
  CancelToken? _cancelToken;
  Uint8List? _bytes;
  bool _loading = false;
  bool _fromNetwork = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AuthenticatedImageCache? nextCache;
    try {
      nextCache = context.read<AuthenticatedImageCache>();
    } catch (_) {
      nextCache = null;
    }
    if (_cache != nextCache) {
      _cache = nextCache;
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
    _cancelToken?.cancel();
    super.dispose();
  }

  void _loadIfNeeded() {
    _cancelToken?.cancel();
    _cancelToken = null;

    if (widget.localBytes != null) {
      setState(() {
        _bytes = widget.localBytes;
        _loading = false;
        _fromNetwork = false;
      });
      return;
    }

    final id = widget.imageId;
    final cache = _cache;
    if (id == null || id.isEmpty || cache == null) {
      setState(() {
        _bytes = null;
        _loading = false;
        _fromNetwork = false;
      });
      return;
    }

    final memHit = cache.peekMemory(id);
    if (memHit != null) {
      setState(() {
        _bytes = memHit;
        _loading = false;
        _fromNetwork = false;
      });
      return;
    }

    final token = CancelToken();
    _cancelToken = token;
    setState(() {
      _bytes = null;
      _loading = true;
      _fromNetwork = false;
    });

    cache.getImage(id, cancelToken: token).then((bytes) {
      if (!mounted || token.isCancelled || widget.imageId != id) return;
      setState(() {
        _bytes = bytes;
        _loading = false;
        _fromNetwork = bytes != null;
      });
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
      cacheWidth: widget.cacheWidthPx,
      cacheHeight: widget.cacheHeightPx,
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
