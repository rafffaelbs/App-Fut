# TESTES_PENDENTES.md — o que já está na main e ainda falta testar no aparelho

> Atualizado em 31/12/2026 (`feat/sh1-temas`, unificando Bloco 1 + Design SH1/SH2, base `main` `522301e`, versão `1.2.0+15`). **Suíte de testes: 689/689 passando**, 0 erros no `flutter analyze`, isolamento do Supabase limpo, APKs split (`personal` e `public`) gerados. Nenhum teste manual abaixo é marcado como feito sem confirmação do Enzo.

## 1. C1 — preview "Entra:" · na main (commit `c45bbc7`)
- **O que mudou:** cálculo de quem entra em `lib/utils/entering_players_calculator.dart` (função pura). `_processMatchExit`, fila offline e estado da partida não foram alterados. Corrigido também o "Dividir o time vencedor".
- **Atenção:** o fim de partida mudou de novo na D1 (fila equilibrada, seção 4); teste os dois juntos.
- **Teste manual (modo avião; feito em 13/12 segundo o Obsidian, TST1):**
  1. Modo avião, pelada com 8 jogadores (4 em cada time). Finalize a partida: **Entra:** deve dizer "Nenhum jogador na fila".
  2. Repita com 2 extras na fila: **Entra:** mostra esses 2, nunca alguém do time que sai.
  3. Teste "Sair os 2 times" e "Dividir o time vencedor" e confira que o preview bate com quem entra depois de confirmar.
  4. Jogador da fila marcado como "desistiu" não pode aparecer em "Entra:".

## 2. S1b — `createGhostPlayer` sem RETURNING · na main (commit `85cabd0`)
- **O que mudou (só `players_repository.dart`):** jogador fantasma inserido sem pedir a linha de volta; vincula ao grupo; só então lê por id. Grupo sem elenco devolve lista vazia (não busca `players` sem filtro).
- **Teste manual (checklist 1 a 4 e 9 do ARCHITECTURE; feito segundo o Obsidian, TST1):** criar jogador novo e vê-lo no elenco; adicioná-lo a uma pelada; abrir o grupo em modo avião e ver o elenco do cache; abrir grupo recém-criado sem jogadores (deve ficar vazio).
- **Depois a S1a é sua:** instalar o app novo nos admins → backup → rodar `docs/S1_players_select_rls.sql`. Ver `docs/DUVIDAS.md` #54.

## 3. TL2 — warnings do analyze · na main (commit `78a0cb0`, parcial)
- Feito: 18 → 5 avisos, só código morto. Restam de propósito: `match_screen.dart`, `rating_calculator.dart` e `tool/legacy/fix_event_times_service.dart`.
- **Teste manual leve:** abrir Ranking, Carta do jogador, Draft e Gerenciar emblemas sem erro.

## 4. D1 — fila equilibrada · na main (commits `4da0c54`, `a297ed7`, `3b3948b`)
- **O que mudou:** `QueueBalancer` (`lib/utils/queue_balancer.dart`): quem sai volta alternando forte/fraco; até 2 vagas podem ir para alguém logo atrás se isso equilibrar (quem foi pulado entra garantido no jogo seguinte). Após uma vitória só, ninguém é misturado; mistura só após empate ou limite de vitórias. Opção "Fila Equilibrada" em Configurações (chave `queue_balance_enabled`, padrão ligada). `tool/simulate_queue.dart` simula uma noite.
- **Teste manual:** (a) com a opção ligada, finalizar partidas com fila grande e ver "Equilíbrio" e "Fila" no diálogo; o "Entra:" bate com quem entra. (b) Desligar a opção: fila na ordem pura. (c) Vitória simples: sem aviso de "Times Desbalanceados". (d) Empate e limite de vitórias: opção de misturar aparece. (e) Repetir em modo avião.

## 5. D2 — novo histórico · na main (commits `213c66e`, `ef8a285`, `a14d150`)
- **O que mudou:** tela de leitura (resumo da pelada, cartão por jogo com escalações e linha do tempo, ordenação, puxar para atualizar); tela de edição com 3 partes (placar, escalações, lances) e aviso ao sair sem salvar; assistência abaixo de cada artilheiro. `updatePartialMatch` agora grava a escalação nova antes de apagar a antiga.
- **Teste manual (partida real, com cuidado: use um grupo de teste, a edição grava no Supabase):** abrir o histórico e ver os dados corretos; editar um gol, trocar um jogador passando os lances, mudar de time, adicionar/remover; salvar e reabrir; sair sem salvar (deve avisar). Confirmar que o time dos eventos antigos (gravados todos como `red`) aparece certo pela escalação. Conferir também como admin e como não admin (ações de edição escondidas).

