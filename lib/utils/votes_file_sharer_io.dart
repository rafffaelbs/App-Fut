import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Grava todos os CSVs em uma pasta temporária e compartilha juntos.
Future<void> shareVotesCsvFiles(
  Map<String, String> filesByName, {
  String? subject,
}) async {
  if (filesByName.isEmpty) return;
  final dir = await getTemporaryDirectory();
  final exportDir = Directory(
    '${dir.path}/votos_export_${DateTime.now().millisecondsSinceEpoch}',
  );
  await exportDir.create(recursive: true);

  final xFiles = <XFile>[];
  for (final entry in filesByName.entries) {
    final file = File('${exportDir.path}/${entry.key}');
    await file.writeAsBytes(utf8.encode(entry.value), flush: true);
    xFiles.add(XFile(file.path, mimeType: 'text/csv', name: entry.key));
  }

  await Share.shareXFiles(
    xFiles,
    subject: subject ?? 'Votos exportados',
  );
}
