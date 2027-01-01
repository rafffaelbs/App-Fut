import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> shareRankingImage(
  Uint8List imageBytes, {
  String fileName = 'ranking_pelada.png',
  String text = 'Ranking da Pelada 🏆⚽',
}) async {
  final dir = await getTemporaryDirectory();
  final file = await File(
    '${dir.path}/$fileName',
  ).writeAsBytes(imageBytes);

  await Share.shareXFiles([
    XFile(file.path),
  ], text: text);
}

Future<void> shareSessionText(String text) async {
  await Share.share(text);
}

Future<void> exportHistoryJson(String jsonString) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/match_history_full.json');
  await file.writeAsString(jsonString);

  await Share.shareXFiles([
    XFile(file.path),
  ], text: 'Backup Completo das Partidas');
}

Future<void> shareCsvFile(
  String csvContent, {
  required String fileName,
  String? text,
}) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/$fileName');
  await file.writeAsString(csvContent);

  await Share.shareXFiles([
    XFile(file.path, mimeType: 'text/csv'),
  ], text: text);
}
