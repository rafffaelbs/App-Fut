import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/app_services.dart';
import '../../domain/repositories/player_photos_repository.dart';

/// Widget único para exibir a imagem de um jogador (SH3).
///
/// Aceita:
/// - Asset do app (`assets/...`), como hoje;
/// - Foto local do Peladex (`foto:<id>`);
/// - Foto da nuvem (`http://...` ou `https://...`), com cópia em cache local
///   no celular para continuar aparecendo sem internet.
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
      if (kIsWeb) {
        return Image.network(
          value,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (ctx, _, __) => _buildFallback(ctx),
        );
      }
      return _CachedNetworkPhoto(
        url: value,
        width: width,
        height: height,
        fit: fit,
        fallback: _buildFallback(context),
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

class _CachedNetworkPhoto extends StatefulWidget {
  const _CachedNetworkPhoto({
    required this.url,
    required this.width,
    required this.height,
    required this.fit,
    required this.fallback,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;

  @override
  State<_CachedNetworkPhoto> createState() => _CachedNetworkPhotoState();
}

class _CachedNetworkPhotoState extends State<_CachedNetworkPhoto> {
  static final Map<String, Uint8List> _memCache = {};
  Future<Uint8List?>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load(widget.url);
  }

  @override
  void didUpdateWidget(covariant _CachedNetworkPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _future = _load(widget.url);
    }
  }

  static Future<Uint8List?> _load(String url) async {
    final cachedMem = _memCache[url];
    if (cachedMem != null) return cachedMem;

    File? cacheFile;
    try {
      final dir = await getTemporaryDirectory();
      final cacheDir = Directory(p.join(dir.path, 'player_photos_cache'));
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }
      final hash = sha256.convert(utf8.encode(url)).toString();
      cacheFile = File(p.join(cacheDir.path, '$hash.img'));
      if (await cacheFile.exists()) {
        final bytes = await cacheFile.readAsBytes();
        if (bytes.isNotEmpty) {
          _memCache[url] = bytes;
          return bytes;
        }
      }
    } catch (_) {}

    try {
      final resp =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        _memCache[url] = resp.bodyBytes;
        try {
          await cacheFile?.writeAsBytes(resp.bodyBytes, flush: false);
        } catch (_) {}
        return resp.bodyBytes;
      }
    } catch (_) {}
    return null;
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
