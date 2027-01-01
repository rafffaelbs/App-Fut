/// Gerador offline de Pix Copia e Cola (BR Code EMV) em Dart puro, sem pacotes
/// externos.
///
/// Especificação: Manual de Padrões para Iniciação do Pix (BCB) — EMV QRCPS MPM.
/// - ID `00`: Payload Format Indicator (`01`)
/// - ID `26`: Merchant Account Information (`00` = `br.gov.bcb.pix`, `01` = chave)
/// - ID `52`: Merchant Category Code (`0000`)
/// - ID `53`: Transaction Currency (`986` = BRL)
/// - ID `54`: Transaction Amount (opcional, ponto e 2 casas decimais)
/// - ID `58`: Country Code (`BR`)
/// - ID `59`: Merchant Name (sem acento, truncado em 25 chars)
/// - ID `60`: Merchant City (sem acento, truncada em 15 chars)
/// - ID `62`: Additional Data Field Template (`05` = txid, padrão `***`)
/// - ID `63`: CRC16-CCITT (`0x1021`, init `0xFFFF`, 4 chars hex maiúsculos)
class PixBrCodeGenerator {
  const PixBrCodeGenerator._();

  static const String _pixGui = 'br.gov.bcb.pix';
  static const int maxMerchantNameLength = 25;
  static const int maxMerchantCityLength = 15;
  static const int maxTxIdLength = 25;

  /// Verifica se os dados mínimos para gerar o Pix Copia e Cola estão presentes.
  static bool canGenerate({
    required String pixKey,
    required String receiverName,
    required String receiverCity,
  }) {
    return pixKey.trim().isNotEmpty &&
        sanitizeField(receiverName, maxMerchantNameLength).isNotEmpty &&
        sanitizeField(receiverCity, maxMerchantCityLength).isNotEmpty;
  }

  /// Gera o payload EMV BR Code válido, ou retorna `null` se faltar chave,
  /// nome ou cidade.
  static String? tryGenerate({
    required String pixKey,
    required String receiverName,
    required String receiverCity,
    int? amountCents,
    String txId = '***',
  }) {
    if (!canGenerate(
      pixKey: pixKey,
      receiverName: receiverName,
      receiverCity: receiverCity,
    )) {
      return null;
    }
    return generate(
      pixKey: pixKey,
      receiverName: receiverName,
      receiverCity: receiverCity,
      amountCents: amountCents,
      txId: txId,
    );
  }

  /// Gera o payload EMV BR Code válido. Lança [ArgumentError] se faltar chave,
  /// nome ou cidade.
  static String generate({
    required String pixKey,
    required String receiverName,
    required String receiverCity,
    int? amountCents,
    String txId = '***',
  }) {
    final cleanKey = pixKey.trim();
    if (cleanKey.isEmpty) {
      throw ArgumentError.value(pixKey, 'pixKey', 'Chave Pix obrigatória');
    }

    final cleanName = sanitizeField(receiverName, maxMerchantNameLength);
    if (cleanName.isEmpty) {
      throw ArgumentError.value(
        receiverName,
        'receiverName',
        'Nome de quem recebe obrigatório',
      );
    }

    final cleanCity = sanitizeField(receiverCity, maxMerchantCityLength);
    if (cleanCity.isEmpty) {
      throw ArgumentError.value(
        receiverCity,
        'receiverCity',
        'Cidade de quem recebe obrigatória',
      );
    }

    final cleanTxId = _sanitizeTxId(txId);

    final merchantAccount =
        _tlv('00', _pixGui) + _tlv('01', cleanKey);

    final additionalData = _tlv('05', cleanTxId);

    final buffer = StringBuffer()
      ..write(_tlv('00', '01'))
      ..write(_tlv('26', merchantAccount))
      ..write(_tlv('52', '0000'))
      ..write(_tlv('53', '986'));

    if (amountCents != null && amountCents > 0) {
      final reais = amountCents ~/ 100;
      final cents = (amountCents % 100).toString().padLeft(2, '0');
      buffer.write(_tlv('54', '$reais.$cents'));
    }

    buffer
      ..write(_tlv('58', 'BR'))
      ..write(_tlv('59', cleanName))
      ..write(_tlv('60', cleanCity))
      ..write(_tlv('62', additionalData))
      ..write('6304');

    final withoutCrc = buffer.toString();
    final crc = crc16Ccitt(withoutCrc);
    return '$withoutCrc$crc';
  }

  /// Monta um campo TLV (Tag-Length-Value) com tamanho de 2 dígitos.
  static String _tlv(String id, String value) {
    final len = value.length.toString().padLeft(2, '0');
    return '$id$len$value';
  }

  /// Remove acentos e caracteres não-ASCII, normaliza espaços e trunca em
  /// [maxLength].
  static String sanitizeField(String input, int maxLength) {
    final noAccents = stripAccents(input.trim());
    final cleaned = noAccents
        .replaceAll(RegExp(r'[^A-Za-z0-9 .,\-/@]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length <= maxLength) return cleaned;
    return cleaned.substring(0, maxLength).trimRight();
  }

  static String _sanitizeTxId(String txId) {
    final trimmed = txId.trim();
    if (trimmed.isEmpty || trimmed == '***') return '***';
    final cleaned = stripAccents(trimmed)
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (cleaned.isEmpty) return '***';
    return cleaned.length <= maxTxIdLength
        ? cleaned
        : cleaned.substring(0, maxTxIdLength);
  }

  /// Remove acentos de letras comuns em português mantendo a caixa original.
  static String stripAccents(String input) {
    const map = <String, String>{
      'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
      'Á': 'A', 'À': 'A', 'Â': 'A', 'Ã': 'A', 'Ä': 'A',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'É': 'E', 'È': 'E', 'Ê': 'E', 'Ë': 'E',
      'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
      'Í': 'I', 'Ì': 'I', 'Î': 'I', 'Ï': 'I',
      'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
      'Ó': 'O', 'Ò': 'O', 'Ô': 'O', 'Õ': 'O', 'Ö': 'O',
      'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
      'Ú': 'U', 'Ù': 'U', 'Û': 'U', 'Ü': 'U',
      'ç': 'c', 'Ç': 'C', 'ñ': 'n', 'Ñ': 'N',
    };
    final out = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      out.write(map[ch] ?? ch);
    }
    return out.toString();
  }

  /// Calcula CRC16-CCITT (polinômio `0x1021`, valor inicial `0xFFFF`).
  static String crc16Ccitt(String payload) {
    var crc = 0xFFFF;
    const polynomial = 0x1021;

    for (var i = 0; i < payload.length; i++) {
      crc ^= (payload.codeUnitAt(i) & 0xFF) << 8;
      for (var bit = 0; bit < 8; bit++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ polynomial) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }

    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  /// Valida se o CRC16 no final de um payload BR Code confere com o conteúdo.
  static bool verifyCrc(String brCode) {
    if (brCode.length < 8) return false;
    final tagAndLen = brCode.substring(brCode.length - 8, brCode.length - 4);
    if (tagAndLen != '6304') return false;
    final body = brCode.substring(0, brCode.length - 4);
    final provided = brCode.substring(brCode.length - 4).toUpperCase();
    return crc16Ccitt(body) == provided;
  }
}
