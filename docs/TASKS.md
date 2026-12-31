# TASKS.md — Índice e fonte única do estado das tarefas (v13, atualizado em 31/12/2026)

> Este arquivo é o **índice** e a **única tabela de estado** de todas as tarefas (para importar no Obsidian). Os prompts, branches e prompts de revisão ficam em um arquivo por fase. O agente (AG ou Claude Code) lê `docs/ARCHITECTURE.md` e **apenas o arquivo da fase atual**.
> **Suíte de testes: 689 passando** (rodada em 31/12/2026 na branch `feat/sh1-temas`, unificando Bloco 1 + Design SH1/SH2, versão `1.2.0+15`; 0 erros no analyze, isolamento do Supabase limpo, APKs split `personal` e `public` gerados). Números antigos (217, 222, 308, 320, 350, 515, 533, 581, 613, 674) nos arquivos de fase são históricos.
> **Alinhado ao Obsidian em 24/12/2026** (nota `Project CleanSheet`): F2-t1, F2-t3, F2-t5, C6 e os testes TST1 (C1, S1b, TL2) constam como feitos lá; F2-t2 foi cancelada. Itens marcados "segundo o Obsidian" não foram conferidos no código. **S1a confirmada no banco em 24/12.**

## Arquivos

| Fase | Arquivo | Situação |
|---|---|---|
| Fase 0 (T0, T0b, T0c, T0d, T0e, T0g) | `docs/F0-TASK.md` | ✅ concluída e integrada na `main` (histórico) |
| Fase 1 (T1, T2, T3a a T3e, T4) e Fase 1b (T-B1 a T-B6c) | `docs/F1-TASK.md` | ✅ concluídas e integradas na `main` (histórico) |
| Fase 2 (site somente leitura, T5 a T7b, E1) | `docs/F2-TASK.md` | ✅ **encerrada**: site no ar em `app-fut-site.pages.dev/fut`, E1 (E1a a E1e), T6c e T7b na `main`. Fica só a decisão de apagar `sync_data` / desligar a Vercel depois dos admins atualizarem |
| **Fase C: correções pós-Fase 2 (C1 a C5)** | `docs/C-TASK.md` | 🔄 **arquivo dos prompts da fase C** (cabeçalho, prompts de C1, C2, C3 e C5; a C4 foi executada, ver `docs/DIAGNOSTICO_AG_2026-11-15.md`) |
| Fase 3 (app público offline — **Peladex**, T8 a T15 + R6 a R11 + Onda 3) | `docs/F3-TASK.md` + `docs/RELATORIO_FASE3.md` | ✅ **mesclada na `main` (merge `3c9abb2`, 26/12/2026)**, depois dos testes do Enzo nos dois apps; `applicationId = io.github.enzzodani.peladex`, keystore definitiva `CN=Peladex` |
| **S1 — Segurança do RLS de `players`** (fora das fases) | `docs/S1-TASK.md` | ✅ S1b na `main` e S1a (v3) aplicada em 14/12/2026. Estranho e visitante não leem jogadores de grupos alheios. Fica a DUVIDAS #28 (edição de colunas da própria linha) |
| **Melhorias de dezembro (D1 a D5)** (fora das fases) | sem arquivo próprio (feitas direto com o Claude Code; detalhe nos commits e em `docs/TESTES_PENDENTES.md`) | ✅ na `main` em 05/12/2026; testes manuais em `docs/TESTES_PENDENTES.md` |
| Diagnóstico do AG de 15/11 | `docs/DIAGNOSTICO_AG_2026-11-15.md` | registro (A1 a A9) |

Ponto de partida oficial: a `main` atual. A tag `pre-refactor` fica só como referência de comparação.

## Tabela única de tarefas

Status: ✅ feito · 🔄 em andamento · ⏳ pendente · ⏸️ adiada · ❌ cancelada. Datas = data do commit ou do merge no `git log` (AAAA-MM-DD); "não consta" quando não deu para determinar. Responsável das T-B: padrão do F1-TASK (revisão Claude, executor AG); T-B1b, T-B6b e T-B6c sem indicação no F1-TASK (a verificar).

