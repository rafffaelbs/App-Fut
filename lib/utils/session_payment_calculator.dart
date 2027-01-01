import '../models/session_payment_model.dart';
import 'pix_brcode_generator.dart';
import 'whatsapp_list_parser.dart';

/// Resumo calculado de cobrança da pelada.
class PaymentSummary {
  final int amountPerPersonCents;
  final int payingCount;
  final int paidCount;
  final int exemptCount;
  final int debtorCount;
  final int totalExpectedCents;
  final int totalCollectedCents;
  final int totalMissingCents;
  final List<SessionPaymentEntry> debtors;

  const PaymentSummary({
    required this.amountPerPersonCents,
    required this.payingCount,
    required this.paidCount,
    required this.exemptCount,
    required this.debtorCount,
    required this.totalExpectedCents,
    required this.totalCollectedCents,
    required this.totalMissingCents,
    required this.debtors,
  });
}

/// Resultado da leitura de uma lista de pagamento colada do WhatsApp,
/// pronto para exibir no preview antes de aplicar.
class PaymentPastePreview {
  final List<WhatsappListEntry> entries;
  final int? amountCents;
  final String? pixKey;
  final String? receiverName;

  const PaymentPastePreview({
    required this.entries,
    this.amountCents,
    this.pixKey,
    this.receiverName,
  });

  List<WhatsappListEntry> get checkedEntries =>
      entries.where((e) => e.hasCheckmark && !e.isSubstitute).toList();

  bool get hasHeaderChanges =>
      amountCents != null ||
      (pixKey != null && pixKey!.isNotEmpty) ||
      (receiverName != null && receiverName!.isNotEmpty);
}

/// Cálculos puros, parser e formatadores de mensagem de pagamento (Item 5).
class SessionPaymentCalculator {
  const SessionPaymentCalculator._();

  /// Divide [totalCents] igualmente entre [payingCount] pessoas, arredondando
  /// SEMPRE para cima no centavo: `(totalCentavos + pagantes - 1) ~/ pagantes`.
  static int splitUpToCent({
    required int totalCents,
    required int payingCount,
  }) {
    if (totalCents <= 0 || payingCount <= 0) return 0;
    return (totalCents + payingCount - 1) ~/ payingCount;
  }

  /// Calcula o resumo financeiro completo de uma pelada.
  static PaymentSummary summarize(SessionPaymentData data) {
    final paying = data.entries.where((e) => !e.exempt).toList();
    final exemptCount = data.entries.length - paying.length;
    final paidCount = paying.where((e) => e.paid).length;
    final debtors = paying.where((e) => !e.paid).toList();

    final int perPerson;
    switch (data.mode) {
      case PaymentBillingMode.free:
        perPerson = 0;
        break;
      case PaymentBillingMode.perPerson:
        perPerson = data.perPersonCents < 0 ? 0 : data.perPersonCents;
        break;
      case PaymentBillingMode.splitTotal:
        perPerson = splitUpToCent(
          totalCents: data.totalCourtCents,
          payingCount: paying.length,
        );
        break;
    }

    final totalExpected = paying.length * perPerson;
    final totalCollected = paidCount * perPerson;
    final totalMissing = debtors.length * perPerson;

    return PaymentSummary(
      amountPerPersonCents: perPerson,
      payingCount: paying.length,
      paidCount: paidCount,
      exemptCount: exemptCount,
      debtorCount: debtors.length,
      totalExpectedCents: totalExpected,
      totalCollectedCents: totalCollected,
      totalMissingCents: totalMissing,
      debtors: debtors,
    );
  }

  /// Formata centavos no padrão brasileiro sem símbolo: `12,50`.
  static String formatCentsBrl(int cents) {
    final safe = cents < 0 ? 0 : cents;
    final reais = safe ~/ 100;
    final frac = (safe % 100).toString().padLeft(2, '0');
    return '$reais,$frac';
  }

