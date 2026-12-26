# TESTES_PENDENTES.md — o que foi feito em 03/12/2026 e o que falta testar

> Sessão do Claude Code: tarefas adiantadas sem teste no aparelho. Nada foi mesclado na `main`.
> Cada tarefa está numa branch própria, criada a partir da `main` (`350a8e6`). `flutter analyze`: 0 erros. `flutter test`: tudo passando em cada branch.

## 1. C1 — preview "Entra:" · branch `fix/entering-preview` (commit `c45bbc7`)
- **O que mudou:** o cálculo de quem entra foi para `lib/utils/entering_players_calculator.dart` (função pura) e o `match_screen.dart` só chama essa função. `_processMatchExit`, `_splitWinner`, fila offline e estado da partida **não foram alterados**. Também corrigido o "Dividir o time vencedor" (fila primeiro, depois perdedores).
- **Testes automáticos:** 6 novos (`test/utils/entering_players_calculator_test.dart`). Total: 360 passando.
- **Teste manual (modo avião, obrigatório antes do merge):**
  1. Ative o modo avião e abra uma pelada com 8 jogadores presentes (4 em cada time).
  2. Finalize a partida. Com "Tirar o Time Branco", **Entra:** deve dizer "Nenhum jogador na fila".
  3. Repita com 2 jogadores extras na fila: **Entra:** deve mostrar esses 2, nunca alguém do time que sai.
  4. Teste também "Sair os 2 times" e "Dividir o time vencedor" e confira que o preview bate com quem realmente entra depois de confirmar.
  5. Marque um jogador da fila como "desistiu": ele não pode aparecer em "Entra:".

## 2. S1b — `createGhostPlayer` sem RETURNING · branch `fix/ghost-player-insert` (commit `85cabd0`)
- **O que mudou (só `players_repository.dart`):** o jogador fantasma é inserido sem pedir a linha de volta; depois vincula ao grupo; só então lê por id. Quando o grupo não tem elenco, devolve lista vazia (não busca mais `players` sem filtro). O ramo de erro/rede/cache offline ficou igual.
- **Testes automáticos:** 3 novos (`test/data/players_repository_ghost_player_test.dart`) cobrem a ordem das operações. O ramo "elenco vazio" não tem teste automático (o cliente Supabase não é simulável hoje) — conferir à mão.
- **Teste manual (checklist 1 a 4 e 9 do ARCHITECTURE):** criar jogador novo num grupo e vê-lo no elenco; adicioná-lo a uma pelada; abrir o grupo em modo avião e ver o elenco do cache; abrir um grupo recém-criado sem jogadores (deve mostrar vazio, sem jogadores de outros grupos).
- **Depois disso a S1a continua sua:** instalar o app novo nos admins → backup → rodar `docs/S1_players_select_rls.sql`. Veja `docs/DUVIDAS.md` #54 (jogador órfão e outros `insert().select()`).

## 3. TL2 — warnings do analyze · branch `chore/analyze-warnings` (parcial)
- **Feito:** 18 → 5 avisos `warning`, só código morto (imports/campos/métodos sem uso) em `main_personal`, `draft_screen`, `manage_badges_screen`, `player_detail`, `ranking_screen`, `team_stats_calculator` e um `!` desnecessário em `players_repository`. Comportamento igual.
- **Deixado de propósito (5 restantes):** `match_screen.dart` (import e `_waitingSince`; mexer exige teste de modo avião), `rating_calculator.dart` (`beforeRed`/`beforeWhite`; regra de não mexer nos calculators) e `tool/legacy/fix_event_times_service.dart`.
- **Teste manual leve:** abrir Ranking, Carta do jogador (player_detail), Draft e Gerenciar emblemas e ver que abrem sem erro.
- Observação: esta branch e a `fix/ghost-player-insert` mexem em linhas diferentes de `players_repository.dart`; se o Git reclamar de conflito, é só aceitar os dois lados.

## 4. Tarefas que NÃO dá para adiantar (e por quê)
| Tarefa | Motivo |
|---|---|
| C5 | O arquivo `F2_T6_share_link.sql` só existe na sua máquina (não achei em disco). Precisa de você fornecer; tem que estar sem token. |
| F2-t1, t2, t3, t4, t5 | Testes no iPhone/site publicado/SQL admin e decisão sobre o token: só você. |
| T6c | Depende do F2-t4. |
| S1a | SQL a ser rodado por você, depois da S1b instalada nos admins e do backup. |
| T-B5b | Candidata, não criada; mexe na fila offline/partida parcial no servidor (exige decisão e modo avião). |
| TL1 | Fatiar `match_screen`/`player_detail` (4.300 linhas cada): refactor grande, melhor depois de C1 e S1b mescladas e testadas. |
| T8 a T15 (Fase 3) | Banco local (drift) não está no `pubspec.yaml`; não adiciono pacote sem estar na tarefa, e é um bloco grande que merece prompt/revisão próprios. |
| T7b | Por último, só com o site novo em uso e teste de modo avião. |
| Tarefas soltas do Obsidian (Sanitizar credenciais, testes reais, publicar na Play Store) | Dependem de você (credenciais/chaves, uso real, conta da loja). |