## 6. D3 — uniformes · na main (commit `51eaef0`)
- **O que mudou:** em Configurações, cor e tipo (camisa, colete, sem camisa) de cada lado; aparece no placar, campo tático, eventos, histórico e no dashboard. Chaves de SharedPreferences novas: `team_style_left` e `team_style_right`.
- **Teste manual:** trocar cor e tipo, abrir uma partida e conferir placar, campo e eventos; reabrir o app e ver se manteve; ver o histórico e o dashboard.

## 7. D4 e D5 — estatísticas e abertura mais rápida · na main (commits `b77a679`, `604d7ee`)
- **D4:** "Jogos" conta só jogos de linha; jogos de goleiro ficam à parte (`gk_*`); gols e assistências contam em qualquer posição. Conferir os números de um goleiro na carta do jogador, no ranking e nas conquistas.
- **D5:** consultas de grupos e admin em paralelo; histórico de partidas baixado uma vez e guardado 20 s em memória (limpo a cada escrita de partida). Conferir: abrir o app com rede e sem rede (modo avião), e que uma partida recém-salva aparece logo no histórico.

## 8. Pendências reais em aberto (fora os testes manuais abaixo)
| Item | Motivo / condição |
|---|---|
| `C5` | Mover `F2_T6_share_link.sql` para `docs/sql/` sem token (o arquivo só existe na máquina do Enzo). |
| `T-B5b` | Candidata, não criada: apagar partida parcial no servidor ao descartar na outbox (`DUVIDAS.md` #30). |
| Apagar `sync_data` e desligar a Vercel | Decisão do Enzo depois que os admins atualizarem o app (T7b já removeu o envio do código). |
| Testes reais nas peladas até 31/01 (e checklist final da `1.2.0+15` no celular) | Validação em uso real pelo Enzo nos celulares (`personal` e `Peladex`), incluindo modo avião. |

## 9. R3 / R4 — padrões desligados e ajuda nas Configurações · branch `fix/defaults-and-config-help`
- **O que mudou:** `kDefaultRequireGk = false` e `kDefaultQueueBalanceEnabled = false` em `lib/utils/constants.dart`; `SettingsScreen` usa essas constantes como padrão (sem mudar chaves do `SharedPreferences`), exibe subtítulos claros em português para cada opção e adiciona um ícone de ajuda (`?`) no topo que abre um painel com o resumo das opções principais (e backup quando `hasDbExportImport` está ligado).
- **Testes manuais pendentes:**
  1. Abrir Configurações em uma instalação nova (sem preferências salvas) e confirmar que **Obrigatoriedade de Goleiro** e **Fila Equilibrada** aparecem desligadas.
  2. No aparelho do Enzo (com preferências já salvas), atualizar o app, abrir Configurações e confirmar que os valores já escolhidos para **Obrigatoriedade de Goleiro** e **Fila Equilibrada** continuam iguais.
  3. Tocar no ícone de ajuda (`?`) no topo das Configurações e conferir o painel de resumo.

## 10. Onda 2 — Partida (R1, R2, R3 e R5) · branch `fix/goalkeeper-lineup`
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

## 11. Correções finais · branch `fix/final-polish`
Vale para os dois apps.
- **Goleiro na fila:** em modo avião, com um goleiro em cada lado, abra a aba **Próximos**: os dois aparecem esmaecidos com "Jogando de goleiro no time X", na posição deles. Arraste um deles. Encerre a partida e confira se o "Entra:" respeita a ordem da fila, saindo 1 time e saindo os 2.
- **Prêmio repetido:** entregue um prêmio a um jogador e abra "Entregar Prêmio" de novo: o prêmio aparece cinza, com "Este jogador já tem este prêmio". Se um jogador já ficou com o prêmio duplicado, retire uma vez (apaga as duas cópias) e entregue de novo.
- **Maior goleada:** no Início, o card "Última pelada" mostra o vencedor primeiro (ex.: "Branco 3 x 0").

## 12. Ordem sugerida
1. Testes manuais de C1 + D1 (modo avião), depois S1b e D2/D3/D4/D5.
2. Se tudo estiver bem, rodar `flutter test` e `flutter analyze` e registrar os números em `docs/TASKS.md`.
3. Depois: C5, F2-t*, S1a.

## FP5 — Abertura mais rápida do app pessoal (`fix/startup-speed`, versão `1.2.0+7`)

- [ ] Abrir o app pessoal **com internet**: conferir grupos, painel inicial, ranking e uma partida; confirmar abertura mais rápida (~4,4 s medido no `DashboardStore`, ante 21,7 s).
- [ ] Fechar por completo, ligar **modo avião** e abrir de novo: conferir que grupos, painel e peladas abrem rápido pelo cache (sem esperar ~7 s em cada etapa).
- [ ] Finalizar uma partida em modo avião, conferir selo de pendentes, religar a rede e confirmar envio **uma só vez** (sem duplicar).

## 13. Fechamento CleanSheet — Onda 1 + Onda 2 (na `main`, a partir da `1.2.0+8`)

> Tudo abaixo já foi mesclado na `main` e **ainda não foi confirmado pelo Enzo no celular** (testar junto com a `1.2.0+15`). Não marcar nenhum item como feito sem confirmação do Enzo.

### S1-gs — Remoção de `android/app/google-services.json` (`chore/remove-google-services`, merge `6709129`)
- [ ] Instalar os APKs `personal` e `public` `1.2.0+8` por cima da versão anterior e confirmar que ambos abrem normalmente sem erro de configuração Android.

### T7b — Remoção do envio ao site antigo (`chore/remove-old-site`, merge `5ea6beb`)
- [ ] Abrir **Painel de Debug do Admin** (`admin_debug_screen`): confirmar que o Sync Code antigo não aparece mais e que o **teste de conexão com o Supabase** funciona (agora consulta `groups.select('id').limit(1)`).
- [ ] Jogar e finalizar uma partida (com internet e em **modo avião**): confirmar que não há erro ao sair da tela de partida nem referência a sincronização antiga.
- [ ] *(Decisão posterior, depois que os admins atualizarem)* Decidir se apaga a tabela `sync_data` no Supabase e desliga o site antigo no Vercel.

### T6c — Tela "Link do site" do admin (`feat/share-link-admin`, merge `1798c2d`)
- [ ] Com usuário **admin** (online): abrir Configurações → confirmar que o item **"Link do site"** aparece; abrir a tela, ver/copiar o link, testar **girar** o token e **desativar**/gerar novamente (com cuidado se o link já estiver divulgado).
- [ ] Com usuário **não admin**: confirmar que o item **"Link do site"** **não** aparece nas Configurações.
- [ ] No app **public (Peladex)**: confirmar que o item **"Link do site"** **não** aparece nas Configurações.

### TL1 (F4.5) — Divisão de `player_detail.dart` (`refactor/player-detail`, merge `620fbe5`)
- [ ] Abrir a carta de um jogador e testar: gráfico de evolução, gráfico radar, seção de overall, insígnias (adicionar/remover), diálogo de renomear, comparar jogador, escolher áudio de gol (no `personal`) e avaliação da comunidade.

### TL1 (F4.1–F4.4) — Divisão de `match_screen.dart` (`refactor/match-f41` a `f44`, merges `da5013f`, `daf2df2`, `8c82b50`, `e054a45`)
- [ ] Abrir uma pelada e conferir as 3 abas: **Ordem de Chegada**, **Partida** e **Próximos** (visual, arrastar jogadores, seleção de goleiro, diálogo de opções de sorteio, folha de opções em jogo, resumo e diálogos de saída).
- [ ] **Modo avião obrigatório (ARCHITECTURE §8, item 9):**
  1. Em modo avião, montar times, adicionar/remover jogador, marcar gols/assistências, pausar/retomar cronômetro, fechar o app por completo e reabrir: confirmar que todo o estado (`MatchStateStore`, 16 chaves) volta intacto.
  2. Finalizar a partida (em modo avião) e conferir o selo de pendentes e o diálogo de pendências.
  3. Desligar o modo avião, aguardar o envio (ou tocar em "Tentar agora") e conferir que a partida aparece no Supabase **uma só vez** (sem duplicar) e com o `match_record` completo no histórico.
- [ ] Repetir fluxo básico de partida no app **public (Peladex)** (offline/SQLite).

## 14. Onda `1.2.0+9` a `1.2.0+14` (na `main`, `6d3928c`) + SH10 (`integracao/final`, versão `1.2.0+15`)

> Checklist detalhado da `1.2.0+14` em `docs/TESTE_1.2.0+14.md`. Abaixo está o resumo do que validar na `1.2.0+15` nos celulares e nas peladas reais até **31/01**. Nenhum item é marcado sem confirmação do Enzo.

### Ajustes `1.2.0+9` a `1.2.0+14` (goleiros, fila Próximos, formação, siglas e aviso `/fut`)
- [ ] Ranking da Pelada > Goleiros: número grande acompanha "Ordenar por" (Nota, Jogos, Clean Sheets, Gols Sofridos, Gols, Assistências), "1 jogo" no singular, "Ver todos" com colunas de gols e assistências e destaque no critério selecionado.
- [ ] Estatísticas > Goleiros: exibe "sem sofrer" e "sofridos" nos dois apps.
- [ ] Fila **Próximos** e formação padrão: arrastar para cima/baixo para onde soltou; aba Partida respeita a formação das Configurações.
- [ ] Carta do jogador: siglas `RIT/FIN/PAS/DRI/DEF/FIS` também no app pessoal e explicação da nota dizendo "em todo o histórico de partidas".
- [ ] Link do site: ao desativar, mostra o aviso do `/fut`.

### SH5 — Pelada offline no app pessoal (`36af0b0`, fila `pending_setup_v1`)
- [ ] Com admin e grupo já aberto antes com internet, ativar **modo avião**: criar pelada + 2 jogadores avulsos + sortear, jogar e finalizar partida; conferir selo com 4 itens na tela inicial; fechar e reabrir o app sem internet (tudo continua lá).
- [ ] Religar a internet (ou "Tentar agora"): tudo sobe na ordem **jogadores → peladas → partidas**, uma só vez, sem erro nem duplicação, e o selo zera.
- [ ] Conferir erro claro ao tentar criar offline como não admin ou em grupo nunca aberto online.

### SH10 — Ranking e histórico com cache primeiro (`integracao/final`, merge `36e28cd`, versão `1.2.0+15`)
- [ ] Abrir uma pelada já vista antes com internet; ativar **modo avião** (inclusive na primeira abertura logo após perder o sinal): **Ranking** e **Histórico** abrem imediatamente com os dados do cache, sem espera longa e sem apagar a lista quando a atualização em segundo plano falha.
- [ ] Religar a internet e atualizar: ranking e histórico sincronizam normalmente com o servidor.
- [ ] **Testes reais nas peladas até 31/01:** validar o fluxo completo (pessoal + Peladex) em uso real de pelada.

## 15. Bloco 1 (`feat/bloco-1`, base `522301e`) — SH9, SH11, SH8 e resto da SH10

> Todos os itens abaixo valem para os dois apps (**pessoal** e **Peladex**). Não marcar sem confirmação do Enzo no celular.

### SH9 — Completar time com quem acabou de sair
- [ ] Com 12 presentes (times de 5) e 2 na fila: encerrar partida saindo 1 time → entram os 2 da fila e voltam os 3 com menos jogos na linha (quem foi ao gol não é punido).
- [ ] Em caso de empate em jogos: conferir que o preview **"Entra:"** mostra todos os nomes (sem cortar em 4), que trocar de opção e voltar mantém o mesmo sorteio, e que quem volta **não** aparece em **"Sai:"** nem vai para o fim da fila.
- [ ] Testar com 10 presentes (fila vazia), 14 presentes (saem os 2 times) e **Dividir o vencedor** com fila curta.
- [ ] Fechar e abrir o app no meio da pelada (inclusive em modo avião): a contagem de jogos na linha continua correta.

### SH11 — Jogador coringa ("café com leite") e desativação do Draft
- [ ] Criar e editar pelada: conferir que a opção de **Draft** não aparece mais e que o toggle de **Coringa** + **Máximo por time** salva e recarrega corretamente. Abrir uma pelada antiga marcada como draft: funciona como pelada normal (com regra da SH9).
- [ ] Marcar 1 coringa (máximo 1): time com coringa fica com 6 (campo desenhado mostra os 6) e o único coringa vai para o time mais fraco. Com 2+ coringas: distribui por igual, mais forte no time mais fraco.
- [ ] Fim da partida: coringas saem sempre (mesmo vencendo) para o fim da fila de coringas; testar checkbox **"Coringas descansam na próxima"** e desativar coringa no fim da partida.
- [ ] Durante a partida: tentar desativar coringa em campo (bloqueado); ativar coringa em quem está em campo (só vale após a partida); tirar coringa sem substituto, trocar pelo próximo coringa e colocar coringa até o máximo (normal não entra na vaga).
- [ ] Desativar e reativar a fila de coringa nas configurações da partida; fechar e reabrir o app mantém coringas e máximo.

### SH8 — Troca de jogador em um passo (estilo Sofascore)
- [ ] Com a partida rolando e parada (na linha e no gol): tocar no jogador > **Substituir** → abre a fila sem desistentes (normal só com normal, coringa só com coringa).
- [ ] Tocar em um nome: troca de uma vez ocupando a mesma posição no campo, quem saiu vai para o fim da fila, e aparece o aviso vermelho/verde com **Desfazer** (testar desfazer).
- [ ] Conferir que ainda existe **"Apenas tirar de campo"** e que gols/assistências de quem saiu permanecem.
- [ ] Encerrar a partida: quem foi substituído ganha o jogo nas estatísticas/histórico (sem duplicar se voltou a campo), mas **não** conta para SH9 nem tempo de banco; editar essa partida no histórico funciona normalmente.
- [ ] Repetir em **modo avião** (ARCHITECTURE §8, item 9): fechar e reabrir o app mantém a troca; ao reconectar, envia uma única vez.

### SH10 (resto) — Cache primeiro nas telas restantes
- [ ] Abrir Peladas, Jogadores, Estatísticas da temporada, Carta do jogador, Comparação e a janela de **Adicionar jogadores** à pelada com internet (para aquecer o cache).
- [ ] Ativar **modo avião** e abrir cada uma dessas 6 telas/janelas: todas devem abrir imediatamente com os dados salvos, sem apagar a lista quando a atualização em segundo plano falha.
- [ ] Religar a internet: todas atualizam normalmente em segundo plano.

## 16. Design — SH1 (Temas) e SH2 (Padronização) (`feat/sh1-temas`)

> Testar nos dois APKs (`personal` e `public` / Peladex). Não marcar sem confirmação do Enzo no celular.

### SH1 — 24 combinações de tema (Estilo × Cor × Modo)
- [ ] **Padrões iniciais:** abrir o app **pessoal** (deve abrir em **Súmula · Azul · Escuro**) e o **Peladex** (deve abrir em **Súmula · Verde · Escuro**, sem nenhum azul vazando em botões, bordas ou abas).
- [ ] **Configurações > Aparência:** trocar **Estilo** (**Súmula**, **Estádio**, **Suave**, **Várzea**), **Cor** (**Azul**, **Verde**, **Vermelho**) e **Modo** (**Claro**, **Escuro**). Confirmar que aplica na hora e que **fechar e reabrir o app mantém a escolha**.
- [ ] **Modo Claro (legibilidade):** percorrer Início, Peladas, Partida (3 abas + diálogos de sorteio, substituição e fim de partida), Ranking, Estatísticas (Individual + Times & Parcerias), Histórico, Jogadores, Carta, Comparação e Configurações — confirmar que nenhum texto fica branco em fundo branco ou ilegível.
- [ ] **Cores com significado fixas:** confirmar que pílulas de nota, cartas FIFA, cartões amarelo/vermelho, gramado do campo, gráficos, verde de sucesso e vermelho de erro continuam iguais em todos os temas; no modo claro, conferir que o uniforme **Branco** tem contorno legível e que o **tema Vermelho** não se confunde com o vermelho de erro/cartão.

### SH2 — Padronização das telas
- [ ] **Estatísticas × Ranking × Carta:** conferir que cabeçalhos, cartões, seletores de aba, filtros de período, caixas "Ordenar por", pódio e linhas de jogador seguem o mesmo padrão visual em cada estilo (e que a antiga borda azul da tela de Estatísticas sumiu).
- [ ] **Estados de tela:** conferir que carregando, lista vazia e erro com "Tentar de novo" têm o mesmo visual em todas as telas.
- [ ] **Regressão funcional:** confirmar que nenhum texto, cálculo ou ordem das informações mudou.
