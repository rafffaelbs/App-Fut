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
- **`@base` (merge `dbc7fd0`):** `COM-01`, `COM-03`, `COM-04`, `COM-05` (só cantos no Várzea), `COM-06`, `ES-01`, `ES-03`, `ES-04`.
- **`@w1`:** `COM-02` (aba Chegada), `COM-06`, `T1-12`, `T1-13` (`shortLabel`), `T1-14`, `T1-16`, `T1-17`, `T1-18`, `T3-07`, `T3-10`, `T3-11`, `T3-13`, `ES-03`.
- **`@w2`:** `T2-01`, `T2-04`, `COM-03`, `COM-04`, `COM-05` (só cantos no Várzea, sem mudar cor de nota), `T2-07`, `T2-10`, `T2-12`, `T2-14`, `T2-15` (só fazer o nome caber), `T3-01`, `T3-02`, `T3-03`, `T3-06`, `ES-03`.
- **`@w3`:** `COM-01`, `COM-02`, `COM-03`, `T1-02`, `T1-05` (só o rótulo `+ Nova pelada`), `T1-08`, `T1-09`, `T1-11`, `C1`, `C2`, `T4-02`, `C5`, `C3`, `C4`, `C6`, `T4-04`, `T4-05`, `T4-06`, `T4-08`, `T4-09`, `T4-10`, `T4-11`, `ES-03`.
- **Comparação visual:** 55 imagens geradas em `docs/design/telas/depois/` (não commitadas) e comparador antes/depois em `docs/design/telas/comparar.html`.

### Acréscimo à Onda 3 — Correções da Onda 1 (`@correcao`, commit separado `a272c79`)
- **R1 (GRAVE — fila com coringa ligado):** `_applyCoringaEndOfMatch` em `match_screen.dart` agora sempre recalcula `planCoringaEndOfMatch` sobre o `presentPlayers` já atualizado, preservando a ordem da fila normal e `fila_pulado` em "sai um time", "saem os dois" e "dividir" (com prévia "Entra:" coerente).
- **R2 (cronômetro e goleiro):** `_performOneStepSubstitution` preserva o goleiro titular original (`prevFirstGk*`) em `_currentSubbedOut` após "Trocar goleiro" (A → B) + "Substituir" (B → C), mantendo o jogo de A na escalação gravada e exibindo `A → B → C` no histórico.
- **R3 (histórico de quem volta):** `buildHistoryLineupRows` em `troca_store.dart` permite reinserir jogador da própria cadeia, exibindo `A → B → A` quando A sai para B e volta no lugar de B.
- Todos os 3 itens validados com TDD (testes falhando antes da correção e passando depois).

### Validação final (Onda 3 + Correções R1–R3)
- Isolamento do Supabase: limpo (saída vazia).
- `flutter analyze`: **0 erros** (apenas 167 infos/warnings pré-existentes no projeto).
- `flutter test`: **759/759 passando**.

## O que falta
- **Onda 2 (nuvem): AINDA NÃO FOI FEITA.** Implementar trocas, coringas e "Fila de agora" seguindo `docs/nuvem/PROMPT-2-app.md` (agente único, sem swarm; o script SQL 002 já foi rodado pelo Enzo em produção).
- **Onda 4 (revisão final):** `security-audit` sobre `git diff main...HEAD`, `validar-projeto`, `flutter clean`, `flutter pub get` e APKs `personal` e `public` com `--split-per-abi` (agente único, sem swarm).

## Próxima onda
- **Onda 2 (nuvem)** — agente único, sem swarm (a Onda 2 ainda não foi executada).
