# Status das Ondas — `feat/bloco-4`

Base: `main` (`e9dd4e9`).
Branch de trabalho: `feat/bloco-4`.
Versão: `1.2.0+15` (inalterada).

## Concluído

### Onda 1 — SH7: Registro de ações (só pessoal)
- `ActionLogEntry` (`lib/models/action_log_entry.dart`) e `ActionLogFormatter` (`lib/utils/action_log_formatter.dart`).
- `ActionLogsRepository.getLogs` com paginação (50 em 50) e filtros por admin e tipo; `SupabaseActionLogsRepository` preenche `actor_player_id` com cache em memória.
- Gravação de ações nos repositórios Supabase (`matches`, `sessions`, `seasons`, `players`, `group_members`, `share_link`, `groups`, `setup_outbox` com `offline: true`); `deleteGroup` não grava; `share_link` nunca grava o token.
- Tela `ActionLogsScreen` (`lib/screens/action_logs_screen.dart`) ligada em `SettingsScreen` > Grupo (somente admin e `hasAuditLog`).
- Testes adicionados em `test/utils/action_log_formatter_test.dart` e `test/screens/action_logs_screen_test.dart`.

### Onda 2 — SH6: Conflitos entre admins (só pessoal)
- `DeviceIdStore` (`device_id_v1`), `MatchConflictDetector` (anotador ativo < 3h, cruzamento > 60s e >= 70% jogadores) e `DuplicateDetector` (nomes normalizados e peladas na mesma data).
- `GroupConflictModel`, `ConflictsRepository` e `SupabaseConflictsRepository` (com fallback seguro quando a tabela `group_conflicts` ainda não foi criada).
- `SupabaseMatchOutbox`: checa partidas repetidas antes de enviar; grava em `group_conflicts` e tira da fila local sem perder partida em caso de erro de rede.
- `MatchScreen` + `MatchStateStore.clearSession`: controle de anotador único em `sessions.live_extras['editor']` (sem e-mail/userId).
- `ConflictsScreen` (`lib/screens/conflicts_screen.dart`) ligada em `SettingsScreen` > Grupo > "Revisar conflitos" (pendentes, resolvidos e possíveis repetidos), com `AdminActionGate` e `claimDecision`/`revertToPending`.
- `concurrent_edit_guard.dart` para alertas de edição simultânea.
- Testes em `test/utils/match_conflict_detector_test.dart` e `test/data/supabase/supabase_match_outbox_conflict_test.dart`.

### Onda 3 — T-B5b: Apagar partida pela metade ao descartar (só pessoal)
- `PartialMatchDiscardHelper` (`lib/services/partial_match_discard_helper.dart`): inspeciona a partida no servidor antes de descartar (incompleta → `deleteMatch` + remove da fila; completa/inexistente → só remove da fila; falha de rede/erro ao apagar → não remove calado).
- Integrado em `lib/screens/match/match_summary_and_exit_dialogs.dart` com texto explicando o que vai acontecer e fallback `"Descartar só deste celular (pode sobrar um pedaço no servidor)"`.
- 5 testes em `test/services/partial_match_discard_helper_test.dart`.

### Onda 4 — SH3: Foto própria do jogador (os dois apps)
- `PlayerPhotosRepository` (`lib/domain/repositories/player_photos_repository.dart`), `SupabasePlayerPhotosRepository` (bucket `player-photos`, limite 50 por grupo, fallback seguro se o bucket não existir) e `LocalPlayerPhotosRepository` (drift `schemaVersion = 3`, tabela `player_photos`, migração 2 → 3, entra no backup `.db`).
- `PlayerImage` (`lib/widgets/shared/player_image.dart`) unificando assets, fotos locais (`foto:<id>`) e URLs da nuvem, com fallback seguro; integrado em `ranking_player_bits.dart` e `player_card.dart`.
- `PhotoCropDialog` (`lib/widgets/shared/photo_crop_dialog.dart`): recorte quadrado via `InteractiveViewer` + `dart:ui` (saída PNG 512x512 até 512 KB, mantendo transparência e exibindo aviso de PNG transparente).
- Testes em `test/data/local/local_player_photos_test.dart`.

### Onda 5 — SH4: Extras, acessibilidade e Novidades (os dois apps)
- `WelcomeStore` (`welcome_seen_v1`) e `WelcomeThemeScreen` (`lib/screens/welcome_theme_screen.dart`) reaproveitando `AppAppearanceSection`.
- `SubtleEntrance` (`lib/widgets/shared/subtle_entrance.dart`) respeitando `MediaQuery.disableAnimations`.
- Novidades (`lib/constants/news_data.dart`) e `CHANGELOG.md` atualizados sem alterar a versão (`1.2.0+15`).
- 5 testes de boas-vindas, animações e acessibilidade (`meetsGuideline`) em `test/accessibility/bloco4_a11y_test.dart`.

### Onda 6 — Revisão final, segurança, validação e APKs
- **Revisão de segurança (`git diff main...HEAD`):**
  - 0 tokens gravados em `group_action_logs` (`share_link_rotate` / `share_link_revoke`).
  - 0 e-mails ou `user_id` gravados em `sessions.live_extras.editor` (apenas `device_id`, `name` e `at`).
  - 0 permissões novas no Android, 0 pacotes novos no `pubspec.yaml`, 0 chaves antigas de `SharedPreferences` alteradas, 0 SQL executado.
- **Isolamento do Supabase:** limpo (saída vazia).
- **`flutter analyze`:** 0 erros.
- **`flutter test`:** 811/811 passando (0 falhas).
- **APKs split (`--split-per-abi`):** gerados para `personal` e `public` em `build/app/outputs/flutter-apk/` e copiados para `apks/bloco-4/`.

## Próximo passo
- Revisão do código pelo Enzo, execução dos scripts SQL (`004_conflitos.sql`, `005_opcional_brechas.sql`, `006_fotos.sql`) no Supabase e teste único nos celulares.

## Próximas ondas
- Onda 3 — T-B5b: Apagar partida pela metade ao descartar
- Onda 4 — SH3: Foto própria do jogador (pessoal e Peladex)
- Onda 5 — SH4: Extras, animações, cartão compartilhável, acessibilidade e Novidades
- Onda 6 — Revisão final (`security-audit`), validação completa e APKs split
