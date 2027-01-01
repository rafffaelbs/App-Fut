import 'dart:typed_data';

import 'share_helper_stub.dart'
    if (dart.library.io) 'share_helper_io.dart'
    if (dart.library.js_interop) 'share_helper_web.dart' as impl;

/// Compartilha a imagem do ranking renderizada via bytes.
///
/// No celular/desktop (IO), grava em arquivo temporário e abre o diálogo nativo do sistema via `share_plus`.
/// Na web, usa Web Share API do navegador com download automático quando não suportado.
Future<void> shareRankingImage(
  Uint8List imageBytes, {
  String fileName = 'ranking_pelada.png',
  String text = 'Ranking da Pelada 🏆⚽',
}) =>
    impl.shareRankingImage(
      imageBytes,
      fileName: fileName,
      text: text,
    );

/// Compartilha múltiplas imagens em uma única ação, com legenda opcional.
///
/// No celular/desktop (IO), grava em arquivos temporários e abre o diálogo
/// nativo via `share_plus` (`Share.shareXFiles`).
/// Na web, lança [UnsupportedError] caso invocado indevidamente.
Future<void> shareMultipleImages(
  List<({Uint8List bytes, String fileName})> images, {
  String text = '',
}) =>
    impl.shareMultipleImages(images, text: text);

/// Compartilha um resumo em texto (ex.: resumo da pelada para o WhatsApp).
///
/// No celular/desktop (IO), abre o diálogo nativo do sistema via `share_plus`.
/// Na web, lança [UnsupportedError] caso invocado indevidamente.
Future<void> shareSessionText(String text) => impl.shareSessionText(text);

/// Exporta o histórico completo de partidas em formato JSON indentado.
///
/// No celular/desktop (IO), grava o JSON em arquivo temporário e abre o diálogo nativo de compartilhamento.
/// Na web, lança [UnsupportedError] caso invocado indevidamente (o botão deve ser ocultado na interface).
Future<void> exportHistoryJson(String jsonString) =>
    impl.exportHistoryJson(jsonString);

/// Compartilha um arquivo CSV gerado em memória (ex.: planilha modelo Peladex).
///
/// No celular/desktop (IO), grava o arquivo em pasta temporária e abre o
/// diálogo nativo via `share_plus`. Na web, lança [UnsupportedError].
Future<void> shareCsvFile(
  String csvContent, {
  required String fileName,
  String? text,
}) =>
    impl.shareCsvFile(csvContent, fileName: fileName, text: text);
