import 'package:app_do_fut/services/coringa_config_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('retorna desativado com máximo 1 quando não há configuração salva', () async {
    final config = await CoringaConfigStore.load('s1');
    expect(config.enabled, isFalse);
    expect(config.maxPerTeam, 1);
  });

  test('salva e carrega configuração por pelada em chaves isoladas', () async {
    await CoringaConfigStore.save(
      's1',
      const CoringaConfig(enabled: true, maxPerTeam: 2),
    );
    await CoringaConfigStore.save(
      's2',
      const CoringaConfig(enabled: false, maxPerTeam: 3),
    );

    final c1 = await CoringaConfigStore.load('s1');
    final c2 = await CoringaConfigStore.load('s2');

    expect(c1, const CoringaConfig(enabled: true, maxPerTeam: 2));
    expect(c2, const CoringaConfig(enabled: false, maxPerTeam: 3));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('coringa_enabled_s1'), isTrue);
    expect(prefs.getInt('coringa_max_per_team_s1'), 2);
  });

  test('garante mínimo 1 para maxPerTeam mesmo com valor inválido salvo', () async {
    SharedPreferences.setMockInitialValues({
      'coringa_enabled_s1': true,
      'coringa_max_per_team_s1': 0,
    });
    final config = await CoringaConfigStore.load('s1');
    expect(config.enabled, isTrue);
    expect(config.maxPerTeam, 1);
  });

  test('clear remove apenas as chaves da pelada informada', () async {
    await CoringaConfigStore.save(
      's1',
      const CoringaConfig(enabled: true, maxPerTeam: 2),
    );
    await CoringaConfigStore.save(
      's2',
      const CoringaConfig(enabled: true, maxPerTeam: 3),
    );

    await CoringaConfigStore.clear('s1');

    expect(await CoringaConfigStore.load('s1'), CoringaConfig.disabled);
    expect(
      await CoringaConfigStore.load('s2'),
      const CoringaConfig(enabled: true, maxPerTeam: 3),
    );
  });
}
