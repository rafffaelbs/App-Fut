import 'dart:typed_data';

import 'retrospective_share_helper_stub.dart'
    if (dart.library.io) 'retrospective_share_helper_io.dart'
    if (dart.library.js_interop) 'retrospective_share_helper_web.dart' as impl;

/// Compartilha uma ou mais imagens PNG da retrospectiva.
///
/// No celular/desktop (IO), grava em arquivos temporários e abre o diálogo
/// nativo via `share_plus` (`Share.shareXFiles`).
/// Na web, usa Web Share API do navegador com download automático quando não suportado.
Future<void> shareRetrospectiveImages(
  List<Uint8List> images, {
  String filePrefix = 'retrospectiva',
  String text = 'Retrospectiva do Fut',
}) =>
    impl.shareRetrospectiveImages(
      images,
      filePrefix: filePrefix,
      text: text,
    );
