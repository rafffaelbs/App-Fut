import 'package:app_do_fut/constants/web_site_config.dart';
import 'package:app_do_fut/data/supabase/supabase_share_link_repository.dart';
import 'package:app_do_fut/domain/repositories/share_link_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('web_site_config', () {
    test('buildGroupShareUrl monta o link completo com o token', () {
      expect(kWebSiteBaseUrl, 'https://app-fut-site.pages.dev');
      expect(
        buildGroupShareUrl('abc123token'),
        'https://app-fut-site.pages.dev/#/g/abc123token',
      );
    });
  });

  group('SupabaseShareLinkRepository', () {
    test('getToken chama get_group_share_token com p_group_id e retorna token', () async {
      String? calledFn;
      Map<String, dynamic>? calledParams;

      final repo = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async {
          calledFn = fnName;
          calledParams = params;
          return '  tok-xyz  ';
        },
      );

      final result = await repo.getToken('group-1');
      expect(calledFn, 'get_group_share_token');
      expect(calledParams, {'p_group_id': 'group-1'});
      expect(result, 'tok-xyz');
    });

    test('getToken retorna null quando resposta é null ou vazia', () async {
      final repoNull = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async => null,
      );
      expect(await repoNull.getToken('g1'), isNull);

      final repoEmpty = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async => '   ',
      );
      expect(await repoEmpty.getToken('g1'), isNull);
    });

    test('rotate chama rotate_group_share_token com p_group_id e retorna novo token', () async {
      String? calledFn;
      Map<String, dynamic>? calledParams;

      final repo = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async {
          calledFn = fnName;
          calledParams = params;
          return 'new-tok-999';
        },
      );

      final result = await repo.rotate('group-2');
      expect(calledFn, 'rotate_group_share_token');
      expect(calledParams, {'p_group_id': 'group-2'});
      expect(result, 'new-tok-999');
    });

    test('rotate lança exceção se retorno vier vazio ou null', () async {
      final repo = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async => null,
      );

      expect(() => repo.rotate('group-2'), throwsException);
    });

    test('revoke chama revoke_group_share_token com p_group_id', () async {
      String? calledFn;
      Map<String, dynamic>? calledParams;

      final repo = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async {
          calledFn = fnName;
          calledParams = params;
          return null;
        },
      );

      await repo.revoke('group-3');
      expect(calledFn, 'revoke_group_share_token');
      expect(calledParams, {'p_group_id': 'group-3'});
    });

    test('erro contendo "Acesso negado" vira ShareLinkAccessDenied', () async {
      final repoException = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async {
          throw Exception('Acesso negado: apenas admin');
        },
      );
      expect(
        () => repoException.getToken('g1'),
        throwsA(isA<ShareLinkAccessDenied>()),
      );

      final repoPostgrest = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async {
          throw const PostgrestException(message: 'Acesso negado');
        },
      );
      expect(
        () => repoPostgrest.rotate('g1'),
        throwsA(isA<ShareLinkAccessDenied>()),
      );

      final repoRevoke = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async {
          throw const PostgrestException(message: 'acesso negado pelo servidor');
        },
      );
      expect(
        () => repoRevoke.revoke('g1'),
        throwsA(isA<ShareLinkAccessDenied>()),
      );
    });

    test('erro genérico de rede é propagado sem virar ShareLinkAccessDenied', () async {
      final repo = SupabaseShareLinkRepository(
        rpcCaller: (fnName, {params}) async {
          throw Exception('SocketException: sem internet');
        },
      );

      expect(
        () => repo.getToken('g1'),
        throwsA(
          predicate<Object>(
            (e) => e is! ShareLinkAccessDenied && e.toString().contains('sem internet'),
          ),
        ),
      );
    });
  });
}