| ID | Nome | Fase | Status | Responsável | Dependências | Branch | Conclusão |
|---|---|---|---|---|---|---|---|
| T0 | Testes de caracterização dos cálculos | 0 | ✅ | AG | nenhuma | `test/characterization-calculators` | 2026-10-29 |
| T0b | Mover scripts de migração antigos | 0 | ✅ | AG | nenhuma | `chore/move-legacy-scripts` | 2026-10-29 |
| T0c | Remover código morto do sync | 0 | ✅ | AG | nenhuma | `chore/remove-dead-sync-code` | 2026-10-29 |
| T0d | Inventário de SharedPreferences | 0 | ✅ | AG (revisão Claude) | nenhuma | `docs/inventario-sharedprefs` | 2026-10-29 |
| T0e | Código morto e telas inalcançáveis | 0 | ✅ | AG | nenhuma | `docs/codigo-morto` | 2026-10-29 |
| T0g | Remover telas inalcançáveis | 0 | ✅ | AG | T0e; antes da T3e | `chore/remove-unreachable-screens` | 2026-10-30 |
| T1 | Interfaces de repositório | 1 | ✅ | AG (revisão Claude) | T0e | `refactor/domain-interfaces` | 2026-10-29 |
| T2 | AuthService e PermissionService | 1 | ✅ | AG (revisão Claude) | T1 | `refactor/auth-permission` | 2026-10-29 |
| T3a | Mover e renomear repositórios Supabase | 1 | ✅ | AG | T1, T2 | `refactor/supabase-data-layer` | 2026-10-30 |
| T3b | AppServices no lugar de SupabaseService.instance | 1 | ✅ | AG | T3a | `refactor/app-services` | 2026-10-30 |
| T3c | SiteSyncService e DiagnosticsService | 1 | ✅ | AG | T3b | `refactor/site-sync-diagnostics` | 2026-11-01 |
| T3d | MatchOutbox (fila de envio) | 1 | ✅ | AG (revisão Claude) | T3b | `refactor/match-outbox` | 2026-10-31 |
| T3e | Histórico de partidas e insígnias via interfaces | 1 | ✅ | AG (revisão Claude) | T3b, T0g | `refactor/local-only-data` | 2026-11-01 |
| T4 | AppFeatures e flavor personal | 1 | ✅ | AG | T3c, T3d, T3e | `feat/app-features` | 2026-11-01 |
| T-B1 | Criar grupo sem erro de temporada | 1b | ✅ | AG | não consta | `fix/create-group-season-id` | 2026-11-02 |
| T-B1b | Criar temporada sem erro de id | 1b | ✅ | AG (a verificar) | não consta | `fix/create-season-id` | 2026-11-02 |
| T-B2/B3 | Cache do elenco e nome do jogador | 1b | ✅ | AG | não consta | `fix/players-cache` | 2026-11-02 |
| T-B4 | Estatísticas avançadas com percentuais errados | 1b | ✅ | Enzo | não consta | `feature/player-advanced-stats` | 2026-11-02 |
| T-B5 | Fila de envio: erro permanente | 1b | ✅ | AG | não consta | `fix/outbox-permanent-errors` | 2026-11-02 |
| T-B6 | Abrir o app sem rede | 1b | ✅ | AG | não consta | `fix/offline-startup` | 2026-11-02 |
| T-B6b | Cache da lista de grupos offline | 1b | ✅ | AG (a verificar) | não consta | `fix/groups-offline-cache` | 2026-11-03 |
| T-B6c | Indicador de pendências na HomePage | 1b | ✅ | AG (a verificar) | não consta | `fix/home-pending-indicator` | 2026-11-03 |
| T-B5b | Apagar partida parcial no servidor ao descartar (DUVIDAS #30) | 1b (candidata) | ⏳ candidata, não criada | a definir | T-B5 | não criada | — |
| T5 | Telas seguras para web e modo somente leitura | 2 | ✅ | AG (revisão Claude) | Fases 1 e 1b | `feat/web-readonly-screens` | 2026-11-08 |
| T6 | Tabela de token + funções SQL (`group_share_tokens`) | 2 | ✅ | Claude (SQL) + Enzo | nenhuma | sem branch | 2026-11-04 |
| T6b | Repositórios via token e `bootstrap_web` | 2 | ✅ | AG (revisão Claude) | T5, T6 | `feat/web-token-repos` | 2026-11-14 |
| T7 | Build e deploy no Cloudflare Pages | 2 | ✅ (teste no iPhone F2-t1 feito, segundo o Obsidian) | AG + Enzo | T6b | `feat/web-deploy` | 2026-11-14 |
| T6c | Tela do admin no app: ver, copiar, girar e desativar o link (`ShareLinkRepository`, `SupabaseShareLinkRepository`, `share_link_screen.dart`, `kWebSiteBaseUrl` + 16 testes com fakes; aviso `/fut` ao desativar na `6f6c813`) | 2 | ✅ na `main` (merge `1798c2d`); teste manual no celular pendente | AG (revisão Claude) | F2-t4 (passo 5) | `feat/share-link-admin` | 2026-12-27 |
| E1.0 | Levantamento e ideias do dashboard | 2 | ✅ | Claude Code | nenhuma | sem branch | 2026-11-15 |
| E1a | Aba "Peladas" na carta do jogador | 2 | ✅ | AG | E1.0 | `feat/player-recent-sessions` | 2026-11-15 (commit `b2ea3fa`) |
| E1b | Dashboard "Início" (site e app, DUVIDAS #44) | 2 | ✅ | AG | E1a | `feat/web-dashboard` | 2026-11-15 (commit `b2ea3fa`) |
| E1c | Melhorias no dashboard e estatísticas da temporada | 2 | ✅ | AG | E1b | não consta | 2026-11-15 (commit `9432713`) |
| E1d | Estilos de avatar, "Atualizações" e sino de notificações | 2 | ✅ | AG | E1c | não consta | 2026-11-15 (commit `9432713`) |
| E1e | Cards de resumo no dashboard (partidas, sessões, jogadores, gols) | 2 | ✅ | AG | E1d | `feat/dashboard-overview-cards` | 2026-11-16 |
| F2-t1 | Teste no iPhone: "Adicionar à Tela de Início" abre o site (não "Link inválido") | 2 | ✅ (segundo o Obsidian, 24/12) | Enzo (com um amigo) | T7 | — | — |
| F2-t2 | Teste do erro de conexão no site publicado (bloquear `*supabase.co*` → "Tentar de novo") | 2 | ❌ cancelada (segundo o Obsidian, 24/12) | Enzo | T7 | — | — |
| F2-t3 | Conferir que `_redirects` não expõe o token (`curl .../_redirects`) | 2 | ✅ (segundo o Obsidian, 24/12) | Enzo | T7 | — | — |
| F2-t4 | Passo 5 (testes do admin das funções de token; roteiro removido em 27/12) | 2 | ✅ 26/12 | Enzo | T6 | — | — |
| F2-t5 | Decidir se gira o token antes de divulgar o link (atualizar secret `FUT_TOKEN` e rodar o workflow) | 2 | ✅ (segundo o Obsidian, 24/12) | Enzo | T7 | — | — |
| T7b | Aposentar o site antigo (envio `sync_data`, `my_sync_code`, `SiteSyncService`, `SiteDataGenerator`, `hasSiteSync`; lista em ARCHITECTURE §14) | 2 | ✅ na `main` (merge `5ea6beb`); pendente teste manual (modo avião) e decisão posterior de apagar `sync_data` / desligar Vercel depois dos admins atualizarem | AG + Enzo | E1 e site novo em uso pelos amigos; revisão e teste de modo avião | `chore/remove-old-site` | 2026-12-27 |
| S1b | `createGhostPlayer` sem RETURNING e fim do plano B sem filtro | S1 | ✅ na `main` (commit `85cabd0`); checklist manual 1-4 e 9 feito em 13/12/2026 (grupo novo vazio não testado, DUVIDAS #54) | AG | nenhuma | `fix/ghost-player-insert` (já mesclada; branch removida) | 2026-12-13 |
| S1a | SQL da policy `players_select` (`docs/S1_players_select_rls.sql`) | S1 | ✅ v3 aplicada em produção em 14/12/2026 e testada pelo Enzo no celular (criar/renomear jogador, abrir pelada, ranking, conta nova pedindo entrada e admin aprovando; site ok). A v2 tinha sido desfeita no mesmo dia por erro 42P17 (DUVIDAS #55). Backup em `~/backups-fut/` | Claude (SQL) + Enzo | backup | sem branch | 2026-12-14 |
| C1 | Preview "Entra:" no fim de partida (cálculo em `lib/utils/entering_players_calculator.dart`) | C | ✅ na `main` (commit `c45bbc7`; teste de modo avião feito em 13/12, segundo o Obsidian). Depois a D1 passou a calcular o "Entra:" pela fila equilibrada | Claude Code | nenhuma | `fix/entering-preview` | 2026-12-05 (base de `test/apk-completo`) |
| C6 | Admin sem internet: guardar no aparelho o resultado de "sou admin" (só para as telas; offline não abria as configurações) | C | ✅ na `main` (commits `74b4b81` e merge `d948ebc`, 13/12/2026); **falta o teste no aparelho** (abrir com internet, depois modo avião: configurações carregam; não admin não vê a engrenagem) | Claude Code | nenhuma | `fix/admin-offline` (já mesclada) | 2026-12-13 |
| C2 | Nota do jogador pela história inteira | C | ✅ | Claude Code | nenhuma | `fix/rating-all-history` (já mesclada; branch removida) | 2026-11-15 (merge `027fb03`) |
| C3 | Investigar senha e RLS do histórico (somente leitura) | C | ✅ | Claude Code | C2, C4 | sem branch | 2026-11-16 |
| C3a | Esconder ações de edição de quem não é admin (menu ⋮ do grupo e histórico) | C | ✅ | AG | C3 ✅, C3b ✅ | `fix/admin-only-actions` | 2026-11-16 |
| C3b | Conferir o RLS real de `matches`/`sessions` (`pg_policies`) | C | ✅ RLS correto: as 5 tabelas exigem `is_group_admin` | Enzo (rodou o SQL) | C3 | sem branch | 2026-11-16 |
| C3c | Confirmação do admin (autenticação do aparelho ou senha do app) nas ações destrutivas; remove o `"0101"` | C | ✅ | AG | C3a | `feat/admin-action-gate` | 2026-11-16 |
| C4 | Atualizar os docs (este conjunto de mudanças) | C | ✅ | Claude Code | C2 | `docs/atualizacao-2026-11-15` | 2026-11-15 |
| C5 | Mover `F2_T6_share_link.sql` para `docs/sql/` (sem token) | C | ⏳ | Enzo fornece o arquivo | nenhuma | `docs/share-link-sql` | — |
| TL2 | Limpar warnings do analyze (parcial: 18 → 5) | fora das fases | ✅ parcial na `main` (commit `78a0cb0`). Os 5 restantes ficam de propósito (`match_screen`, `rating_calculator`, `tool/legacy`) | Claude Code | nenhuma | `chore/analyze-warnings` | 2026-12-05 (merge `1efbd95`) |
| S1-gs | Remover `android/app/google-services.json` (sem uso no Gradle nem em `lib/`) | fechamento | ✅ na `main` (merge `6709129`) | AG (swarm) | nenhuma | `chore/remove-google-services` | 2026-12-27 |
| TL1 | Fatiar `match_screen` (4438 → 2496 linhas; F4.1–F4.4) e `player_detail` (4392 → 2326 linhas; F4.5 + 19 testes) + `MatchStateStore` (16 chaves) + `_finishMatch` dividido | fora das fases | ✅ na `main` (merges `620fbe5`, `da5013f`, `daf2df2`, `8c82b50`, `e054a45`); teste manual (modo avião) pendente | AG (swarm) | C1 e S1b ✅ | `refactor/player-detail`, `refactor/match-f41` a `f44` | 2026-12-27 |
| D1 | Fila equilibrada no fim de partida (`QueueBalancer`; misturar times só após empate ou limite de vitórias; opção ligar/desligar em Configurações, chave `queue_balance_enabled`) | dezembro | ✅ na `main` (commits `4da0c54`, `a297ed7`, `3b3948b`); teste manual pendente | Claude Code | C1 | não consta | 2026-12-05 |
| D2 | Novo histórico: tela de leitura, nova tela de edição de partida e assistência abaixo de cada artilheiro | dezembro | ✅ na `main` (commits `213c66e`, `ef8a285`, `a14d150`); teste manual pendente | Claude Code | nenhuma | `feat/history-redesign` | 2026-12-05 |
| D3 | Uniformes: cor e tipo (camisa, colete, sem camisa) de cada lado, em Configurações (chaves `team_style_left` e `team_style_right`) | dezembro | ✅ na `main` (commit `51eaef0`); teste manual pendente | Claude Code | nenhuma | `feat/team-kits` | 2026-12-04 |
| D4 | Estatísticas: jogos de goleiro contados à parte; gols e assistências contam sempre | dezembro | ✅ na `main` (commit `b77a679`); conferir números no app | Claude Code | nenhuma | não consta | 2026-12-04 |
| D5 | App abre mais rápido: consultas em paralelo e histórico baixado uma vez só (memória de 20 s) | dezembro | ✅ na `main` (commit `604d7ee`); teste manual pendente | Claude Code | nenhuma | não consta | 2026-12-05 |
| T8 | Schema drift + migrações (10 tabelas locais) | 3 | ✅ na `main` (merge `3c9abb2`) | AG (swarm) | nenhuma | `feat/fase3-app-publico` | 2026-12-26 |
| T9 | Repositórios locais simples (`Seasons`, `Sessions`, `Players`, `Auth`, `Permission`, `ActionLogs`) | 3 | ✅ na `main` (merge `3c9abb2`) | AG (swarm) | T8 | `feat/fase3-app-publico` | 2026-12-26 |
| T10 | Repositórios locais com transação (`Groups`, `SessionArrivals`, `Matches`) + `LocalMatchOutbox` | 3 | ✅ na `main` (merge `3c9abb2`) | AG (swarm) | T8 | `feat/fase3-app-publico` | 2026-12-26 |
| T11 | Exportar e importar `.db` (`VACUUM INTO`, `integrity_check`, `foreign_key_check`, retenção das 3 cópias pré-importação mais recentes, `BackupScreen`) | 3 | ✅ na `main` (merge `3c9abb2`) | AG (swarm) | T10, T14, T12 | `feat/fase3-app-publico` | 2026-12-26 |
| T12 | `bootstrap_public` e `main_public` (Peladex, onboarding primeiro uso, Troféus locais) | 3 | ✅ na `main` (merge `3c9abb2`) | AG (swarm) | T9, T10, T13, T14 | `feat/fase3-app-publico` | 2026-12-26 |
| T13 | Tema escuro neutro (`NeutralTheme`), `AppFeatures.public()`, rótulos RIT/FIN/FIS, cosméticos desligados | 3 | ✅ na `main` (merge `3c9abb2`) | AG (swarm) | T8 | `feat/fase3-app-publico` | 2026-12-26 |
| T14 | `LocalCustomBadgesRepository`, `LocalMatchHistoryStore` e `clearImportedCaches()` | 3 | ✅ na `main` (merge `3c9abb2`) | AG (swarm) | T8 | `feat/fase3-app-publico` | 2026-12-26 |
| T15 | Build Android do Peladex (flavors `public`/`personal`, assinatura por flavor, `io.github.enzzodani.peladex`, sem Firebase/INTERNET, `key.properties`, `docs/BUILD_PUBLIC_ANDROID.md`) | 3 | ✅ na `main` (merge `3c9abb2`) | AG (swarm) | T8–T14 | `feat/fase3-app-publico` | 2026-12-26 |
| SH-fix | Ajustes pós-CleanSheet (`1.2.0+9` a `1.2.0+14`): fila Próximos, formação padrão, siglas `RIT/FIN/PAS/DRI/DEF/FIS` no pessoal, texto da nota, ranking/estatísticas de goleiros ("Ver todos", destaque de critério, "1 jogo") e aviso `/fut` ao desativar link | pós-fechamento | ✅ na `main` (commits `9238af5`, `ddd35f9`, `f0a238e`, `ca928a5`, `6f6c813`); teste manual pendente | Claude Code + Enzo | CleanSheet | `fix/teste-final-cleansheet`, `feat/adiantar-teste-noite` | 2026-12-29 |
| SH5 | Pelada offline no app pessoal: fila `pending_setup_v1` (`SupabaseSetupOutbox` + `CombinedOutbox`) para jogadores avulsos e peladas criados sem internet, envio na ordem jogadores → peladas → partidas | pós-fechamento | ✅ na `main` (commit `36af0b0`, merge `6d3928c`); teste manual (modo avião) pendente | Claude Code | C6, T-B5 | `feat/offline-session-flow` | 2026-12-29 |
| SH10 | Ranking e histórico com cache primeiro (`getCachedMatchesBySession`, `getCachedPlayersByGroup`, preservação da lista offline + `OfflineCooldown` no histórico `103d4d6` + 7 testes) | pós-fechamento | ✅ na `main` (`522301e`); teste manual (modo avião) pendente | AG + Claude Code | SH5 | `feat/sh10-cache-primeiro` | 2026-12-30 |
| SH9 | Completar time com quem acabou de sair (menos jogos na linha, goleiro descontado em `FinishedMatchInfo`, sorteio estável entre preview e confirmação, "Entra:" sem truncar) | Bloco 1 | ✅ em `feat/bloco-1` (`e5472d4`); teste manual pendente | AG (swarm) | SH10 | `feat/bloco-1` | 2026-12-31 |
| SH11 | Jogador coringa ("café com leite"): fila própria, `CoringaCalculator`, `CoringaConfigStore`, máximo por time ao criar/editar pelada, descanso, liga/desliga, campo 6+ e modo draft desativado na UI | Bloco 1 | ✅ em `feat/bloco-1` (`ed761bd`, `1d58068`, `ac25d9a`); teste manual pendente | AG (swarm) | SH9 | `feat/bloco-1` | 2026-12-31 |
| SH8 | Troca de jogador em um passo (estilo Sofascore): substitui na mesma posição com Desfazer, coringa × normal separados, substituído ganha jogo nas estatísticas (`buildMatchLineupMaps`) e não conta em SH9/banco (`SubstitutionStore`) | Bloco 1 | ✅ em `feat/bloco-1` (`408f5b6`); teste manual pendente | AG (swarm) | SH11 | `feat/bloco-1` | 2026-12-31 |
| SH10 (resto) | Cache primeiro nas telas restantes: Peladas, Jogadores, Estatísticas da temporada, Carta, Comparação e diálogo de adicionar jogadores (`getCachedSessionsByGroup`, `getCachedMatchesByGroup`, `getCachedSeasons`) | Bloco 1 | ✅ em `feat/bloco-1` (`2bc194d`, `a44457e`); teste manual (modo avião) pendente | AG (swarm) | SH10 | `feat/bloco-1` | 2026-12-31 |
| SH1 | Sistema de temas (24 combinações: 4 estilos Súmula/Estádio/Suave/Várzea × 3 cores Azul/Verde/Vermelho × Claro/Escuro), `AppThemeTokens`, `ThemeManager`, seção Aparência em Configurações e migração de todas as telas | Design | ✅ em `feat/sh1-temas` (`39ac708`, `5c0b6be`, `2294bda`, `550631e`); teste manual pendente | AG (swarm) | Bloco 1 | `feat/sh1-temas` | 2026-12-31 |
| SH2 | Padronização visual das telas (componentes compartilhados em `lib/widgets/shared/app_*.dart`, remoção da paleta `_Vs` em `season_stats_screen.dart` e estados unificados carregando/vazio/erro) | Design | ✅ em `feat/sh1-temas` (`363e2f8`, `5c0b6be`, `2294bda`, `550631e`); teste manual pendente | AG (swarm) | SH1 | `feat/sh1-temas` | 2026-12-31 |

**Ordem das frentes:** C2 ✅, C4 ✅, C3 ✅, C3b ✅, C3a ✅, C3c ✅, C1 ✅, C6 ✅, S1 (RLS) ✅, TL2 ✅ (parcial), D1 a D5 ✅, Fase 3 (T8–T15) ✅, CleanSheet (S1-gs, T7b, T6c, TL1 / F4.1–F4.5) ✅ na `main`, onda `1.2.0+9`–`1.2.0+14` (SH-fix + SH5) ✅ na `main`, SH10 (parte 1) ✅ na `main` (`522301e`, versão `1.2.0+15`), **Bloco 1 (SH9, SH11, SH8, SH10 resto) + Design (SH1, SH2) ✅ unificados em `feat/sh1-temas` (689 testes, APKs split gerados)**. **Pendentes:** teste manual no celular com os APKs, merge na `main`, `C5`, `T-B5b`, apagar `sync_data`/desligar Vercel.

## Como usar

- **Prompt para o AG:** abra o arquivo da fase, cole o *Cabeçalho* e depois o prompt da tarefa (a tarefa já tem a branch indicada).
- **Prompt de revisão para o Claude Code:** vem junto da tarefa, sempre somente leitura e com a proibição de `git checkout`, `switch` e `stash`.
- **Mudou um prompt durante o trabalho?** O Claude atualiza o arquivo da fase. O arquivo da fase é a fonte de verdade; não dependa do histórico do chat.
- **Fase concluída:** marcar como ✅ no índice, manter o arquivo como histórico e criar o da próxima fase no mesmo padrão.
- **Quem faz:** AG = Antigravity (executa) · CLAUDE = Claude (desenha ou revisa) · Enzo = testa, executa SQL e faz merge e push.

## Decisões já tomadas (resumo; o detalhe de cada fase está no arquivo dela)

- **Site antigo (React/Vercel):** envio pelo app removido na **T7b** (merge `5ea6beb`, na `main`); a tabela `sync_data` e o projeto no Vercel ficam pendentes de decisão do Enzo depois que os admins atualizarem o app.
- **Web somente leitura:** link secreto sem login (token por grupo + funções `SECURITY DEFINER`). Login pode ser acrescentado depois sem refazer a arquitetura. Hospedagem: Cloudflare Pages com build no GitHub Actions (projeto `app-fut-site`; link curto `/fut` gerado no deploy a partir do secret `FUT_TOKEN`).
- **Web sem `match_screen`.** Partida ao vivo e notificações de eventos ficam exclusivas do app.
- `data_migration_service` e `fix_event_times_service`: movidos para `tool/legacy/` (T0b).
- **App público:** um grupo só por enquanto; migrar para vários depois.
- **Backlog futuro — Peladex (26/12/2026, Enzo):** futuramente migrar cosméticos (`hasCosmetics`) e áudios personalizados (`hasGoalSounds`, revisando/filtrando a lista de áudios para o app público) para o Peladex — quanto mais features compartilhadas entre os dois apps, melhor. Por enquanto `AppFeatures.public()` mantém `hasCosmetics: false` e `hasGoalSounds: false`.
- `sync_service`/`cache_sync_manager` não são a proteção offline; viraram `SiteSyncService` e `DiagnosticsService` (T3c). A proteção offline é a fila, o cache, o estado local da partida e o snapshot do elenco (seção 9 do `ARCHITECTURE.md`).
- **Grupos:** o Enzo apagou do Supabase os grupos de teste e de outras pessoas em 02/11. **Resta o "Fut do INF" (dados reais de produção, 71 jogadores)** — qualquer mudança de banco exige backup antes. A discussão de arquitetura de grupos (quem cria, órfãos) volta depois do app offline.
- **Repositório:** hoje público. O Enzo pretende fechar a parte pessoal (app e site) e deixar aberto o app offline; a forma de separar fica para depois do app offline. A segurança não pode depender do código ser secreto.

- **Fase C (15/11/2026):** C2 nota pela história inteira (feita); C3 só o admin altera o histórico e o menu ⋮ do grupo, mesmo o admin digita senha (atrito, não segurança; a proteção real é o RLS); C1 preview "Entra:"; C5 `F2_T6_share_link.sql` para `docs/sql/` sem token. Detalhe em `ARCHITECTURE.md` §15 e `docs/C-TASK.md`.

## Perguntas em aberto

1. **Insígnias personalizadas** (`custom_badges_*`, só no aparelho): só o Enzo cria ou outros admins também? E o comportamento "apagar do catálogo não remove do jogador" (BACKLOG 2d) é desejado?
2. Perguntas específicas da Fase 2 (token no navegador, domínio, `session_arrivals`): ver `docs/F2-TASK.md`.

~~Resolvidas~~ (histórico): site antigo em React; resultado do inventário (T0d); apagar telas inalcançáveis (T0g); quem renomeia jogador; regra do percentual de "Mais perdeu junto"; grupos de outras pessoas; `match_screen` na web (**não existe na web**).

## Ajustes pendentes nos outros docs (feitos na C4, 15/11/2026)

- [x] `ARCHITECTURE.md` regra 5 com as exceções aditivas (T6 e S1); seção 7 (link `#/g/<token>`, Cloudflare Pages, web sem `match_screen`); B6 e §11 com "exceto o Fut do INF"; status do topo com a contagem real (322, não 217/222/320).
- [x] `DUVIDAS.md` #19 (itens 7, 8 e 18): "`match_screen` não existe na web" marcado como decidido; item 11 corrigido (editar/excluir grupo exige admin).
- [x] Referências a `docs/sql/...` trocadas pelo roteiro de testes (roteiro removido em 27/12) e `docs/S1_players_select_rls.sql`; `F2_T6_share_link.sql` registrado como fora do repositório (C5).
- [ ] Trocar as referências a `docs/TASKS.md` nos documentos de contexto pelos arquivos por fase: os documentos de contexto agora são históricos (aviso no topo) e não foram reescritos.
