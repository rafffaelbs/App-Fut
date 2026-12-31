# Status das Ondas — `feat/pacote-final`

Base: `feat/sh1-temas` (`dffb465`, intacta).
Branch de trabalho: `feat/pacote-final`.

## Concluído

### Onda 0 — Preparação
- Branch `feat/pacote-final` criada a partir de `feat/sh1-temas` (`dffb465`).
- Commit `1c475bb`: `docs/ONDAS_SWARM.md`, `docs/nuvem/`, `.agent/skills/impeccable`, `.claude/skills/impeccable`, `.claude/agents/impeccable-*.md` e `.claude/settings.local.json` no `.gitignore`.

### Onda 1 (1A, 1B e 1C) — Funções, fontes, avaliação e cópia do SQL
- **1A (`@partida`, merge `2f2fbb3`):** "Entra:" com coringas, `lib/services/troca_store.dart`, `A → B` em eventos/súmula/histórico, escalação no histórico e regra do cronômetro.
- **1B (`@design`, merge `abc5a5e`):** fontes locais OFL em `assets/fonts/` ligadas em `lib/theme/`, `PRODUCT.md`, `DESIGN.md`, `tool/telas/gerar_telas_test.dart`, relatórios Impeccable em `docs/design/avaliacao/` e `RESUMO.md`.
- **1C (`@design`, merge `abc5a5e`):** `supabase/migrations/002_trocas_coringas_fila.sql` copiado (script já rodado pelo Enzo em produção em 31/12/2026).

### Onda 3 — Ajustes visuais e configurações aprovados (49 códigos)
- **`@base` (`dbc7fd0`), `@w1` (`fe603d2`), `@w2` (`0e5258f`), `@w3` (`14e813b`):** todos os 49 códigos aprovados aplicados, preservando cores com significado e os 4 ajustes do Enzo (`T1-05`, `T1-13`, `COM-05`, `T2-15`).
- **Comparação visual:** 55 imagens em `docs/design/telas/antes/` e `depois/` (não commitadas) e `docs/design/telas/comparar.html`.

### Acréscimo à Onda 3 — Correções da Onda 1 (`@correcao`, `a272c79` / `260f9c5`)
- **R1:** `_applyCoringaEndOfMatch` recalcula sobre `presentPlayers` já atualizado, preservando fila normal e `fila_pulado`.
- **R2:** "Trocar goleiro" (A → B) + "Substituir" (B → C) mantém o jogo de A e exibe `A → B → C`.
- **R3:** retorno de jogador no histórico exibe `A → B → A`.

### Onda 2 — Trocas, coringas e "Fila de agora" na nuvem + Peladex (drift v2)
1. **Partida finalizada (`matches.extras`):**
   - `lib/models/match_extras.dart` (`MatchExtras` e `LiveSessionExtras`) e `MatchModel.extras`.
   - `match_screen.dart` monta `{"v":1,"subs":[...],"coringas":[...]}` (lido antes das regras de fim de partida; sem coringa pendente; omitido se vazio) e envia em `job['match']['extras']`.
   - `SupabaseMatchesRepository.savePendingMatch` trata `PostgrestException` `PGRST204` citando `extras` reenviando sem `extras` (app não trava nem perde partida se a coluna não existir).
   - `HistoryScreen` e `HistoryMatchCard` usam `TrocaStore` local com fallback para `match.extraSubstitutions`, e exibem selo `Coringa` na escalação.
2. **Pelada em andamento (`sessions.live_extras`):**
   - `SessionsRepository.updateLiveExtras` e `getLiveExtras` separados de `updateRuntimeState` / `getRuntimeState`.
   - `_syncToCloud` envia `live_extras` em `try/catch` próprio; `_loadMatchState` (recuperação sem estado local) lê em `try/catch` separado e restaura coringas, descanso, pendentes, goleiros e `CoringaConfigStore`, ignorando IDs fora das chegadas.
3. **"Fila de agora" (somente leitura, app pessoal e site; `null` no Peladex):**
   - Interface opcional `LiveQueueService` em `AppServices.liveQueue`.
   - `SupabaseLiveQueueService` (app pessoal) e `TokenLiveQueueService` (site, chama somente a RPC `get_group_live`).
   - Tela `lib/screens/live_queue_screen.dart` e botão na `SessionsScreen` usando `AppCard`, `AppStateViews`, `RankAvatar` e `context.appTokens` (4 estilos, claro e escuro), com pull-to-refresh e mensagens amigáveis.
4. **Peladex (SQLite/drift v2):**
   - Coluna `extras` (TEXT JSON) em `Matches`, `AppDatabase.schemaVersion = 2` com `onUpgrade` (`from < 2 -> addColumn`), `app_database.g.dart` regenerado, leitura/escrita em `LocalMatchesRepository`.
   - Migração 1 → 2 e importação de backup v1 verificadas por testes.
5. **Validação:**
   - Isolamento do Supabase: limpo (saída vazia).
   - `flutter analyze`: **0 erros** (0 issues nos arquivos novos; 168 infos/warnings pré-existentes no repo).
   - `flutter test`: **773/773 passando** (+14 novos testes da Onda 2).

## O que falta
- **Onda 4 (revisão final):** `security-audit` sobre `git diff main...HEAD` (com atenção à função `get_group_live`), `validar-projeto`, `flutter clean`, `flutter pub get`, APKs `personal` e `public` com `--split-per-abi` (e build web) — agente único, sem swarm.

## Próxima onda
- **Onda 4 (revisão final)** — agente único, sem swarm.
