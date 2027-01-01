import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

Future<void> _downloadFallback(List<XFile> files) async {
  for (final file in files) {
    await file.saveTo(file.name);
  }
}

Future<void> shareRankingImage(
  Uint8List imageBytes, {
  String fileName = 'ranking_pelada.png',
  String text = 'Ranking da Pelada 🏆⚽',
}) async {
  final file = XFile.fromData(
    imageBytes,
    mimeType: 'image/png',
    name: fileName,
  );
  try {
    await Share.shareXFiles([file], text: text);
  } catch (_) {
    await _downloadFallback([file]);
  }
}

Future<void> shareMultipleImages(
  List<({Uint8List bytes, String fileName})> images, {
  String text = '',
}) async {
  final files = images
      .map(
        (img) => XFile.fromData(
          img.bytes,
          mimeType: 'image/png',
          name: img.fileName,
        ),
      )
      .toList();
  try {
    await Share.shareXFiles(files, text: text.isNotEmpty ? text : null);
  } catch (_) {
    await _downloadFallback(files);
  }
}

Future<void> shareSessionText(String text) async {
  await Share.share(text);
}

Future<void> exportHistoryJson(String jsonString) async {
  throw UnsupportedError('Exportar histórico não é suportado na web.');
}

Future<void> shareCsvFile(
  String csvContent, {
  required String fileName,
  String? text,
}) async {
  throw UnsupportedError('Compartilhar CSV não é suportado na web.');
}
