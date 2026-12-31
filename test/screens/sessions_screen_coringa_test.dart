import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_do_fut/domain/repositories/sessions_repository.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/screens/sessions_screen.dart';
import 'package:app_do_fut/services/coringa_config_store.dart';
import '../helpers/test_app_services.dart';

class _RecordingSessionsRepository implements SessionsRepository {
  final List<SessionModel> _items;
  final String createdId;

  _RecordingSessionsRepository({
    List<SessionModel> initial = const [],
    this.createdId = 's-created-by-repo',
  }) : _items = List<SessionModel>.from(initial);

  @override
  Future<List<SessionModel>?> getCachedSessionsByGroup(String groupId) async =>
      null;

  @override
  Future<List<SessionModel>> getSessionsByGroup(String groupId) async =>
      List<SessionModel>.from(_items);

  @override
  Future<SessionModel?> getCachedSession(String sessionId) async => null;

  @override
  Future<SessionModel?> getSessionById(String sessionId) async => null;

  @override
  Future<SessionModel> createSession(SessionModel session) async {
    final created = session.copyWith(id: createdId);
    _items.insert(0, created);
    return created;
  }

  @override
  Future<SessionModel> updateSession(SessionModel session) async {
    final idx = _items.indexWhere((s) => s.id == session.id);
    if (idx != -1) _items[idx] = session;
    return session;
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    _items.removeWhere((s) => s.id == sessionId);
  }

  @override
  Future<Map<String, dynamic>?> getRuntimeState(String sessionId) async => null;

  @override
  Future<void> updateLiveExtras(
    String sessionId,
    Map<String, dynamic> liveExtras,
  ) async {}

  @override
  Future<Map<String, dynamic>?> getLiveExtras(String sessionId) async => null;

  @override
  Future<void> updateRuntimeState(
    String sessionId, {
    bool? isRunning,
    int? secondsPlayed,
    int? scoreRed,
    int? scoreWhite,
    int? redStreak,
    int? whiteStreak,
    bool? isOvertime,
    DateTime? startedAt,
    String? status,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const groupId = 'g-coringa-hook';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('criar pelada salva CoringaConfig usando id retornado pelo repo',
      (tester) async {
    final repo = _RecordingSessionsRepository(createdId: 's-novo-123');
    setupTestAppServices(
      sessions: repo,
      permissions: StubPermissionService(adminResult: true),
    );

    await tester.pumpWidget(
      const MaterialApp(home: SessionsScreen(groupId: groupId)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Pelada com Coringa');
    await tester.pumpAndSettle();

    // Ativa o switch de coringa dentro do sheet.
    final coringaSwitch = find.byType(Switch).first;
    await tester.ensureVisible(coringaSwitch);
    await tester.tap(coringaSwitch);
    await tester.pumpAndSettle();

    final saveBtn = find.byType(ElevatedButton).last;
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    final saved = await CoringaConfigStore.load('s-novo-123');
    expect(saved.enabled, isTrue);
    expect(saved.maxPerTeam, 1);
  });

  testWidgets('editar pelada carrega e atualiza CoringaConfig existente',
      (tester) async {
    final existing = SessionModel(
      id: 's-edit-1',
      groupId: groupId,
      title: 'Pelada Existente',
      sessionDate: DateTime(2026, 12, 20),
    );
    await CoringaConfigStore.save(
      existing.id,
      const CoringaConfig(enabled: true, maxPerTeam: 2),
    );

    final repo = _RecordingSessionsRepository(initial: [existing]);
    setupTestAppServices(
      sessions: repo,
      permissions: StubPermissionService(adminResult: true),
    );

    await tester.pumpWidget(
      const MaterialApp(home: SessionsScreen(groupId: groupId)),
    );
    await tester.pumpAndSettle();

    // Abre menu de ações da pelada e toca em editar.
    await tester.tap(find.byIcon(Icons.more_vert).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit).first);
    await tester.pumpAndSettle();

    // O switch de coringa deve vir ligado (valor salvo).
    final switchWidget = tester.widget<Switch>(find.byType(Switch).first);
    expect(switchWidget.value, isTrue);

    // Desliga coringa e salva.
    await tester.ensureVisible(find.byType(Switch).first);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    final saveBtn = find.byType(ElevatedButton).last;
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    final updated = await CoringaConfigStore.load(existing.id);
    expect(updated.enabled, isFalse);
  });
}
