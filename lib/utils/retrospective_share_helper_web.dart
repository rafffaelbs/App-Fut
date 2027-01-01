import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

Future<void> _downloadFallback(List<XFile> files) async {
  for (final file in files) {
    await file.saveTo(file.name);
  }
}

Future<void> shareRetrospectiveImages(
  List<Uint8List> images, {
  String filePrefix = 'retrospectiva',
  String text = 'Retrospectiva do Fut',
}) async {
  if (images.isEmpty) {
    throw ArgumentError('Nenhuma imagem fornecida para compartilhar.');
  }
  final safePrefix = filePrefix.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  final files = <XFile>[];
  for (var i = 0; i < images.length; i++) {
    final suffix = images.length == 1
        ? ''
        : '_${(i + 1).toString().padLeft(2, '0')}';
    files.add(
      XFile.fromData(
        images[i],
        mimeType: 'image/png',
        name: '$safePrefix$suffix.png',
      ),
    );
  }

  // O share_plus na web já baixa automaticamente quando navigator.canShare é
  // falso ou falha (Share.downloadFallbackEnabled = true). Não baixar de novo
  // para ShareResultStatus.unavailable, pois o share_plus também retorna esse
  // status quando navigator.share conclui no celular.
  try {
    await Share.shareXFiles(files, text: text);
  } catch (_) {
    await _downloadFallback(files);
  }
}
