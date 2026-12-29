import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:app_do_fut/data/supabase/combined_outbox.dart';
import 'package:app_do_fut/data/supabase/players_repository.dart';
import 'package:app_do_fut/data/supabase/sessions_repository.dart';
import 'package:app_do_fut/data/supabase/supabase_match_outbox.dart';
import 'package:app_do_fut/data/supabase/supabase_setup_outbox.dart';
import 'package:app_do_fut/domain/repositories/matches_repository.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/services/offline_cooldown.dart';
import 'package:app_do_fut/utils/friendly_error.dart';

/// Só registra a ordem em que as coisas "sobem" (jogadores, peladas, partidas).
class _Log {
  final List<String> calls = [];
}

class _FakeMatches implements MatchesRepository {
  _FakeMatches(this.log);
  final _Log log;
  @override
  Future<void> savePendingMatch({
    required String matchId,
    required Map<String, dynamic> match,
    required List<Map<String, dynamic>> lineups,
    required List<Map<String, dynamic>> events,
    bool isRetry = false,
  }) async {
    log.calls.add('match:$matchId');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Map<String, dynamic> _matchJob(String id) => {
      'match_id': id,
      'match': {'id': id, 'session_id': 's1'},
      'lineups': [],
      'events': [],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Log log;
  late SupabaseSetupOutbox setup;
  Object? Function(Map<String, dynamic> job)? failWith;
  var admin = true;

  SupabaseSetupOutbox build() => SupabaseSetupOutbox(
        isAdminCached: (_) async => admin,
        sender: (job) async {
          final err = failWith?.call(job);
          if (err != null) throw err;
          log.calls.add('${job['kind']}:${job['payload']['id']}');
        },
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    OfflineCooldown.reset();
    log = _Log();
    failWith = null;
    admin = true;
    setup = build();
  });

  tearDown(() => setup.retryTimer?.cancel());

  group('SupabaseSetupOutbox', () {
    test('grava em pending_setup_v1 e NÃO mexe em pending_matches_v1', () async {
      await setup.enqueue(
          kind: setupKindCreatePlayer,
          groupId: 'g1',
          payload: {'id': 'p1', 'name': 'João'});
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('pending_setup_v1'), isNotNull);
      expect(prefs.getString('pending_matches_v1'), isNull);
      expect(setup.pending.value, 1);
    });

    test('envia jogadores antes de peladas, mesmo enfileirados ao contrário',
        () async {
      await setup.enqueue(
          kind: setupKindCreateSession,
          groupId: 'g1',
          payload: {'id': 's1', 'title': 'Terça'});
      await setup.enqueue(
          kind: setupKindCreatePlayer,
          groupId: 'g1',
          payload: {'id': 'p1', 'name': 'João'});
      await setup.enqueue(
          kind: setupKindCreatePlayer,
          groupId: 'g1',
          payload: {'id': 'p2', 'name': 'Zé'});
      await setup.flush();
      expect(log.calls, [
        'create_player:p1',
        'create_player:p2',
        'create_session:s1',
      ]);
      expect(setup.pending.value, 0);
    });

    test('sem internet mantém na fila e tenta de novo depois, sem duplicar',
        () async {
      await setup.enqueue(
          kind: setupKindCreatePlayer,
          groupId: 'g1',
          payload: {'id': 'p1', 'name': 'João'});
      failWith = (_) => const SocketException('sem rede');
      await setup.flush();
      expect(setup.pending.value, 1);
      expect(setup.failed.value, 0);
      expect(log.calls, isEmpty);

      failWith = null; // internet voltou
      await setup.flush();
      await setup.flush(); // segunda chamada não reenvia
      expect(log.calls, ['create_player:p1']);
      expect(setup.pending.value, 0);
    });

    test('mesmo id enfileirado duas vezes vira um item só', () async {
      for (var i = 0; i < 2; i++) {
        await setup.enqueue(
            kind: setupKindCreatePlayer,
            groupId: 'g1',
            payload: {'id': 'p1', 'name': 'João'});
      }
      expect(setup.pending.value, 1);
    });

    test('erro permanente: na 2ª vez vira "failed" e a fila segue', () async {
      await setup.enqueue(
          kind: setupKindCreatePlayer,
          groupId: 'g1',
          payload: {'id': 'p1', 'name': 'Ruim'});
      await setup.enqueue(
          kind: setupKindCreatePlayer,
          groupId: 'g1',
          payload: {'id': 'p2', 'name': 'Bom'});
      failWith = (job) => job['payload']['id'] == 'p1'
          ? const PostgrestException(message: 'rls', code: '42501')
          : null;
      await setup.flush(); // 1ª falha permanente: tenta de novo
      expect(setup.failed.value, 0);
      await setup.flush(); // 2ª: vira failed e segue para p2
      expect(setup.failed.value, 1);
      expect(log.calls, ['create_player:p2']);
      final failed = await setup.failedJobs();
      expect(failed.single['error_code'], '42501');
      expect(
        formatSetupErrorMessage('42501', null, kind: failed.single['kind']),
        contains('permissão de administrador'),
      );

      failWith = null;
      await setup.retryFailed(failed.single['op_id']);
      expect(log.calls, contains('create_player:p1'));
      expect(setup.failed.value, 0);
    });

    test('descartar remove só item com erro', () async {
      await setup.enqueue(
          kind: setupKindCreateSession,
          groupId: 'g1',
          payload: {'id': 's1', 'title': 'X'});
      await setup.discardFailed('create_session:s1'); // não está failed
      expect(setup.pending.value, 1);
    });

    test('offline sem cache de admin: recusa com mensagem clara', () async {
      admin = false;
      expect(
        () => setup.enqueue(
            kind: setupKindCreatePlayer,
            groupId: 'g1',
            payload: {'id': 'p1', 'name': 'João'}),
        throwsA(isA<SetupQueueException>()),
      );
      expect(
          friendlyError(const SetupQueueException('Sem internet. Teste'),
              acao: 'x'),
          'Sem internet. Teste');
    });

    test('envio padrão trata 23505 (já existe) como sucesso', () {
      // 23505 não é erro permanente nem derruba a fila.
      expect(
          isPermanentSetupError(
              const PostgrestException(message: 'dup', code: '23505')),
          isFalse);
      expect(
          isPermanentSetupError(
              const PostgrestException(message: 'rls', code: '42501')),
          isTrue);
      expect(isPermanentSetupError(const SocketException('x')), isFalse);
    });
  });

