import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_do_fut/data/supabase/cached_permission_service.dart';
import 'package:app_do_fut/domain/services/permission_service.dart';
import 'package:app_do_fut/services/offline_cooldown.dart';

class FakeInner implements PermissionService {
  bool online = true;
  bool admin = true;
  int requireCalls = 0;

  @override
  Future<bool> isAdmin(String groupId) async {
    if (!online) throw Exception('sem internet');
    return admin;
  }

  @override
  Future<void> requireAdmin(String groupId, [String? message]) async {
    requireCalls++;
    if (!online) throw Exception('sem internet');
    if (!admin) throw Exception('negado');
  }
}

void main() {
  late FakeInner inner;
  String? userId;
  late CachedPermissionService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    OfflineCooldown.reset();
    inner = FakeInner();
    userId = 'user-1';
    service = CachedPermissionService(inner, currentUserId: () => userId);
  });

  test('online: devolve a resposta do servidor', () async {
    expect(await service.isAdmin('g1'), isTrue);
    inner.admin = false;
    expect(await service.isAdmin('g1'), isFalse);
  });

  test('offline com valor guardado: admin continua admin', () async {
    await service.isAdmin('g1'); // grava true
    inner.online = false;
    expect(await service.isAdmin('g1'), isTrue);
  });

  test('offline sem valor guardado: erro (as telas tratam como não admin)', () async {
    inner.online = false;
    expect(() => service.isAdmin('g1'), throwsException);
  });

  test('deixou de ser admin online: guarda false e offline vira false', () async {
    await service.isAdmin('g1'); // true
    inner.admin = false;
    await service.isAdmin('g1'); // false (servidor mandou)
    inner.online = false;
    expect(await service.isAdmin('g1'), isFalse);
  });

  test('o valor guardado é por grupo', () async {
    await service.isAdmin('g1'); // true
    inner.online = false;
    expect(() => service.isAdmin('g2'), throwsException);
  });

  test('o valor guardado é por usuário (trocar de conta não herda)', () async {
    await service.isAdmin('g1'); // user-1 = true
    userId = 'user-2';
    inner.online = false;
    expect(() => service.isAdmin('g1'), throwsException);
  });

  test('usuário nulo: não usa nem grava cache', () async {
    userId = null;
    inner.online = false;
    expect(() => service.isAdmin('g1'), throwsException);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('requireAdmin continua exigindo o servidor, mesmo com cache', () async {
    await service.isAdmin('g1'); // true guardado
    inner.online = false;
    expect(() => service.requireAdmin('g1'), throwsException);
    expect(inner.requireCalls, 1);
  });

  test('usa só a chave nova admin_cache_v1', () async {
    await service.isAdmin('g1');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'admin_cache_v1:user-1:g1'});
  });

  test('com OfflineCooldown ativo, devolve cache sem chamar o servidor', () async {
    await service.isAdmin('g1'); // grava true
    OfflineCooldown.markOffline();
    inner.online = false;
    inner.admin = false;
    expect(await service.isAdmin('g1'), isTrue);
  });
}
