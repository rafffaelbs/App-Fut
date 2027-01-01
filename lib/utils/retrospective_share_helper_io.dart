import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> shareRetrospectiveImages(
  List<Uint8List> images, {
  String filePrefix = 'retrospectiva',
  String text = 'Retrospectiva do Fut',
}) async {
  if (images.isEmpty) {
    throw ArgumentError('Nenhuma imagem fornecida para compartilhar.');
  }
  final dir = await getTemporaryDirectory();
  final safePrefix = filePrefix.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  final files = <XFile>[];
  for (var i = 0; i < images.length; i++) {
    final suffix = images.length == 1
        ? ''
        : '_${(i + 1).toString().padLeft(2, '0')}';
    final file = File('${dir.path}/${safePrefix}$suffix.png');
    await file.writeAsBytes(images[i], flush: true);
    files.add(XFile(file.path, mimeType: 'image/png'));
  }

  await Share.shareXFiles(files, text: text);
}