  group('CombinedOutbox (ordem: jogadores -> peladas -> partidas)', () {
    late CombinedOutbox combined;
    late SupabaseMatchOutbox matches;

    setUp(() {
      matches = SupabaseMatchOutbox(matchesRepository: _FakeMatches(log));
      combined = CombinedOutbox(setup: setup, matches: matches);
    });

    tearDown(() {
      matches.retryTimer?.cancel();
    });

    test('partida só sobe depois de jogador e pelada; selo soma tudo',
        () async {
      await combined.enqueue(_matchJob('m1'));
      await setup.enqueue(
          kind: setupKindCreateSession,
          groupId: 'g1',
          payload: {'id': 's1', 'title': 'Terça'});
      await setup.enqueue(
          kind: setupKindCreatePlayer,
          groupId: 'g1',
          payload: {'id': 'p1', 'name': 'João'});
      expect(combined.pending.value, 3);

      await combined.flush();
      expect(log.calls, ['create_player:p1', 'create_session:s1', 'match:m1']);
      expect(combined.pending.value, 0);
      expect(combined.failed.value, 0);
    });

    test('sem internet segura a partida; ao voltar, sobe tudo uma vez só',
        () async {
      await combined.enqueue(_matchJob('m1'));
      await setup.enqueue(
          kind: setupKindCreatePlayer,
          groupId: 'g1',
          payload: {'id': 'p1', 'name': 'João'});
      failWith = (_) => const SocketException('sem rede');
      await combined.flush();
      expect(log.calls, isEmpty);
      expect(combined.pending.value, 2);

      failWith = null;
      await combined.flush();
      await combined.flush();
      expect(log.calls, ['create_player:p1', 'match:m1']);
      expect(combined.pending.value, 0);
    });

    test('item com erro entra na lista de problemas e pode ser descartado',
        () async {
      await setup.enqueue(
          kind: setupKindCreateSession,
          groupId: 'g1',
          payload: {'id': 's1', 'title': 'Terça'});
      failWith = (_) =>
          const PostgrestException(message: 'rls', code: '42501');
      await combined.flush();
      await combined.flush();
      expect(combined.failed.value, 1);
      final jobs = await combined.failedJobs();
      expect(describeSetupJob(jobs.single), 'Pelada nova: Terça');
      await combined.discardFailed(jobs.single['op_id']);
      expect(combined.failed.value, 0);
    });
  });

  group('Criar offline nos repositórios (sem rede, sem Supabase real)', () {
    late SupabaseClient client;
    setUp(() => client = SupabaseClient('https://exemplo.supabase.co', 'anon'));

    test('jogador avulso: aparece na lista na hora e fica na fila', () async {
      OfflineCooldown.markOffline();
      final repo =
          SupabasePlayersRepository(client: client, setupOutbox: setup);
      final p = await repo.createGhostPlayer(groupId: 'g1', name: ' João ');
      expect(p.name, 'João');
      final list = await repo.getPlayersByGroup('g1');
      expect(list.map((e) => e.id), contains(p.id));
      expect(setup.pending.value, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('cache:players:group:g1'), isNotNull);
    });

    test('jogador offline sem ser admin: erro claro e nada na fila', () async {
      OfflineCooldown.markOffline();
      admin = false;
      final repo =
          SupabasePlayersRepository(client: client, setupOutbox: setup);
      await expectLater(
        repo.createGhostPlayer(groupId: 'g1', name: 'João'),
        throwsA(isA<SetupQueueException>()),
      );
      expect(setup.pending.value, 0);
    });

    test('pelada: aparece na lista, abre pelo id e fica na fila', () async {
      OfflineCooldown.markOffline();
      final repo =
          SupabaseSessionsRepository(client: client, setupOutbox: setup);
      final model = SessionModel(
        id: 'session_terca_ab12',
        groupId: 'g1',
        title: 'Terça',
        sessionDate: DateTime(2026, 12, 29),
        status: SessionModel.statusInProgress,
      );
      final created = await repo.createSession(model);
      expect(created.id, 'session_terca_ab12');

      final list = await repo.getSessionsByGroup('g1');
      expect(list.map((s) => s.id), ['session_terca_ab12']);
      final cached = await repo.getCachedSession('session_terca_ab12');
      expect(cached?.title, 'Terça');
      expect(setup.pending.value, 1);

      final raw = (jsonDecode((await SharedPreferences.getInstance())
              .getString('pending_setup_v1')!) as List)
          .single as Map;
      expect(raw['kind'], 'create_session');
      expect(raw['payload']['group_id'], 'g1');
    });
  });

  test('friendlyError: sem internet e sem permissão', () {
    expect(friendlyError(const SocketException('x'), acao: 'criar a pelada'),
        contains('Sem internet'));
    expect(
        friendlyError(const PostgrestException(message: 'x', code: '42501'),
            acao: 'criar a pelada'),
        contains('Sem permissão'));
    debugPrint('ok');
  });
}
