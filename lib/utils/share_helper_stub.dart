import 'dart:typed_data';

Future<void> shareRankingImage(
  Uint8List imageBytes, {
  String fileName = 'ranking_pelada.png',
  String text = 'Ranking da Pelada 🏆⚽',
}) async {
  throw UnsupportedError('Compartilhar ranking não é suportado na web.');
}

Future<void> shareMultipleImages(
  List<({Uint8List bytes, String fileName})> images, {
  String text = '',
}) async {
  throw UnsupportedError('Compartilhar imagens não é suportado na web.');
}

Future<void> shareSessionText(String text) async {
  throw UnsupportedError('Compartilhar texto não é suportado na web.');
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
