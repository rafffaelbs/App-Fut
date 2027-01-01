import 'package:flutter_test/flutter_test.dart';
import 'package:app_do_fut/utils/pix_brcode_generator.dart';

void main() {
  group('PixBrCodeGenerator', () {
    test('crc16Ccitt calcula vetor conhecido EMV (123456789 -> 29B1)', () {
      expect(PixBrCodeGenerator.crc16Ccitt('123456789'), '29B1');
    });

    test('gera payload EMV válido com valor, sem acento e truncado', () {
      final code = PixBrCodeGenerator.generate(
        pixKey: 'chave@exemplo.com',
        receiverName: 'João Conceição da Silva Sauro Júnior',
        receiverCity: 'São José dos Campos',
        amountCents: 1250,
      );

      expect(code.startsWith('000201'), isTrue);
      expect(code, contains('26390014br.gov.bcb.pix0117chave@exemplo.com'));
      expect(code, contains('52040000'));
      expect(code, contains('5303986'));
      expect(code, contains('540512.50'));
      expect(code, contains('5802BR'));
      // Nome sem acento e truncado em até 25 chars
      expect(code, contains('5925Joao Conceicao da Silva S'));
      // Cidade sem acento e truncada em até 15 chars
      expect(code, contains('6015Sao Jose dos Ca'));
      expect(code, contains('62070503***'));
      expect(code.substring(code.length - 8, code.length - 4), '6304');
      expect(PixBrCodeGenerator.verifyCrc(code), isTrue);
    });

    test('omite campo 54 quando amountCents é null ou zero', () {
      final noAmount = PixBrCodeGenerator.generate(
        pixKey: '12345678900',
        receiverName: 'Ana',
        receiverCity: 'Recife',
      );
      expect(noAmount, isNot(contains('5405')));
      expect(noAmount, contains('53039865802BR'));
      expect(PixBrCodeGenerator.verifyCrc(noAmount), isTrue);

      final zeroAmount = PixBrCodeGenerator.generate(
        pixKey: '12345678900',
        receiverName: 'Ana',
        receiverCity: 'Recife',
        amountCents: 0,
      );
      expect(zeroAmount, contains('53039865802BR'));
      expect(PixBrCodeGenerator.verifyCrc(zeroAmount), isTrue);
    });

    test('tryGenerate retorna null quando falta chave, nome ou cidade', () {
      expect(
        PixBrCodeGenerator.tryGenerate(
          pixKey: '',
          receiverName: 'Ana',
          receiverCity: 'Recife',
        ),
        isNull,
      );
      expect(
        PixBrCodeGenerator.tryGenerate(
          pixKey: 'chave@exemplo.com',
          receiverName: '   ',
          receiverCity: 'Recife',
        ),
        isNull,
      );
      expect(
        PixBrCodeGenerator.tryGenerate(
          pixKey: 'chave@exemplo.com',
          receiverName: 'Ana',
          receiverCity: '',
        ),
        isNull,
      );
    });

    test('verifyCrc detecta payload adulterado', () {
      final code = PixBrCodeGenerator.generate(
        pixKey: 'chave@exemplo.com',
        receiverName: 'Ana',
        receiverCity: 'Recife',
        amountCents: 1500,
      );
      final tampered = code.replaceFirst('15.00', '16.00');
      expect(PixBrCodeGenerator.verifyCrc(tampered), isFalse);
    });
  });
}
