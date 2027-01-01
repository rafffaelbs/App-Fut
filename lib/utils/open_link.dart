/// Abre um endereço no navegador. Devolve `false` onde isso não é possível
/// sem pacote novo (celular): a tela então oferece copiar o endereço.
library;

export 'open_link_stub.dart' if (dart.library.js_interop) 'open_link_web.dart';
