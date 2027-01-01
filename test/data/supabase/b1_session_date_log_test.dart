import 'package:app_do_fut/data/supabase/supabase_setup_outbox.dart';
import 'package:app_do_fut/domain/repositories/action_logs_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app_services.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('B1: SupabaseSetupOutbox registra session_create lendo session_date', () async {
    final stubLogs = StubActionLogsRepository();
    final outbox = SupabaseSetupOutbox(
      sender: (_) async {},
      isAdminCached: (_) async => true,
      logsRepo: stubLogs,
    );

    await outbox.enqueue(
      kind: setupKindCreateSession,
      groupId: 'g1',
      payload: {
        'id': 's1',
        'title': 'Pelada Sábado',
        'session_date': '2027-01-02T18:00:00.000Z',
      },
    );
    await outbox.flush();

    expect(stubLogs.logged, hasLength(1));
    expect(stubLogs.logged.first['action'], ActionLogsRepository.actionSessionCreate);
    final details = stubLogs.logged.first['details'] as Map<String, dynamic>;
    expect(details['date'], '2027-01-02');
    expect(details['offline'], isTrue);
  });
}
