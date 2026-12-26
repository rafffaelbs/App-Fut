import 'package:app_do_fut/utils/badge_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final badges = [
    {'id': 'craque', 'icon': 'a.png', 'title': 'Craque'},
  ];

  test('prêmio que o jogador já tem é reconhecido', () {
    expect(hasManualBadge(badges, 'craque'), isTrue);
  });

  test('outro prêmio, lista vazia e id nulo não contam como repetidos', () {
    expect(hasManualBadge(badges, 'muralha'), isFalse);
    expect(hasManualBadge([], 'craque'), isFalse);
    expect(hasManualBadge(badges, null), isFalse);
  });
}
