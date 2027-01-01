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

## Em andamento
- Onda 2 — SH6: Conflitos entre admins (só pessoal)

## Próximas ondas
- Onda 3 — T-B5b: Apagar partida pela metade ao descartar
- Onda 4 — SH3: Foto própria do jogador (pessoal e Peladex)
- Onda 5 — SH4: Extras, animações, cartão compartilhável, acessibilidade e Novidades
- Onda 6 — Revisão final (`security-audit`), validação completa e APKs split
