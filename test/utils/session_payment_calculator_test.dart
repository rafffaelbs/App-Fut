import 'package:flutter_test/flutter_test.dart';
import 'package:app_do_fut/models/session_payment_model.dart';
import 'package:app_do_fut/utils/pix_brcode_generator.dart';
import 'package:app_do_fut/utils/session_payment_calculator.dart';

void main() {
  group('SessionPaymentCalculator', () {
    test('splitUpToCent arredonda sempre para cima no centavo', () {
      // R$ 100,00 / 3 = 33,3333... -> 33,34
      expect(
        SessionPaymentCalculator.splitUpToCent(totalCents: 10000, payingCount: 3),
        3334,
      );
      // R$ 100,00 / 4 = 25,00 exato
      expect(
        SessionPaymentCalculator.splitUpToCent(totalCents: 10000, payingCount: 4),
        2500,
      );
      // 0 pagantes -> 0
      expect(
        SessionPaymentCalculator.splitUpToCent(totalCents: 10000, payingCount: 0),
        0,
      );
      // 1 centavo / 2 -> 1 centavo
      expect(
        SessionPaymentCalculator.splitUpToCent(totalCents: 1, payingCount: 2),
        1,
      );
    });

    test('parseCurrencyToCents aceita formatos brasileiros e ponto decimal', () {
      expect(SessionPaymentCalculator.parseCurrencyToCents('12,50'), 1250);
      expect(SessionPaymentCalculator.parseCurrencyToCents('R\$ 12,50'), 1250);
      expect(SessionPaymentCalculator.parseCurrencyToCents('12.50'), 1250);
      expect(SessionPaymentCalculator.parseCurrencyToCents('1.200,75'), 120075);
      expect(SessionPaymentCalculator.parseCurrencyToCents('15'), 1500);
      expect(SessionPaymentCalculator.parseCurrencyToCents(''), isNull);
      expect(SessionPaymentCalculator.parseCurrencyToCents('abc'), isNull);
    });

    test('summarize respeita modos perPerson, splitTotal (com isentos) e free', () {
      const entries = [
        SessionPaymentEntry(playerId: '1', name: 'Ana', paid: true),
        SessionPaymentEntry(playerId: '2', name: 'Beto', paid: false),
        SessionPaymentEntry(playerId: '3', name: 'Caio', paid: false),
        SessionPaymentEntry(
          playerId: '4',
          name: 'Davi',
          exempt: true,
          exemptReason: 'Goleiro',
        ),
      ];

      final split = SessionPaymentCalculator.summarize(
        const SessionPaymentData(
          sessionId: 's1',
          mode: PaymentBillingMode.splitTotal,
          totalCourtCents: 10000,
          entries: entries,
        ),
      );
      expect(split.payingCount, 3);
      expect(split.exemptCount, 1);
      expect(split.paidCount, 1);
      expect(split.debtorCount, 2);
      expect(split.amountPerPersonCents, 3334);
      expect(split.totalCollectedCents, 3334);
      expect(split.totalMissingCents, 6668);

      final free = SessionPaymentCalculator.summarize(
        const SessionPaymentData(
          sessionId: 's1',
          mode: PaymentBillingMode.free,
          totalCourtCents: 10000,
          perPersonCents: 1500,
          entries: entries,
        ),
      );
      expect(free.amountPerPersonCents, 0);
      expect(free.totalMissingCents, 0);
    });

    test('formatFullListMessage e formatDebtorsMessage incluem Pix Copia e Cola', () {
      const data = SessionPaymentData(
        sessionId: 's1',
        mode: PaymentBillingMode.perPerson,
        perPersonCents: 1250,
        pixKey: 'chave@exemplo.com',
        receiverName: 'Ana Silva',
        receiverCity: 'Recife',
        headerTitle: 'Futsal 05/12 Sábado',
        headerSchedule: '09:00 as 12:00',
        headerLocation: '📍Quadra',
        entries: [
          SessionPaymentEntry(playerId: '1', name: 'Ana', paid: true),
          SessionPaymentEntry(playerId: '2', name: 'Beto', paid: false),
          SessionPaymentEntry(
            playerId: '3',
            name: 'Caio',
            exempt: true,
            exemptReason: 'Goleiro',
          ),
          SessionPaymentEntry(playerId: '4', name: 'Davi', paid: false),
        ],
      );

      final fullList = SessionPaymentCalculator.formatFullListMessage(data);
      expect(fullList, contains('Futsal 05/12 Sábado'));
      expect(fullList, contains('09:00 as 12:00'));
      expect(fullList, contains('📍Quadra'));
      expect(fullList, contains('💸 12,50'));
      expect(fullList, contains('Pix: chave@exemplo.com'));
      expect(fullList, contains('(Ana Silva)'));
      expect(fullList, contains('Pix Copia e Cola:'));
      expect(fullList, contains('1. Ana ✅'));
      expect(fullList, contains('2. Beto'));
      expect(fullList, contains('3. Caio (isento: Goleiro)'));

      final expectedCode = PixBrCodeGenerator.generate(
        pixKey: 'chave@exemplo.com',
        receiverName: 'Ana Silva',
        receiverCity: 'Recife',
        amountCents: 1250,
      );
      expect(fullList, contains(expectedCode));

      final debtors = SessionPaymentCalculator.formatDebtorsMessage(data);
      expect(debtors, contains('Falta pagar:'));
      expect(debtors, contains('💸 12,50 por pessoa'));
      expect(debtors, contains('Total faltante: R\$ 25,00'));
      expect(debtors, contains('1. Beto'));
      expect(debtors, contains('2. Davi'));
      expect(debtors, isNot(contains('Ana ✅')));
      expect(debtors, isNot(contains('Caio')));
      expect(debtors, contains(expectedCode));
    });

    test('parsePaymentPaste lê ✅, 💸, chave Pix e nome do recebedor', () {
      const text = '''
Futsal 05/12 Sábado
09:00 as 12:00
📍Quadra
💸 12,50
Pix: chave@exemplo.com
(Ana Silva)

1. Ana ✅
2. Beto ✅
3. Caio
''';

      final preview = SessionPaymentCalculator.parsePaymentPaste(text);
      expect(preview.amountCents, 1250);
      expect(preview.pixKey, 'chave@exemplo.com');
      expect(preview.receiverName, 'Ana Silva');
      expect(preview.entries.length, 3);
      expect(preview.checkedEntries.map((e) => e.name), ['Ana', 'Beto']);
      expect(preview.entries[2].hasCheckmark, isFalse);
    });
  });
}
