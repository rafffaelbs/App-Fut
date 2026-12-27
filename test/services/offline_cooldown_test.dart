import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_do_fut/services/offline_cooldown.dart';

void main() {
  setUp(() {
    OfflineCooldown.reset();
  });

  test('começa online', () {
    expect(OfflineCooldown.isOffline, isFalse);
  });

  test('TimeoutException e erros de socket ativam cooldown', () {
    OfflineCooldown.recordError(TimeoutException('timeout'));
    expect(OfflineCooldown.isOffline, isTrue);

    OfflineCooldown.reset();
    OfflineCooldown.recordError(
      Exception('ClientException with SocketException: Failed host lookup'),
    );
    expect(OfflineCooldown.isOffline, isTrue);
  });

  test('erro de negócio/aplicação não ativa cooldown', () {
    OfflineCooldown.recordError(Exception('sem permissão'));
    expect(OfflineCooldown.isOffline, isFalse);
  });

  test('markOnline limpa o cooldown imediatamente', () {
    OfflineCooldown.markOffline();
    expect(OfflineCooldown.isOffline, isTrue);
    OfflineCooldown.markOnline();
    expect(OfflineCooldown.isOffline, isFalse);
  });

  test('cooldown expira sozinho após a duração configurada', () async {
    OfflineCooldown.markOffline(const Duration(milliseconds: 20));
    expect(OfflineCooldown.isOffline, isTrue);
    await Future.delayed(const Duration(milliseconds: 35));
    expect(OfflineCooldown.isOffline, isFalse);
  });
}
