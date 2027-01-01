import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Fallback web/stub para compartilhar CSVs em memória sem `dart:io`.
Future<void> shareVotesCsvFiles(
  Map<String, String> filesByName, {
  String? subject,
}) async {
  if (filesByName.isEmpty) return;
  final xFiles = filesByName.entries
      .map(
        (e) => XFile.fromData(
          Uint8List.fromList(utf8.encode(e.value)),
          mimeType: 'text/csv',
          name: e.key,
        ),
      )
      .toList();

  await Share.shareXFiles(
    xFiles,
    subject: subject ?? 'Votos exportados',
  );
}