## 5. Ordem sugerida para mesclar
1. Teste de modo avião → merge de `fix/entering-preview` (C1).
2. Checklist da S1b → merge de `fix/ghost-player-insert`.
3. Teste leve → merge de `chore/analyze-warnings`.
4. Depois: C5, F2-t*, S1a.

## 6. R3 / R4 — padrões desligados e ajuda nas Configurações · branch `fix/defaults-and-config-help`
- **O que mudou:** `kDefaultRequireGk = false` e `kDefaultQueueBalanceEnabled = false` em `lib/utils/constants.dart`; `SettingsScreen` usa essas constantes como padrão (sem mudar chaves do `SharedPreferences`), exibe subtítulos claros em português para cada opção e adiciona um ícone de ajuda (`?`) no topo que abre um painel com o resumo das opções principais (e backup quando `hasDbExportImport` está ligado).
- **Testes manuais pendentes:**
  1. Abrir Configurações em uma instalação nova (sem preferências salvas) e confirmar que **Obrigatoriedade de Goleiro** e **Fila Equilibrada** aparecem desligadas.
  2. No aparelho do Enzo (com preferências já salvas), atualizar o app, abrir Configurações e confirmar que os valores já escolhidos para **Obrigatoriedade de Goleiro** e **Fila Equilibrada** continuam iguais.
  3. Tocar no ícone de ajuda (`?`) no topo das Configurações e conferir o painel de resumo.

## 7. Onda 2 — Partida (R1, R2, R3 e R5) · branch `fix/goalkeeper-lineup`
- **O que mudou:**
  - **R1:** `_finishMatch` agora usa `buildMatchLineupMaps` (`lib/utils/match_lineup_builder.dart`), garantindo uma linha com `is_goalkeeper: true` para `gkRedSnap` (`'red'`) e `gkWhiteSnap` (`'white'`), sem duplicar se o jogador já estiver na linha.
  - **R2:** goleiro ativo (`activeGkRed`/`activeGkWhite`) não pode mais ser escalado na linha (`_addToTeam`, `_planEntering`, `_splitWinner`, `_buildNextTeamsTab` e `_showGoalkeeperSelectionDialog`).
  - **R3:** `match_screen.dart` usa `kDefaultRequireGk` e `kDefaultQueueBalanceEnabled` (padrão `false`, sem renomear chaves).
  - **R5:** corrigida a duplicação do último evento em `MatchEventsPanel` (`lib/widgets/match/match_events_panel.dart`): o cabeçalho exibia `events.last` e a lista abaixo repetia todos os `events.reversed`. Agora a lista abaixo renderiza `events.reversed.skip(1)`.
- **Teste manual obrigatório (modo avião — ARCHITECTURE §8, item 9):**
  1. Ative o modo avião e abra uma pelada com jogadores suficientes para 2 times + 2 goleiros fora da linha.
  2. Escale um goleiro em cada lado e confirme que nenhum goleiro ativo aparece na fila nem pode ser adicionado à linha.
  3. Registre 1 gol e abra/arraste o painel de eventos da partida em andamento: o gol deve aparecer **uma única vez**.
  4. Finalize a partida (ainda em modo avião) e confira o selo de pendentes na AppBar.
  5. Desligue o modo avião, aguarde o envio (ou toque em "Tentar agora") e confira que a partida subiu uma só vez.
  6. Abra a aba **Goleiros** do Ranking: os 2 goleiros devem aparecer com `gk_games = 1` (sem mínimo de jogos).

## 8. Correções finais · branch `fix/final-polish`
Vale para os dois apps.
- **Goleiro na fila:** em modo avião, com um goleiro em cada lado, abra a aba **Próximos**: os dois aparecem esmaecidos com "Jogando de goleiro no time X", na posição deles. Arraste um deles. Encerre a partida e confira se o "Entra:" respeita a ordem da fila, saindo 1 time e saindo os 2.
- **Prêmio repetido:** entregue um prêmio a um jogador e abra "Entregar Prêmio" de novo: o prêmio aparece cinza, com "Este jogador já tem este prêmio". Se um jogador já ficou com o prêmio duplicado, retire uma vez (apaga as duas cópias) e entregue de novo.
- **Maior goleada:** no Início, o card "Última pelada" mostra o vencedor primeiro (ex.: "Branco 3 x 0").
