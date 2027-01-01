import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../domain/repositories/player_photos_repository.dart';

/// Diálogo de recorte quadrado feito no app com `InteractiveViewer` + `dart:ui` (SH3).
///
/// Saída: PNG 512x512 (reduzindo a resolução automaticamente se passar de 512 KB),
/// mantendo transparência. Não remove fundo automaticamente.
class PhotoCropDialog extends StatefulWidget {
  const PhotoCropDialog({super.key, required this.sourceBytes});

  final Uint8List sourceBytes;

  static Future<Uint8List?> show(BuildContext context, Uint8List sourceBytes) {
    return showDialog<Uint8List?>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PhotoCropDialog(sourceBytes: sourceBytes),
    );
  }

  @override
  State<PhotoCropDialog> createState() => _PhotoCropDialogState();
}

class _PhotoCropDialogState extends State<PhotoCropDialog> {
  final GlobalKey _cropKey = GlobalKey();
  bool _processing = false;
  String? _error;

  Future<void> _confirmCrop() async {
    setState(() {
      _processing = true;
      _error = null;
    });
    try {
      final boundary = _cropKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('Não foi possível preparar a imagem.');
      }

      final boxSize = boundary.size.width;
      if (boxSize <= 0) {
        throw Exception('Tamanho inválido para recorte.');
      }

      Uint8List? resultBytes;
      for (final targetDim in [512.0, 384.0, 256.0, 192.0]) {
        final pixelRatio = targetDim / boxSize;
        final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (byteData == null) continue;
        final bytes = byteData.buffer.asUint8List();
        if (bytes.lengthInBytes <= PlayerPhotosRepository.maxPhotoBytes) {
          resultBytes = bytes;
          break;
        }
      }

      if (resultBytes == null) {
        throw Exception(
          'A imagem ficou grande demais (limite de 512 KB). Tente outra foto.',
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(resultBytes);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _processing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajustar foto'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Fica melhor com PNG de fundo transparente: aparece a cor da carta.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 240,
              height: 240,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: RepaintBoundary(
                  key: _cropKey,
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.0,
                    boundaryMargin: const EdgeInsets.all(60),
                    child: Image.memory(
                      widget.sourceBytes,
                      fit: BoxFit.cover,
                      width: 240,
                      height: 240,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Text('Imagem ilegível'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _processing ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _processing ? null : _confirmCrop,
          child: _processing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Usar foto'),
        ),
      ],
    );
  }
}