  /// Converte texto digitado ou colado (`12,50`, `12.50`, `R$ 12,50`, `1.200,50`,
  /// `15`) em centavos. Retorna `null` se não for um número válido.
  static int? parseCurrencyToCents(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return null;
    s = s.replaceAll(RegExp(r'[Rr]\$'), '').replaceAll(' ', '').trim();
    if (s.isEmpty) return null;

    // Mantém apenas dígitos, vírgula e ponto.
    final match = RegExp(r'(\d[\d.,]*)').firstMatch(s);
    if (match == null) return null;
    var numStr = match.group(1)!;

    final lastComma = numStr.lastIndexOf(',');
    final lastDot = numStr.lastIndexOf('.');

    if (lastComma != -1 && lastDot != -1) {
      // O último separador é o decimal.
      if (lastComma > lastDot) {
        numStr = numStr.replaceAll('.', '').replaceAll(',', '.');
      } else {
        numStr = numStr.replaceAll(',', '');
      }
    } else if (lastComma != -1) {
      // Vírgula única: trata como decimal se tiver 1 ou 2 casas no fim.
      final parts = numStr.split(',');
      if (parts.length == 2 && parts[1].length <= 2) {
        numStr = '${parts[0]}.${parts[1]}';
      } else {
        numStr = numStr.replaceAll(',', '');
      }
    } else if (lastDot != -1) {
      final parts = numStr.split('.');
      if (parts.length == 2 && parts[1].length <= 2) {
        numStr = '${parts[0]}.${parts[1]}';
      } else {
        numStr = numStr.replaceAll('.', '');
      }
    }

    final parsed = double.tryParse(numStr);
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed < 0) {
      return null;
    }
    return (parsed * 100).round();
  }

  /// Gera o Pix Copia e Cola para o valor por pessoa atual (ou `null` se não
  /// houver cobrança ou faltarem chave/nome/cidade).
  static String? buildPixBrCode(SessionPaymentData data) {
    if (data.mode == PaymentBillingMode.free) return null;
    final summary = summarize(data);
    return PixBrCodeGenerator.tryGenerate(
      pixKey: data.pixKey,
      pixKeyType: data.pixKeyType,
      receiverName: data.receiverName,
      receiverCity: data.receiverCity,
      amountCents:
          summary.amountPerPersonCents > 0 ? summary.amountPerPersonCents : null,
    );
  }

  /// Monta a mensagem "Enviar lista" no formato do grupo.
  static String formatFullListMessage(SessionPaymentData data) {
    final summary = summarize(data);
    final brCode = buildPixBrCode(data);
    final lines = <String>[];

    final title = (data.headerTitle ?? '').trim();
    if (title.isNotEmpty) lines.add(title);

    final schedule = (data.headerSchedule ?? '').trim();
    if (schedule.isNotEmpty) lines.add(schedule);

    final location = (data.headerLocation ?? '').trim();
    if (location.isNotEmpty) lines.add(location);

    if (data.mode == PaymentBillingMode.free) {
      lines.add('Quadra de graça');
    } else {
      lines.add('💸 ${formatCentsBrl(summary.amountPerPersonCents)}');
      if (data.pixKey.trim().isNotEmpty) {
        lines.add('Pix: ${data.pixKey.trim()}');
      }
      if (data.receiverName.trim().isNotEmpty) {
        lines.add('(${data.receiverName.trim()})');
      }
      if (brCode != null) {
        lines.add('');
        lines.add('Pix Copia e Cola:');
        lines.add(brCode);
      }
    }

    lines.add('');

    for (var i = 0; i < data.entries.length; i++) {
      final entry = data.entries[i];
      final num = i + 1;
      if (entry.exempt) {
        final reason = (entry.exemptReason ?? '').trim();
        final suffix = reason.isNotEmpty ? '(isento: $reason)' : '(isento)';
        lines.add('$num. ${entry.name} $suffix');
      } else if (entry.paid) {
        lines.add('$num. ${entry.name} ✅');
      } else {
        lines.add('$num. ${entry.name}');
      }
    }

    return lines.join('\n').trimRight();
  }

  /// Monta a mensagem "Enviar devedores" com apenas quem falta pagar
  /// (nem pago nem isento), valor individual, total faltante e Pix Copia e Cola.
  static String formatDebtorsMessage(SessionPaymentData data) {
    final summary = summarize(data);
    final lines = <String>[];

    final title = (data.headerTitle ?? '').trim();
    if (data.mode == PaymentBillingMode.free) {
      return title.isNotEmpty
          ? '$title\nQuadra de graça — sem cobrança.'
          : 'Quadra de graça — sem cobrança.';
    }

    if (summary.debtors.isEmpty) {
      return title.isNotEmpty
          ? '$title\nTodo mundo já pagou! ✅'
          : 'Todo mundo já pagou! ✅';
    }

    if (title.isNotEmpty) lines.add(title);
    lines.add('Falta pagar:');
    lines.add('💸 ${formatCentsBrl(summary.amountPerPersonCents)} por pessoa');
    lines.add(
      'Total faltante: R\$ ${formatCentsBrl(summary.totalMissingCents)}',
    );

    if (data.pixKey.trim().isNotEmpty) {
      lines.add('Pix: ${data.pixKey.trim()}');
    }
    if (data.receiverName.trim().isNotEmpty) {
      lines.add('(${data.receiverName.trim()})');
    }

    final brCode = buildPixBrCode(data);
    if (brCode != null) {
      lines.add('');
      lines.add('Pix Copia e Cola:');
      lines.add(brCode);
    }

    lines.add('');
    for (var i = 0; i < summary.debtors.length; i++) {
      lines.add('${i + 1}. ${summary.debtors[i].name}');
    }

    return lines.join('\n').trimRight();
  }

  /// Faz parse de uma lista colada para pagamento:
  /// - Linhas numeradas e quem tem `✅` (via [WhatsappListParser]).
  /// - Valor no cabeçalho com `💸` (ex.: `💸 12,50`).
  /// - Chave Pix no cabeçalho (`Pix: chave@exemplo.com`).
  /// - Nome de quem recebe na linha seguinte entre parênteses (`(Nome)`).
  static PaymentPastePreview parsePaymentPaste(String text) {
    final entries = WhatsappListParser.parse(text);

    int? amountCents;
    String? pixKey;
    String? receiverName;

    final rawLines = text.split(RegExp(r'\r?\n'));
    final pixRegex = RegExp(r'^\s*pix\s*[:\-]\s*(.+)$', caseSensitive: false);
    final receiverRegex = RegExp(r'^\s*\(([^()]{2,60})\)\s*$');

    for (var i = 0; i < rawLines.length; i++) {
      final line = rawLines[i].trim();
      if (line.isEmpty) continue;

      if (amountCents == null && line.contains('💸')) {
        final afterEmoji = line.replaceAll('💸', '').trim();
        amountCents = parseCurrencyToCents(afterEmoji);
      }

      if (pixKey == null) {
        final pixMatch = pixRegex.firstMatch(line);
        if (pixMatch != null) {
          final candidate = pixMatch.group(1)?.trim() ?? '';
          if (candidate.isNotEmpty) {
            pixKey = candidate;
            // Tenta ler "(Nome de quem recebe)" na próxima linha não vazia.
            for (var j = i + 1; j < rawLines.length; j++) {
              final next = rawLines[j].trim();
              if (next.isEmpty) continue;
              final recMatch = receiverRegex.firstMatch(next);
              if (recMatch != null) {
                receiverName = recMatch.group(1)?.trim();
              }
              break;
            }
          }
        }
      }
    }

    return PaymentPastePreview(
      entries: entries,
      amountCents: amountCents,
      pixKey: pixKey,
      receiverName: receiverName,
    );
  }
}
