# Status das Ondas — `feat/pacote-final`

Base: `feat/sh1-temas` (`dffb465`, intacta).
Branch de trabalho: `feat/pacote-final`.

## Concluído

### Onda 0 — Preparação
- Branch `feat/pacote-final` criada a partir de `feat/sh1-temas` (`dffb465`).
- Commit `1c475bb`: `docs/ONDAS_SWARM.md`, `docs/nuvem/`, `.agent/skills/impeccable`, `.claude/skills/impeccable`, `.claude/agents/impeccable-*.md` e `.claude/settings.local.json` no `.gitignore`.

### Onda 1A — Funções da partida (`@partida`, merge `2f2fbb3`)
1. **"Entra:" com coringa:** plano único entre prévia e confirmação (`lib/screens/match/coringa_exit_plan.dart`), cobrindo coringas por time, descanso, coringa pendente, desativar fila, caixa "descansam" e listagem sem time em "misturar"/dividir após empate.
2. **Registro local de trocas:** `lib/services/troca_store.dart` com chaves locais novas (`trocas_current_<sessionId>` e `trocas_match_<matchId>`), gravando "Substituir", "Trocar coringa" e "Trocar goleiro" somente após iniciar o cronômetro; "Desfazer" apaga; sobrevive fechar/abrir o app; fora de `matchEvents` e da fila de envio (`outbox`); preparado para a Onda 2.
3. **Eventos do jogo, súmula e histórico:** exibição somente leitura `A → B` com minuto.
4. **Escalação no histórico:** uma linha `A → B` (e `A → B → C`), incluindo goleiro e mantendo gols/cartões dos dois; partidas antigas inalteradas; pós-edição não junta se alguém saiu ou mudou de time.
5. **Regra do cronômetro:** só ganha o jogo quem estava em campo quando o cronômetro começou ou entrou depois; troca antes de iniciar não conta jogo para quem saiu.
6. **Testes:** 4 arquivos novos de teste cobrindo todos os 5 itens.

### Onda 1B — Fontes e avaliação Impeccable (`@design`, merge `abc5a5e`)
1. **Fontes locais offline em `assets/fonts/`** com licenças OFL, registradas no `pubspec.yaml` (sem novos pacotes) e ligadas em `lib/theme/`: Estádio (`Barlow Condensed`), Suave (`Plus Jakarta Sans`), Várzea (`Archivo Black` + `Space Grotesk`); Súmula inalterado.
2. **`PRODUCT.md`, `DESIGN.md` e `.impeccable/design.json`** criados (Android / Flutter).
3. **`tool/telas/gerar_telas_test.dart`** criado sem alterar `lib/`; 55 imagens geradas em `docs/design/telas/antes/` (não commitadas).
4. **Relatórios de avaliação Impeccable** em `docs/design/avaliacao/`: `lote-1.md`, `lote-2.md`, `lote-3.md`, `lote-4.md`, `estilos.md` (com lista de itens compartilhados `COM-01` a `COM-06`).
5. **`docs/design/avaliacao/RESUMO.md`** em português simples com checkboxes (incluindo `C1` a `C6`) para escolha do Enzo.

### Onda 1C — Script do banco (`@design`, merge `abc5a5e`)
- `docs/nuvem/002_trocas_coringas_fila.sql` copiado para `supabase/migrations/002_trocas_coringas_fila.sql` (nenhum SQL executado no banco).

### Validação da Onda 1 (`@verificador`)
- Isolamento do Supabase: limpo (saída vazia).
- `flutter analyze`: 0 erros (0 issues novos; 10 warnings e 157 infos pré-existentes).
- `flutter test`: **717/717 passando**.

## O que falta
- **Parada do Enzo:** revisar o relatório da Onda 1, marcar os códigos desejados em `docs/design/avaliacao/RESUMO.md` (visual + C1 a C6), revisar `docs/nuvem/RESUMO.md` e rodar `supabase/migrations/002_trocas_coringas_fila.sql` no SQL Editor do Supabase (após backup) antes de instalar a versão nova.
- **Onda 2:** nuvem (trocas, coringas e "Fila de agora"), seguindo `docs/nuvem/PROMPT-2-app.md` (sem swarm).
- **Onda 3:** aplicar somente os códigos aprovados pelo Enzo + gerar `docs/design/telas/depois/` e `comparar.html` (swarm).
- **Onda 4:** `security-audit`, `validar-projeto`, APKs split `personal` e `public` e relatório final (sem swarm).

## Próxima onda
- **Parada para revisão do Enzo** → depois **Onda 2** (nuvem, agente único, sem swarm).
