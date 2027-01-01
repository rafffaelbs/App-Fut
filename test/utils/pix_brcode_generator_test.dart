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

    group('normalização de chave Pix', () {
      test('telefone formatado vira +55DDDNUMERO no BR Code', () {
        const inputs = [
          '(11) 99999-8888',
          '11 99999-8888',
          '5511999998888',
          '+55 (11) 99999-8888',
          '11999998888',
        ];
        for (final raw in inputs) {
          final code = PixBrCodeGenerator.generate(
            pixKey: raw,
            receiverName: 'Ana',
            receiverCity: 'Recife',
            amountCents: 1000,
          );
          expect(
            code,
            contains('26360014br.gov.bcb.pix0114+5511999998888'),
            reason: 'Falhou para entrada: $raw',
          );
          expect(PixBrCodeGenerator.verifyCrc(code), isTrue);
        }
      });

      test('CPF formatado válido vira apenas 11 dígitos', () {
        // CPF fictício válido (módulo 11)
        final code = PixBrCodeGenerator.generate(
          pixKey: '529.982.247-25',
          receiverName: 'Ana',
          receiverCity: 'Recife',
        );
        expect(code, contains('26330014br.gov.bcb.pix011152998224725'));
        expect(PixBrCodeGenerator.verifyCrc(code), isTrue);
      });

      test('11 dígitos que não são CPF válido com formato celular viram +55', () {
        // 11999998888 tem dígitos verificadores inválidos para CPF
        expect(PixBrCodeGenerator.isValidCpfDigits('11999998888'), isFalse);
        final code = PixBrCodeGenerator.generate(
          pixKey: '11999998888',
          receiverName: 'Ana',
          receiverCity: 'Recife',
        );
        expect(code, contains('26360014br.gov.bcb.pix0114+5511999998888'));
        expect(PixBrCodeGenerator.verifyCrc(code), isTrue);
      });

      test('11 dígitos ambíguos (CPF válido e formato celular) respeitam tipo explícito', () {
        // 11987654374 é matematicamente válido como CPF e tem formato DDD+9 dígitos
        const ambiguous = '11987654374';
        expect(PixBrCodeGenerator.isValidCpfDigits(ambiguous), isTrue);

        // No modo auto, CPF válido é tratado como CPF (11 dígitos)
        final autoCode = PixBrCodeGenerator.generate(
          pixKey: ambiguous,
          receiverName: 'Ana',
          receiverCity: 'Recife',
        );
        expect(autoCode, contains('26330014br.gov.bcb.pix0111$ambiguous'));

        // Com tipo explícito cpf
        final cpfCode = PixBrCodeGenerator.generate(
          pixKey: ambiguous,
          pixKeyType: PixKeyType.cpf,
          receiverName: 'Ana',
          receiverCity: 'Recife',
        );
        expect(cpfCode, contains('26330014br.gov.bcb.pix0111$ambiguous'));

        // Com tipo explícito phone
        final phoneCode = PixBrCodeGenerator.generate(
          pixKey: ambiguous,
          pixKeyType: PixKeyType.phone,
          receiverName: 'Ana',
          receiverCity: 'Recife',
        );
        expect(phoneCode, contains('26360014br.gov.bcb.pix0114+55$ambiguous'));
        expect(PixBrCodeGenerator.verifyCrc(phoneCode), isTrue);
      });

      test('CNPJ formatado vira apenas 14 dígitos', () {
        final code = PixBrCodeGenerator.generate(
          pixKey: '11.222.333/0001-81',
          receiverName: 'Ana',
          receiverCity: 'Recife',
        );
        expect(code, contains('26360014br.gov.bcb.pix011411222333000181'));
        expect(PixBrCodeGenerator.verifyCrc(code), isTrue);
      });

      test('e-mail com espaços remove espaços', () {
        final code = PixBrCodeGenerator.generate(
          pixKey: '  chave @exemplo.com  ',
          receiverName: 'Ana',
          receiverCity: 'Recife',
        );
        expect(code, contains('26390014br.gov.bcb.pix0117chave@exemplo.com'));
        expect(PixBrCodeGenerator.verifyCrc(code), isTrue);
      });

      test('EVP/UUID com espaços remove espaços', () {
        final code = PixBrCodeGenerator.generate(
          pixKey: ' 123e4567-e89b-12d3-a456-426614174000 ',
          receiverName: 'Ana',
          receiverCity: 'Recife',
        );
        expect(
          code,
          contains(
            '26580014br.gov.bcb.pix0136123e4567-e89b-12d3-a456-426614174000',
          ),
        );
        expect(PixBrCodeGenerator.verifyCrc(code), isTrue);

        final codeInternalSpaces = PixBrCodeGenerator.generate(
          pixKey: '123e4567 - e89b - 12d3 - a456 - 426614174000',
          receiverName: 'Ana',
          receiverCity: 'Recife',
        );
        expect(
          codeInternalSpaces,
          contains(
            '26580014br.gov.bcb.pix0136123e4567-e89b-12d3-a456-426614174000',
          ),
        );
        expect(PixBrCodeGenerator.verifyCrc(codeInternalSpaces), isTrue);
      });
    });
  });
}
