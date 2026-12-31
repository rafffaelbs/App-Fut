# Status das Ondas — `feat/pacote-final`

Base: `feat/sh1-temas` (`dffb465`, intacta).
Branch de trabalho: `feat/pacote-final`.
Versão: `1.2.0+15` (inalterada).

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

### Onda 2 — Trocas, coringas e "Fila de agora" na nuvem + Peladex (`e919484`)
- `matches.extras` (`MatchExtras`, `MatchModel.extras`, fallback `PGRST204`, histórico com fallback + selo `Coringa`).
- `sessions.live_extras` (`updateLiveExtras` / `getLiveExtras` separados, recuperação em outro celular).
- "Fila de agora" (`LiveQueueService`, `SupabaseLiveQueueService`, `TokenLiveQueueService` via `get_group_live`, `LiveQueueScreen` e botão na `SessionsScreen`).
- Peladex offline: drift `schemaVersion = 2`, coluna `matches.extras`, migração 1 → 2 e importação de backup v1 testadas.

### Onda 4 — Revisão final, segurança e builds
- **`security-audit` (`git diff main...HEAD`):** **0 achados Críticos, Altos ou Médios**. 1 item de conferência baixa (`group_share_tokens` revogação em `get_group_live`), 1 item informativo já conhecido (`session_arrivals` RLS para SH6) e 1 script somente leitura para conferência do `get_group_snapshot` (`docs/nuvem/003_conferir_snapshot_extras.sql`).
- **`validar-projeto` (pós-`flutter clean` + `flutter pub get`):**
  - Isolamento do Supabase: **limpo** (saída vazia).
  - `flutter analyze`: **0 erros** (168 infos/warnings pré-existentes).
  - `flutter test`: **773/773 passando** (0 falhas).
- **Builds de produção gerados:**
  - APKs split `personal` e `public` copiados para `apks/1.2.0+15-e919484/` (fora do git).
  - Build do site gerado em `build/web/` (`lib/main_web.dart`).

## O que falta
- Conferir `docs/nuvem/003_conferir_snapshot_extras.sql` no SQL Editor do Supabase (para confirmar se `get_group_snapshot` já devolve `matches.extras`).
- Revisão do relatório pelo Enzo e teste único nos celulares (instalando por cima, sem desinstalar).
- Após aprovação no celular: merge na `main` e push para o GitHub.

## Próxima onda
- **Teste único no celular pelo Enzo** (todas as 4 ondas concluídas em `feat/pacote-final`).
