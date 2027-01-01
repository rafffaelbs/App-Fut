import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../domain/repositories/player_photos_repository.dart';

/// Widget único para exibir a imagem de um jogador (SH3).
///
/// Aceita:
/// - Asset do app (`assets/...`), como hoje;
/// - Foto local do Peladex (`foto:<id>`);
/// - Foto da nuvem (`http://...` ou `https://...`).
///
/// Em caso de erro ou valor vazio, mostra um ícone reserva sem travar.
class PlayerImage extends StatelessWidget {
  const PlayerImage({
    super.key,
    required this.icon,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  final String? icon;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;

  static bool isNetworkUrl(String? value) {
    if (value == null) return false;
    return value.startsWith('http://') || value.startsWith('https://');
  }

  static bool isLocalPhoto(String? value) {
    if (value == null) return false;
    return value.startsWith(PlayerPhotosRepository.localPhotoPrefix);
  }

  static bool isBuiltInAsset(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    return !isNetworkUrl(value) && !isLocalPhoto(value);
  }

  Widget _buildFallback(BuildContext context) {
    if (fallback != null) return fallback!;
    final size = width ?? height ?? 36;
    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: Icon(
          Icons.person,
          size: (size * 0.6).clamp(16, 48),
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = icon?.trim() ?? '';
    if (value.isEmpty) return _buildFallback(context);

    if (isNetworkUrl(value)) {
      return Image.network(
        value,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (ctx, _, __) => _buildFallback(ctx),
      );
    }

    if (isLocalPhoto(value)) {
      final photoId =
          value.substring(PlayerPhotosRepository.localPhotoPrefix.length);
      return _LocalPhotoImage(
        photoId: photoId,
        width: width,
        height: height,
        fit: fit,
        fallback: _buildFallback(context),
      );
    }

    return Image.asset(
      value,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (ctx, _, __) => _buildFallback(ctx),
    );
  }
}

class _LocalPhotoImage extends StatefulWidget {
  const _LocalPhotoImage({
    required this.photoId,
    required this.width,
    required this.height,
    required this.fit,
    required this.fallback,
  });

  final String photoId;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;

  @override
  State<_LocalPhotoImage> createState() => _LocalPhotoImageState();
}

class _LocalPhotoImageState extends State<_LocalPhotoImage> {
  static final Map<String, Uint8List?> _memoryCache = {};
  Future<Uint8List?>? _future;

  @override
  void initState() {
    super.initState();
    _initFuture();
  }

  @override
  void didUpdateWidget(covariant _LocalPhotoImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoId != widget.photoId) {
      _initFuture();
    }
  }

  void _initFuture() {
    if (_memoryCache.containsKey(widget.photoId)) {
      _future = Future.value(_memoryCache[widget.photoId]);
      return;
    }
    if (!AppServices.isInitialized || AppServices.instance.playerPhotos == null) {
      _future = Future.value(null);
      return;
    }
    _future = AppServices.instance.playerPhotos!
        .loadLocalPhoto(widget.photoId)
        .then((bytes) {
      _memoryCache[widget.photoId] = bytes;
      return bytes;
    }).catchError((_) => null);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) return widget.fallback;
        return Image.memory(
          bytes,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          errorBuilder: (_, __, ___) => widget.fallback,
        );
      },
    );
  }
}
