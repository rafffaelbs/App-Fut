/// Tipo da chave Pix para normalização do BR Code.
///
/// Use [PixKeyType.auto] para detecção automática ou um tipo explícito para
/// desambiguar números de 11 dígitos que são válidos tanto como CPF quanto
/// como celular.
enum PixKeyType {
  auto,
  cpf,
  cnpj,
  phone,
  email,
  random;

  static PixKeyType fromName(String? raw) {
    for (final value in PixKeyType.values) {
      if (value.name == raw) return value;
    }
    return PixKeyType.auto;
  }
}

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

  static final RegExp _whitespaceRegex = RegExp(r'\s+');
  static final RegExp _nonDigitRegex = RegExp(r'\D');
  static final RegExp _repeatedDigitsRegex = RegExp(r'^(\d)\1{10}$');
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Valida os dois dígitos verificadores de um CPF (módulo 11).
  static bool isValidCpfDigits(String digits) {
    if (digits.length != 11) return false;
    if (_repeatedDigitsRegex.hasMatch(digits)) return false;

    int calcDigit(int length) {
      var sum = 0;
      for (var i = 0; i < length; i++) {
        sum += int.parse(digits[i]) * (length + 1 - i);
      }
      final rem = (sum * 10) % 11;
      return rem == 10 ? 0 : rem;
    }

    return calcDigit(9) == int.parse(digits[9]) &&
        calcDigit(10) == int.parse(digits[10]);
  }

  /// Normaliza a chave Pix para o formato esperado pelo BR Code do BCB:
  /// - Telefone → `+55DDDNUMERO` (ou `+<digits>` se já tiver DDI)
  /// - CPF / CNPJ → apenas dígitos (11 ou 14)
  /// - E-mail e chave aleatória (EVP/UUID) → sem espaços
  ///
  /// No modo [PixKeyType.auto], uma sequência de 11 dígitos é validada pelo
  /// algoritmo de CPF (módulo 11): se for CPF válido, permanece como 11
  /// dígitos; caso contrário, se tiver formato de celular (DDD + 9 dígitos) ou
  /// formatação de telefone, vira `+55` + 11 dígitos.
  static String normalizePixKey(
    String raw, {
    PixKeyType type = PixKeyType.auto,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    switch (type) {
      case PixKeyType.email:
      case PixKeyType.random:
        return trimmed.replaceAll(_whitespaceRegex, '');
      case PixKeyType.cpf:
      case PixKeyType.cnpj:
        return trimmed.replaceAll(_nonDigitRegex, '');
      case PixKeyType.phone:
        return _normalizePhone(trimmed);
      case PixKeyType.auto:
        final noSpaces = trimmed.replaceAll(_whitespaceRegex, '');
        if (noSpaces.contains('@') || _uuidRegex.hasMatch(noSpaces)) {
          return noSpaces;
        }
        if (RegExp(r'[A-Za-z]').hasMatch(trimmed)) {
          return trimmed;
        }

        final digits = trimmed.replaceAll(_nonDigitRegex, '');
        if (digits.isEmpty) return trimmed;

        if (trimmed.startsWith('+')) {
          return _normalizePhone(trimmed);
        }
        if (digits.length == 14) {
          return digits;
        }
        if ((digits.length == 12 || digits.length == 13) &&
            digits.startsWith('55')) {
          return '+$digits';
        }
        if (digits.length == 10) {
          return '+55$digits';
        }
        if (digits.length == 11) {
          if (isValidCpfDigits(digits)) {
            return digits;
          }
          if (digits[2] == '9' ||
              trimmed.contains('(') ||
              trimmed.contains(')')) {
            return '+55$digits';
          }
          return digits;
        }
        return trimmed;
    }
  }

  static String _normalizePhone(String raw) {
    final digits = raw.replaceAll(_nonDigitRegex, '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('55') &&
        (digits.length == 12 || digits.length == 13)) {
      return '+$digits';
    }
    if (digits.length == 10 || digits.length == 11) {
      return '+55$digits';
    }
    return '+$digits';
  }

  /// Verifica se os dados mínimos para gerar o Pix Copia e Cola estão presentes.
  static bool canGenerate({
    required String pixKey,
    required String receiverName,
    required String receiverCity,
    PixKeyType pixKeyType = PixKeyType.auto,
  }) {
    return normalizePixKey(pixKey, type: pixKeyType).isNotEmpty &&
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
    PixKeyType pixKeyType = PixKeyType.auto,
  }) {
    if (!canGenerate(
      pixKey: pixKey,
      receiverName: receiverName,
      receiverCity: receiverCity,
      pixKeyType: pixKeyType,
    )) {
      return null;
    }
    return generate(
      pixKey: pixKey,
      receiverName: receiverName,
      receiverCity: receiverCity,
      amountCents: amountCents,
      txId: txId,
      pixKeyType: pixKeyType,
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
    PixKeyType pixKeyType = PixKeyType.auto,
  }) {
    final cleanKey = normalizePixKey(pixKey, type: pixKeyType);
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
