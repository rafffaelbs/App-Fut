# DUVIDAS.md — Registro de Dúvidas e Achados

Este documento registra comportamentos inesperados, inconsistências nas fórmulas ou funções não testáveis em testes unitários puros encontradas durante o desenvolvimento e criação dos testes de caracterização. Nenhuma decisão ou alteração de fórmula foi tomada por conta própria, seguindo as regras do projeto.

---

### 1. `lib/utils/rating_calculator.dart` (linhas 385–395)
- **O que viu:** Na função `findSpecialGoals`, a condição para detectar o gol da virada (`comebackIndex`) é:
  ```dart
  if (redScored && beforeRed < beforeWhite && scoreRed > scoreWhite && !redEverLed) {
    comebackIndex = i;
  }
  ```
  (e idêntica para o time Branco).
- **Impacto:** Como cada evento de gol adiciona exatamente 1 ponto ao placar (`scoreRed = beforeRed + 1`), se o time estava perdendo antes do gol (`beforeRed < beforeWhite`), o valor máximo possível após o gol é o empate (`scoreRed == beforeWhite`). É matematicamente impossível que um gol unitário faça `scoreRed > beforeWhite`. Consequentemente, `comebackIndex` nunca é atribuído e sempre retorna `-1`.
- **Ação no teste:** O teste de caracterização preservou e congelou o valor atual (`-1`).

---

### 2. `lib/utils/rating_calculator.dart` (linha 177)
- **O que viu:**
  ```dart
  final double teamGoalBonus = teamGoals > 0 ? kBonusTeamGoal : 0.0; // desativado (0.0)
  ```
  O comentário indica `// desativado (0.0)`, porém na linha 52 a constante está definida como `const double kBonusTeamGoal = 0.1;` (com o comentário: `Ativado para ajudar aqueles que ajudaram mas nao puderam nem fazer gol ou assist`).
- **Impacto:** O código está ativo e somando `0.1` ponderado pelo multiplicador de pressão a cada partida com `teamGoals > 0`.
- **Ação no teste:** O teste de caracterização registrou a soma de `0.1` ativa.

---

### 3. `lib/utils/stats_calculator.dart` (linhas 13–93)
- **O que viu:** A função pública `getAllGroupMatches(String groupId)` instancia diretamente repositórios Supabase (`MatchesRepository()` e `PlayersRepository()`) e usa `SharedPreferences.getInstance()` como fallback em caso de exceção.
- **Impacto:** Não é testável em teste de unidade puro sem Flutter binding e sem mock/serviço Supabase.
- **Ação no teste:** Registrada aqui conforme regra: *"Se alguma função não for testável sem Flutter binding ou Supabase, anote no DUVIDAS.md"*.

---

### 4. `lib/utils/stats_calculator.dart` (linhas 306–310 e 321–322)
- **O que viu:** Em `calculateGlobalStats`, o processamento de goleiros (`gk_red` e `gk_white`) chama a closure interna `processPlayer`:
  ```dart
  if (match['players']['gk_red'] != null) processPlayer(match['players']['gk_red'], redStatus, scoreRed, scoreWhite, redAvg, whiteAvg);
  if (match['players']['gk_white'] != null) processPlayer(match['players']['gk_white'], whiteStatus, scoreWhite, scoreRed, whiteAvg, redAvg);
  ```
  E dentro de `processPlayer` (linha 306), o rating da partida é calculado chamando `calculateMatchRating(...)` em vez de `calculateGkMatchRating(...)`.
- **Impacto:** A fórmula específica de goleiro (`calculateGkMatchRating`, que ignora resultado da partida e dá peso menor a gols sofridos) não é utilizada no cálculo das notas globais em `calculateGlobalStats`.
- **Ação no teste:** O teste de caracterização congelou o comportamento atual.

---

### 5. `lib/utils/stats_calculator.dart` (linha 309)
- **O que viu:** Em `calculateGlobalStats`, a chamada para `calculateMatchRating` passa `teamWinStreak: 0` fixo:
  ```dart
  teamWinStreak: 0, teamAvgRating: teamAvg, opponentAvgRating: oppAvg
  ```
- **Impacto:** O bônus de sequência de vitórias (2 vitórias ou 3+ vitórias) nunca é aplicado no cômputo global das notas ao longo das partidas.
- **Ação no teste:** Congelado no teste de caracterização.

---

### 6. `lib/utils/stats_calculator.dart` (linhas 293–311)
- **O que viu:** Em `calculateGlobalStats`, quando `match['isExactCurrentSeason'] == false`, os contadores de jogos, vitórias, derrotas, gols e assistências não são incrementados (linhas 293–304). Porém, a linha 311 adiciona a nota da partida a `playerStats['ratings']` incondicionalmente:
  ```dart
  final double matchRating = calculateMatchRating(...);
  (playerStats['ratings'] as List<double>).add(matchRating);
  ```
- **Impacto:** Partidas que não pertencem à temporada exata atual não contam como jogos jogados (`games == 0`), mas impactam a `nota` final do jogador.
- **Ação no teste:** Congelado no teste de caracterização.

---

### 7. `lib/main.dart` (linhas 191–260 e 497–502) — Tarefa T0b
- **O que viu:** O drawer do `main.dart` continha o botão "Corrigir Tempos", que executava `FixEventTimesService().run(...)` com um caminho absoluto local hardcoded (`/home/marinho/Documents/github/App-Fut/pelada_backup_1789226662128.json`).
- **Impacto:** Era o único ponto do app em `lib/` com dependência direta de `FixEventTimesService`.
- **Ação:** Com a confirmação de que os scripts de migração/correção não são mais usados, o método e o item do drawer foram removidos de `lib/main.dart`, e os arquivos foram movidos para `tool/legacy/`. Caso essa rotina ainda seja necessária como script manual, ela deve ser executada a partir de `tool/legacy/fix_event_times_service.dart`.

---

### 8. `lib/screens/group_ranking_screen.dart` (linhas 106–128 e 173–176) — Tarefa T0d
- **O que viu:** A tela `GroupRankingScreen` é alimentada exclusivamente por `SharedPreferences` (`players_$groupId`, `seasons_$groupId`, `sessions_$groupId` e `match_history_$tournamentId`) e não consulta nenhum repositório (`SessionsRepository`, `SeasonsRepository`, `MatchesRepository` ou `PlayersRepository`). Além disso, as chaves `seasons_$groupId` e `sessions_$groupId` não são mais gravadas em nenhuma tela ou repositório ativo (sessões e temporadas são salvas direto no Supabase).
- **Impacto:** Temporadas e peladas recém-criadas ou editadas no app não aparecem no `GroupRankingScreen`.
- **Ação:** Registrado no inventário `docs/INVENTARIO_SHAREDPREFS.md` e aguardando migração nas tarefas de repositórios/telas.

---

### 9. `lib/repositories/ratings_repository.dart` (linha 65) e `lib/repositories/matches_repository.dart` (linhas 193, 271) — Tarefa T0d
- **O que viu:** A tabela `rating_history` não é gravada no fluxo de encerramento de partidas (`_finishMatch` chama `PendingMatchQueue.enqueue`, que executa `savePendingMatch`, o qual grava apenas em `matches`, `match_lineups` e `match_events`). Os únicos métodos que gravam em `rating_history` no app (`recordRatingsBatch`, `saveFullMatch`, `updateFullMatch`) não são chamados em nenhum ponto do código (0 chamadores / código morto).
- **Impacto:** `rating_history` só continha dados da migração inicial legada (`tool/legacy/data_migration_service.dart:540`). Em tempo de execução real, as notas exibidas nas telas são calculadas puramente em memória pelos calculators a partir do histórico de partidas.
- **Ação:** Registrado no inventário `docs/INVENTARIO_SHAREDPREFS.md`.

---

### 10. `lib/screens/tournament_screen.dart` (linhas 1–134) e `lib/screens/blank_screen.dart` (linha 5) — Tarefa T0e
- **O que viu:** O arquivo `lib/screens/tournament_screen.dart` não possui nenhum chamador no aplicativo (0 chamadores, não é importado em nenhum outro arquivo). A tela `BlankScreen` (`lib/screens/blank_screen.dart`) só é aberta dentro de `tournament_screen.dart:122` via `MaterialPageRoute(builder: (c) => const BlankScreen())`. Além disso, em `lib/main.dart:5` existe um `import 'package:app_do_fut/screens/blank_screen.dart';` não utilizado.
- **Impacto:** Tanto `TournamentScreen` quanto `BlankScreen` são telas inalcançáveis no aplicativo.
- **Ação:** Registrado em `docs/CODIGO_MORTO.md`.

---

### 11. `lib/repositories/ratings_repository.dart` (linhas 11–72) — Tarefa T0e
- **O que viu:** Todos os 4 métodos públicos de `RatingsRepository` (`getPlayerHistoryBySeason`, `getFullPlayerHistory`, `getLatestRatingsBySeason`, `recordRatingsBatch`) possuem 0 chamadores externos à própria classe no aplicativo. A propriedade `SupabaseService.instance.ratings` nunca é consumida.
- **Impacto:** Toda a classe `RatingsRepository` não possui chamadores ativos na aplicação atual.
- **Ação:** Registrado em `docs/CODIGO_MORTO.md`.

---

### 12. `lib/domain/services/permission_service.dart` e mensagens de erro de `requireAdmin` — Tarefa T2
- **O que viu:** O `ARCHITECTURE.md` (linha 99) e o enunciado da tarefa T2 afirmam que `requireAdmin` deve lançar "a MESMA exceção e mensagem que os repositórios lançam hoje". No entanto, inspecionando os repositórios (`groups`, `seasons`, `players`, `group_members`), verificou-se que cada método lança uma mensagem de erro distinta e específica (ex.: `'Access denied: Only administrators can create seasons.'`, `'Access denied: Only administrators can edit the group.'`, `'Acesso negado: somente administradores podem definir áudios de gol.'`, etc.).
- **Impacto:** Uma assinatura rígida `requireAdmin(String groupId)` sem mensagem forçaria a unificação sob uma mensagem genérica arbitrária, violando a Regra de Ouro nº 8 ("Exceções e mensagens de erro existentes devem ser preservadas com o mesmo texto").
- **Ação:** A interface `PermissionService` foi ajustada para aceitar um parâmetro opcional `Future<void> requireAdmin(String groupId, [String? message])`. Quando chamada sem mensagem, utiliza o padrão `'Access denied: Only administrators can perform this action.'`. Nos repositórios, cada método repassa o seu texto original de erro, preservando 100% da compatibilidade e das mensagens existentes.

---

### 13. Remoção de telas inalcançáveis e artefatos órfãos — Tarefa T0g
- **O que viu:**
  1. As 4 telas inalcançáveis mapeadas no `docs/CODIGO_MORTO.md` (`lib/screens/expanded_ranking_screen.dart`, `lib/screens/group_ranking_screen.dart`, `lib/screens/tournament_screen.dart`, `lib/screens/blank_screen.dart`) foram verificadas via grep em `lib/` e `test/` e confirmou-se que não possuíam chamadores externos. Foram removidas com sucesso.
  2. O `import 'package:app_do_fut/screens/blank_screen.dart';` em `lib/main.dart:5` já havia sido removido em commit prévio; todos os imports atuais de `lib/main.dart` estão em uso.
  3. O widget `PlayerCard` em `lib/widgets/player/player_card.dart` não possui nenhum importador ou chamador no projeto (apenas `FifaCard` e `WaitingPlayerCard` são utilizados). Conforme a regra de ouro do projeto, não foi apagado e fica registrado aqui.
  4. A tela `BlankScreen` referenciava dois assets inexistentes no disco (`assets/images/imagem_teste.jpeg` e `assets/audio/whatsapp.mp3`). Não há referências a eles no restante do código.
- **Impacto:** Nenhum impacto no comportamento visível do app. Redução de 34 avisos/lints legados no `flutter analyze`.
- **Ação:** Arquivos de tela removidos e apontamentos registrados aqui.

---

### 14. Pontos de enfileiramento e reenvio de partidas / `_onAppResumed` — Tarefa T3d
- **O que viu:**
  1. O documento `docs/INVENTARIO_OFFLINE.md` (linha 235) afirma: *"Ao Voltar do Background: O método _onAppResumed() em match_screen.dart aciona o reenvio quando o app volta a ter foco no sistema operacional."* Contudo, na inspeção minuciosa do código de `match_screen.dart` e de todo o `lib/`, verificou-se que não existe nenhum método `_onAppResumed()`, nem implementação de `WidgetsBindingObserver` ou escuta de ciclo de vida (`AppLifecycleState`) no `match_screen.dart`.
  2. Foi realizado um levantamento completo de todos os pontos que enfileiram ou disparam reenvio de partidas no aplicativo:
     - **Enfileiramento (`enqueue`)**: chamado exclusivamente em `lib/screens/match_screen.dart:3434` (`_finishMatch`), ao encerrar uma partida.
     - **Reenvio / Flush (`flush`)**:
       - `lib/screens/match_screen.dart:129` no `initState()` ao abrir a tela da partida;
       - `lib/screens/match_screen.dart:602` em `_startMatch()` quando a partida é iniciada;
       - `lib/screens/match_screen.dart:3706` no botão "Tentar agora" do diálogo `_showPendingSyncDialog`;
       - `lib/main_personal.dart` na inicialização após login reconhecido (`_ProfileCheckState.initState`, via `triggerOutboxFlush()`, em segundo plano se logado e `pending > 0`);
       - `lib/main_personal.dart` ao voltar do segundo plano (`_AuthGateState.didChangeAppLifecycleState` com `AppLifecycleState.resumed`, via `triggerOutboxFlush()`, se logado e `pending > 0`);
       - Timer interno em `SupabaseMatchOutbox.enqueue` (disparo automático 2 segundos após enfileirar);
       - Timer interno de backoff em `SupabaseMatchOutbox._scheduleRetry` (5s, 10s, 20s, 40s, 60s) em caso de erro.
     - **Mesclagem em memória sem rede (`readAll`)**: chamado em `lib/data/supabase/matches_repository.dart:27` em `_pendingMatches()` para exibir partidas ainda não sincronizadas no Histórico, Ranking e Estatísticas.
- **Impacto:** Conforme planejado no BACKLOG item 2b, foram adicionados os gatilhos ao inicializar o app (com login reconhecido) e ao voltar do segundo plano (`WidgetsBindingObserver`), chamando `refreshCounts()` e `flush()` sem bloquear a UI e sem duplicar envios. Todos os demais gatilhos originais foram estritamente preservados.
- **Ação:** Registrado aqui conforme instrução 5 da tarefa T3d e atualizado na tarefa de resolução do BACKLOG 2b/2c.

---

### 15. Referência a "TESTAR CONEXÃO AGORA" em `admin_debug_screen.dart` — Tarefa T3c
- **O que viu:** O documento `docs/INVENTARIO_OFFLINE.md` (linhas 101 e 317) e o enunciado da tarefa T3c citam: *"abrir o painel de debug do admin e tocar 'TESTAR CONEXÃO AGORA'"*. Contudo, na inspeção minuciosa de `lib/screens/admin_debug_screen.dart` e em todo o histórico do git (`git log -S "TESTAR CONEXÃO"`), verificou-se que nunca existiu um botão físico com o texto "TESTAR CONEXÃO AGORA". O teste de latência e conectividade com o Supabase (`testSupabaseConnection()`) é disparado automaticamente durante o carregamento inicial da tela e pelo botão de recarregar da AppBar (`IconButton` com `Icons.refresh` e tooltip "Atualizar Status"), bem como pelo gesto de pull-to-refresh (`RefreshIndicator`), ambos chamando `_loadData()` que executa `getStatus()`.
- **Impacto:** Nenhum impacto no comportamento visível do app. Conforme a regra de ouro de não alterar o comportamento visível da UI, a interface existente com `RefreshIndicator` e botão de refresh na AppBar foi preservada, agora consumindo `AppServices.instance.diagnostics` e `AppServices.instance.siteSync`.
- **Ação:** Registrado aqui conforme a regra geral do projeto.

---

### 16. `lib/utils/stats_calculator.dart` (`getAllGroupMatches`, linhas 13–130) — Tarefa T3e (Etapa 1)
- **O que viu:** A função `getAllGroupMatches(String groupId)` busca inicialmente todas as partidas e o elenco do grupo via repositórios (`MatchesRepository.getMatchesByGroup` e `PlayersRepository.getPlayersByGroup`), mapeando escalações, eventos e goleiros em memória. Caso ocorra qualquer exceção (ex.: falha de rede/offline), cai no fallback para `SharedPreferences`, onde lê `sessions_$groupId` (lista de sessões do grupo) e, para cada sessão encontrada, busca seu histórico local na chave `match_history_$tId`. Em seguida, se existir a chave de configuração `seasons_$groupId`, filtra as partidas pela temporada ativa baseando-se nas datas `startDate` e `endDate`.
- **Impacto:** O fluxo combinava instanciação direta de repositórios Supabase com leitura direta de chaves locais/legadas em `SharedPreferences`.
- **Ação:** Parâmetros opcionais nomeados `matchesRepository` e `playersRepository` foram adicionados à assinatura para possibilitar testes de unidade e injeção de dependências, mantendo as implementações originais como padrão.

---

### 17. Tratamento de erro de JSON e ausência de chaves em `match_history_` e `custom_badges_` — Tarefa T3e (Etapa 3)
- **O que viu:**
  - `match_history_<sessionId>`:
    - Em `match_screen.dart` (linha 565 em `_loadSessionMatches` e linha 3654 em `_appendLocalHistory`), as leituras usam `try/catch` tratando exceções (incluindo JSON corrompido) e revertem para lista vazia `[]`.
    - Em `ranking_screen.dart` (linha 178) e `stats_calculator.dart` (linha 109), `jsonDecode` era executado diretamente sem `try/catch`, arriscando `FormatException` caso a string em disco estivesse corrompida.
  - `custom_badges_<groupId>`:
    - Em `manage_badges_screen.dart` (linha 82) e `player_detail.dart` (linhas 179 e 1818), `jsonDecode` era executado sem `try/catch`, assumindo JSON válido.
- **Impacto:** Diferentes telas lidavam de formas distintas com a robustez na deserialização dos dados locais persistidos no `SharedPreferences`.
- **Ação / Decisão do Dono do Projeto:**
  - Foi aceito que JSON corrompido em `match_history_*` e `custom_badges_*` retorne lista vazia `[]` e que itens que não sejam `Map` sejam descartados em todas as telas (evitando que dados corrompidos quebrem a UI).
  - Foi rejeitado alterar a semântica de decisão nas telas para `isNotEmpty`. Na `main`, a decisão dependia de a chave existir (`containsKey`), inclusive quando o valor salvo fosse uma lista vazia `[]` (ex.: `match_screen.dart` atualiza `_finishedMatches`, `manage_badges_screen.dart` atualiza `_customBadges`, `player_detail.dart` atualiza templates).
  - Para preservar estritamente esse comportamento, foram adicionados os métodos `Future<bool> hasCustomBadges(String groupId)` na interface `CustomBadgesRepository` e `Future<bool> hasSession(String sessionId)` na interface `MatchHistoryStore`, implementados em `PrefsCustomBadgesRepository` e `PrefsMatchHistoryStore` via `containsKey`. No futuro app público (SQLite), o significado corresponderá a "já foi salvo alguma vez".
  - Em `stats_calculator.dart`, o fallback foi simplificado para `matchHistoryStore ?? AppServices.instance.matchHistory`, com injeção explícita do store nos testes de unidade correspondentes.

---

### 18. Chave `match_history_` em `lib/data/supabase/supabase_site_sync_service.dart` (linhas 132, 198, 199) — Tarefa T3e (Etapa 4)
- **O que viu:** No serviço `SupabaseSiteSyncService` (movido de `lib/services/sync_service.dart` para `lib/data/supabase/` na Tarefa T3c), há rotinas de normalização de IDs de jogadores em lote e renomeação de IDs de sessão que varrem todas as chaves do `SharedPreferences` que começam com `match_history_` e reescrevem o JSON normalizado ou movem de `match_history_$oldId` para `match_history_$newId`.
- **Impacto:** O arquivo `supabase_site_sync_service.dart` manipula chaves `match_history_` em nível de migração/backup de dados, de forma similar ao `lib/data/supabase/site_data_generator.dart`.
- **Ação:** Seguindo a instrução da Tarefa T3e de não alterar comportamentos de sync de dados ou serviços legados além do escopo das telas/calculators, o código em `supabase_site_sync_service.dart` foi preservado sem alterações e registrado aqui.

---

### 19. Levantamento de ações de escrita nas telas e condicionamento a `!isReadOnly` — Tarefa T4 (Etapa 3)
- **O que viu:** Foi realizado o levantamento de todas as ações de escrita (salvar, editar, apagar, reordenar, promover etc.) existentes nas telas do app, classificando quais atualmente exigem privilégio de admin e quais são abertas a qualquer membro ou usuário.
- **Ações de escrita que NÃO exigem admin (condicionadas a `!isReadOnly` sem impor admin):**
  1. `lib/screens/history_screen.dart:168` (`_clearHistory`): Limpar todas as partidas do histórico da sessão. Não exige admin (comportamento legado com confirmação em diálogo). No app web/read-only não deve existir. Condicionado a `!isReadOnly`.
  2. `lib/screens/history_screen.dart:188` (`_promptPasswordForEdit`): Solicitar senha local ("0101") para editar partida do histórico. Não exige admin Supabase. No app web/read-only não deve existir. Condicionado a `!isReadOnly`.
  3. `lib/screens/history_screen.dart:261` (Botão de lixeira no `AppBar`): Condicionado a `!isReadOnly`.
  4. `lib/screens/history_screen.dart:327` (Botão de edição no card de partida): Condicionado a `!isReadOnly`.
  5. `lib/screens/edit_match_screen.dart:405` (`_saveChanges`): Salva alterações de placar e eventos de uma partida já jogada no Supabase via `MatchesRepository`. Não exige admin (acessado via senha local). No app web/read-only não deve existir. Condicionado a `!isReadOnly`.
  6. `lib/screens/edit_match_screen.dart:498` (Botão `SALVAR` no `AppBar`): Condicionado a `!isReadOnly`.
  7. `lib/screens/match_screen.dart:1045` (Botão "Encerrar Partida" no diálogo de confirmação): Sem restrição de admin; no web somente leitura não deve existir; condicionado a `!isReadOnly`; **decidido: `match_screen` não existe na web**.
  8. `lib/screens/match_screen.dart:3361` (`_finishMatch`): Grava o encerramento da partida na fila outbox e no histórico local. Sem restrição de admin; no web somente leitura não deve existir; condicionado a `!isReadOnly`; **decidido: `match_screen` não existe na web**.
  9. `lib/main_personal.dart:258` (`_showGroupDialog`): Criar novo grupo ou editar nome do grupo. Criar grupo: qualquer usuário logado. Editar o nome exige admin do grupo (`groups_repository.dart:320`; correção de 15/11: o texto antigo dizia "ação do dono da conta"). No app web/read-only não deve existir. Condicionado a `!isReadOnly`.
  10. `lib/main_personal.dart:384` (`_deleteGroup`): Excluir grupo: **exige admin** do grupo (`groups_repository.dart:349`). No app web/read-only não deve existir. Condicionado a `!isReadOnly`.
  11. `lib/main_personal.dart:834` (Menu de contexto do grupo: Editar / Excluir): Condicionado a `!isReadOnly`. **Editar/excluir grupo exige admin** (`groups_repository.dart:320, 349`; não é "ação do dono"), mas o menu ⋮ aparece para qualquer um e o repositório recusa depois: é o defeito A4 / tarefa C3a (docs/C-TASK.md).
  12. `lib/main_personal.dart:870` (FAB de criar grupo): Condicionado a `!isReadOnly`.
  13. `lib/screens/player_detail.dart:1004, 3101` (`_savePlayerIcon` / `_openIconPicker`): Atualização de foto/ícone de perfil. Permitido ao dono do perfil ou ao admin (`_canEditProfile`). Condicionado a `!isReadOnly`.
  14. `lib/screens/player_detail.dart:1052, 1105, 3752` (`_saveGoalSound` / `_showAudioPickerModal`): Escolha de som de gol. Permitido ao dono do perfil ou ao admin (`_canEditProfile`). Condicionado a `!isReadOnly` e `hasGoalSounds`.
  15. `lib/screens/manage_badges_screen.dart:1153, 1558, 1667, 1737` (`_saveBadges`, botões e FAB de troféus): Salvar e excluir insígnias e troféus personalizados. Não exigia admin na main. No modo read-only não deve existir. Condicionado a `!isReadOnly`.
  16. `lib/screens/player_detail.dart:985, 1632, 3720` (`_savePlayerName`, `_showEditNameDialog`, botão "Editar nome"): Editar apelido local do jogador no cache. Não exigia admin na main. Condicionado a `!isReadOnly`.
  17. `lib/screens/join_group_screen.dart:20, 106` (`_submit`, botão "SOLICITAR ENTRADA"): Solicitar entrada em grupo com código de convite via `AppServices.instance.members.requestToJoin`. Aberto a qualquer usuário autenticado (não exige admin). Condicionado a `!isReadOnly`.
  18. `lib/screens/match_screen.dart:228-257, 309, 313, 2824, 4030` (`_saveMatchState`, `_syncToCloud`, cache de jogadores e log de sync): Gravações de estado transiente e rascunho de pelada em andamento no `SharedPreferences` e Supabase. Não exigiam admin na main; `_syncToCloud` é condicionado a `hasCloudDraftSync`; a persistência definitiva do encerramento é tratada em `_finishMatch` (item 8). **Decidido: `match_screen` não existe na web**.

- **Ações de escrita que EXIGEM admin (condicionadas a `canAdminister` e suas respectivas flags):**
  1. `lib/screens/sessions_screen.dart:163` (`onEdit`): Editar sessão — exige admin (`canAdminister`).
  2. `lib/screens/sessions_screen.dart:164` (`onDelete`): Excluir sessão — exige admin (`canAdminister`).
  3. `lib/screens/sessions_screen.dart:211` (FAB de criar sessão) — exige admin (`canAdminister`).
  4. `lib/screens/players_screen.dart:436, 460, 495` (Menu e exclusão de jogador do elenco) — exige admin (`canAdminister`).
  5. `lib/screens/players_screen.dart:796` (FAB de adicionar jogador ao elenco) — exige admin (`canAdminister`).
  6. `lib/screens/settings_screen.dart:170-250`: Acesso aos blocos de gestão e customizações de grupo (`ManageMembersScreen`, `ManageSeasonsScreen`, `ManageJoinRequestsScreen`, `AdminDebugScreen`). Não altera dados diretamente nessa tela, mas restringe navegação às telas de gestão. Exige admin (`canAdminister`).
  7. `lib/screens/manage_members_screen.dart:54, 153` (`_toggleAdmin` / Switch): Promover ou rebaixar membros — exige admin (`canAdminister`).
  8. `lib/screens/manage_seasons_screen.dart:37, 200, 313, 335` (Criar, editar e excluir temporadas) — exige admin (`canAdminister`).
  9. `lib/screens/manage_join_requests_screen.dart:42, 77, 238` (Aprovar e rejeitar solicitações de entrada) — exige admin (`canAdminister`).
  10. `lib/screens/manage_badges_screen.dart:377, 439` (Definir áudio de gol de jogadores) — exige admin (`canAdminister` e `hasGoalSounds`).
  11. `lib/screens/manage_badges_screen.dart:338, 351, 364` (Definir cosméticos de jogadores) — exige admin (`canAdminister` e `hasCosmetics`).
  12. `lib/screens/player_detail.dart:1373, 1984, 2622, 2762` (`_saveManualBadge`, `_showRemoveManualBadgeDialog`, botão "Atribuir Prêmio" e remoção por long press) — exige admin (`canAdminister`).
  13. `lib/screens/player_detail.dart:3350, 3551, 3740` (`_showEditCommunityDialog`, `setCommunityAttributes`, botão "Atributos") — exige admin (`canAdminister`).
  14. `lib/screens/admin_debug_screen.dart:46` (Limpar cache, recalcular overall, forçar sync) — tela exclusiva de admin (`canAdminister` e `hasAdminDebug`).

---

### 20. Denominador e conceito de percentual em "Mais Perdeu Junto" (`player_detail.dart`) — Bug B4
- **O que viu:**
  - Na tela `PlayerDetailScreen` (`lib/screens/player_detail.dart:1024-1038`), a categoria "Mais Perdeu Junto" (`id: 'mostLossesWith'`) usa `totalReference: myTotalLosses` (total de derrotas do jogador) para o cálculo percentual dos companheiros em `buildDistributionList` (`lib/screens/player_detail.dart:948-949`).
  - Como no futebol cada derrota envolve múltiplos companheiros em campo ao mesmo tempo (ex.: 5 companheiros em cada jogo), cada companheiro presente acumula +1 na sua contagem de derrotas conjuntas. Dessa forma, a soma dos percentuais na barra de distribuição excede 100% (ex.: 5 derrotas sofridas em equipe resultam em somatório de até 500% entre os parceiros).
  - Em contraste, a função de ranqueamento Top 1 `findMax` (`lib/screens/player_detail.dart:1161-1165`) e o grid anterior à introdução de `PlayerStatDistributionCard` (commit `ea08813`) utilizavam `ratioBaseMap: gamesWith` (jogos atuando juntos com aquele parceiro), calculando a taxa de derrota conjunta (`lossesWith / gamesWith`).
- **Dúvida / Impacto:** Qual deve ser o critério e o denominador padrão para o card "Mais Perdeu Junto":
  1. Taxa de derrotas quando atuam juntos (`lossesWith / gamesWith`, ex.: "perdeu 4 de 5 partidas jogadas com fulano = 80% de taxa de derrota")?
  2. Proporção das derrotas do jogador em que aquele parceiro esteve presente (`lossesWith / myTotalLosses`), ajustando a visualização da barra para não pressupor partição estrita de 100%?
- **Ação:** Registrado aqui para alinhamento antes de modificar o cálculo.
Resolvido em feature/player-advanced-stats

---

### 21. `id` nulo na criação da temporada padrão em `createGroup` — Bug B1
- **O que viu:**
  - Em `lib/data/supabase/groups_repository.dart:134-138`, o método `createGroup` insere uma temporada padrão ('Temporada 1') sem fornecer o campo `'id'`. No banco Supabase PostgreSQL, a coluna `id` da tabela `seasons` possui restrição `NOT NULL` e não possui gerador de chave default (`gen_random_uuid()`), resultando no erro `PostgrestException: null value in column "id" of relation "seasons" violates not-null constraint (23502)`.
  - Como as chamadas REST em `createGroup` são sequenciais e não utilizam transação, o grupo é criado em `groups` e o criador é adicionado em `group_members`, mas a falha em `seasons` aborta o fluxo, gerando grupos órfãos sem temporada.
  - O mesmo código existia na tag `pre-refactor` (introduzido no commit `4f287b5` em 13/09/2026 por Enzo).
- **Dúvida / Impacto:** Devemos gerar o `id` da temporada no código Dart via `const Uuid().v4()` (padronizando com a criação de jogadores em `players_repository.dart:100` e temporadas em `data_migration_service.dart:327`), ou deve ser adicionado um `DEFAULT gen_random_uuid()` no schema da tabela `seasons` do PostgreSQL? E como tratar os grupos órfãos já existentes no Supabase (criar temporada padrão via script/migration)?
- **Ação:** Registrado aqui para direcionar a correção na tarefa correspondente ao Bug B1.
Resolvido em fix/create-group-season-id

---

### 22. Desconexão entre cache local (`players_<groupId>`) e Supabase na edição e criação de jogadores — Bugs B2 e B3
- **O que viu:**
  - Em `lib/screens/player_detail.dart:1207-1225`, o método `_savePlayerName` altera somente a chave local `'players_${widget.groupId}'` no `SharedPreferences`, sem chamar `AppServices.instance.players.updatePlayer` no Supabase e sem invalidar o cache `players:group:$groupId` do `CacheStore`. Assim que `GroupBootstrap.prefetch` roda ou outra tela consulta o Supabase, o nome antigo sobrescreve o cache local.
  - Em `lib/screens/players_screen.dart:140-159`, `_addNewPlayer` cria o jogador no Supabase via `createGhostPlayer`, mas não atualiza a chave `'players_${widget.groupId}'` nem invalida o cache. Em seguida, a tela de partida (`match_screen.dart:2806-2827`) lê o elenco de `'players_${widget.groupId}'` e só consulta o Supabase se a chave local estiver completamente vazia. Por isso, jogadores recém-criados só aparecem em peladas criadas posteriormente (após um novo `prefetch`).
- **Dúvida / Impacto:** O repositório `PlayersRepository` deve se responsabilizar por invalidar o `CacheStore` e/ou atualizar o snapshot local do `GroupBootstrap` após inserções (`createGhostPlayer`) e alterações de nome (`updatePlayer`), garantindo que todas as telas enxerguem os dados sincronizados imediatamente?
- **Ação:** Registrado aqui para direcionar a resolução conjunta dos bugs B2 e B3.
Resolvido em fix/players-cache

---

### 23. Desfazer em `createGroup` e dependência de `deleteGroup` com `requireAdmin` — Bug B1
- **O que viu:**
  - O método `deleteGroup(String groupId)` em `lib/data/supabase/groups_repository.dart:161-168` exige permissão de administrador via `await _permissions.requireAdmin(groupId, ...)`.
  - No fluxo de `createGroup`, caso ocorra falha após a inserção do grupo em `groups` (por exemplo, na criação do jogador ou na inserção em `group_members`), o usuário ainda não possui o vínculo de admin estabelecido e sincronizado na tabela `group_members`, de modo que chamar `deleteGroup` no bloco de rollback lançaria `Exception('Access denied: Only administrators can delete the group.')`, mascarando o erro original e abortando o processo de limpeza.
  - Além disso, `deleteGroup` apenas remove da tabela `groups` e não remove registros parciais inseridos em `group_members`, `players` ou `seasons`.
- **Ação tomada:** Conforme especificado na tarefa, o rollback em `createGroup` não utilizou `deleteGroup`, executando diretamente chamadas `_client.from(...).delete()` na ordem inversa estrita (`seasons`, `group_members`, `players`, `groups`), cada qual isolada em seu próprio bloco `try/catch` com `debugPrint`, garantindo que nenhuma falha no rollback impeça a execução dos demais passos nem oculte a exceção original (`rethrow`).

---

### 24. Mapeamento de inserts em `lib/data/supabase/` sem envio de `id`
- **O que viu:** Varredura completa via `grep -rn "\.insert(" lib/data/supabase/` identificou todos os pontos de inserção no Supabase. Os seguintes inserts não enviam a coluna `'id'`:
  1. `lib/data/supabase/seasons_repository.dart:81` (`seasons`): o método `createSeason` monta `insertPayload` (linhas 67–77) apenas com `group_id`, `name`, `start_date`, `end_date`, `is_active`, sem enviar `'id'`. Como a tabela `seasons` no PostgreSQL tem coluna `id` `NOT NULL` sem default (`gen_random_uuid()`), qualquer chamada a `createSeason` falhará com o mesmo erro `23502` observado em `createGroup`. **Requer atenção prioritária.**
  2. `lib/data/supabase/matches_repository.dart:185, 237, 318` (`match_lineups`): inserções utilizam `toMap(includeId: false)`. Se a tabela possuir PK composta ou `DEFAULT uuid_generate_v4()`, funciona normalmente; caso contrário, falhará se `id` for obrigatório.
  3. `lib/data/supabase/matches_repository.dart:189, 246, 327, 372` (`match_events`): inserções utilizam `toMap(includeId: false)`.
  4. `lib/data/supabase/matches_repository.dart:255, 336` e `lib/data/supabase/ratings_repository.dart:70` (`rating_history`): inserções utilizam `toMap(includeId: false)`.
  5. `lib/data/supabase/group_members_repository.dart:93` (`group_members`): insere `group_id`, `player_id`, `role` (chave primária natural composta).
  6. `lib/data/supabase/group_members_repository.dart:149` (`group_join_requests`): insere `group_id`, `user_id`, `requested_name` sem `id`.
  7. `lib/data/supabase/action_logs_repository.dart:26` (`group_action_logs`): insere `group_id`, `actor_id`, `action`, `target_player_id`, `details` sem `id`.
  8. `lib/data/supabase/session_arrivals_repository.dart:93` (`session_arrivals`): insere `session_id`, `player_id`, `arrival_order`, `desistiu`, `team`, `is_goalkeeper` sem `id`.
- **Ação / Confirmação das tabelas (Bug B1b):**
  1. `seasons` (`lib/data/supabase/seasons_repository.dart:81`): **Corrigido no Bug B1b.** Extraída a função pura `buildCreateSeasonPayload` gerando `id` com `const Uuid().v4()`, sanando o erro 23502.
  2. `match_lineups` (`lib/data/supabase/matches_repository.dart`): Chave primária numérica auto-incrementada (`int? id` em `MatchLineupModel`, gerada pelo PostgreSQL via IDENTITY/serial). Não requer nem deve receber `id` do cliente.
  3. `match_events` (`lib/data/supabase/matches_repository.dart`): Chave primária numérica auto-incrementada (`int? id` em `MatchEventModel`, gerada pelo PostgreSQL via IDENTITY/serial). Não requer nem deve receber `id` do cliente.
  4. `rating_history` (`matches_repository.dart` e `ratings_repository.dart`): Tabela legada sem chamadores ativos no fluxo do app (ver `ARCHITECTURE.md` 4.1 e `CODIGO_MORTO.md`); no schema do Supabase possui default (`gen_random_uuid()` ou identity).
  5. `group_members` (`lib/data/supabase/group_members_repository.dart:93`): Chave primária natural composta `(group_id, player_id)`. Não possui coluna `id`.
  6. `group_join_requests` (`lib/data/supabase/group_members_repository.dart:149`): Tabela possui `DEFAULT gen_random_uuid()` na coluna `id` no Supabase.
  7. `group_action_logs` (`lib/data/supabase/action_logs_repository.dart:26`): Tabela de auditoria com `DEFAULT gen_random_uuid()` (ou serial) na coluna `id`.
  8. `session_arrivals` (`lib/data/supabase/session_arrivals_repository.dart:93`): Tabela de rascunho com chave composta `(session_id, player_id)` ou default gerado pelo banco.
  - Conclusão: com `groups_repository` (B1) e `seasons_repository` (B1b) corrigidos, **não há outros inserts em tabelas que sofram do erro de `id NOT NULL` sem default**.

---

### 25. `lib/app/app_features.dart` (linha 67) com `isReadOnly: true` commitado na `main`
- **O que viu:**
  - No commit `fc7d0d68dcdd49a8db5b126d6a864fc0cb13c32c` ("docs: atualização de docs"), o arquivo `lib/app/app_features.dart` foi commitado com `isReadOnly: true` na classe `_PersonalAppFeatures` (provavelmente resquício de teste manual das flags da T4).
  - Isso faz com que o teste unitário existente `test/app/app_features_test.dart` (linha 18: `expect(features.isReadOnly, isFalse)`) falhe na `main`.
- **Impacto / Ação:** Conforme as regras do projeto de não alterar arquivos fora do escopo estrito da tarefa para manter o `git diff main --stat` limpo e focado, o arquivo não foi alterado na branch `fix/create-group-season-id`. Registrado aqui para que o valor seja revertido para `isReadOnly: false` na `main`. (Resolvido no commit `1f146ef` na `main`).

---

### 26. Sequência de passos sem transação em `createSeason` — Bug B1b
- **O que viu:**
  - Em `lib/data/supabase/seasons_repository.dart:83-105`, o método `createSeason` executa dois passos sequenciais via REST sem bloco transacional:
    1. Se `isActive == true`, desativa previamente todas as temporadas existentes do grupo (`update({'is_active': false}).eq('group_id', groupId)`).
    2. Em seguida, monta o payload e executa o `insert` da nova temporada em `seasons`.
  - Antes da correção do Bug B1b, a falha imediata no `insert` (devido a `id` nulo com restrição `NOT NULL`) deixava o grupo em um estado inconsistente: as temporadas ativas anteriores já haviam sido desativadas no passo 1 e nenhuma nova temporada ativa era criada.
  - Com a inclusão do `'id': const Uuid().v4()` em `buildCreateSeasonPayload`, o `insert` passa a ser bem-sucedido.
  - A ordem e a lógica dos passos foram estritamente preservadas conforme a regra da tarefa. Caso no futuro ocorram falhas de rede entre o passo 1 e o passo 2, a migração para uma RPC (função PostgreSQL atômica) ou rollback explícito pode ser considerada.

---

### 27. Respostas do Passo 0 — Bugs B2 e B3 (Snapshot e CacheStore)
- **(a) Como o snapshot `players_<groupId>` é montado hoje:**
  Em `lib/services/group_bootstrap.dart:83-122` (`GroupBootstrap._run`), o fluxo busca o elenco remoto via `AppServices.instance.players.getPlayersByGroup(groupId)`. Em paralelo, busca o histórico de partidas do grupo (`getAllGroupMatches(groupId)`) e computa as notas dos jogadores em background via `compute(_computeRatings, history)`. Para cada jogador `p`, monta o mapa por meio de `GroupBootstrap.playerSnapshotMap(p, nota)` (calculando o `overall` a partir da nota e dos atributos comunitários) e grava a lista serializada em JSON no `SharedPreferences` sob a chave `players_<groupId>` (junto a `ratings_snapshot_at_<groupId>`).
- **(b) Se `SupabasePlayersRepository` já invalida o cache `players:group:<groupId>` do `CacheStore` ao criar/editar/remover jogador:**
  **NÃO invalida.** Os métodos `createGhostPlayer`, `updatePlayer` e `removePlayerFromGroup` realizavam as mutações apenas nas tabelas remotas `players` e `group_members`, sem nenhuma chamada a `_cache.invalidate('players:group:$groupId')`.
- **Ajustes e Regras adotadas:**
  1. `SupabasePlayersRepository` passa a chamar `await _cache.invalidate('players:group:$groupId')` após o sucesso de `createGhostPlayer`, `updatePlayer` e `removePlayerFromGroup`. Em `updatePlayer`, o parâmetro nomeado opcional `groupId` é aceito; se não fornecido, o repositório consulta as associações em `group_members` do atleta para invalidar o cache dos respectivos grupos.
  2. Criado o método `GroupBootstrap.refreshLocalSnapshot(groupId)`, que recria a chave `players_<groupId>` no mesmo formato a partir de `getPlayersByGroup(groupId)` preservando as notas já calculadas no snapshot existente (ou `p.rating ?? kRatingBase`), sem estourar erro para a UI caso falhe. Chamado em `_addNewPlayer`, remoção de jogador e após renomear.
  3. `updatePlayer` no repositório Supabase: anteriormente não realizava nenhuma checagem de permissão no código Dart. Passa a validar (quando `groupId` for informado) que o solicitante é administrador do grupo (`_permissions.isAdmin(groupId)`) OU é o próprio dono do perfil (`player.creatorId == currentUserId` ou verificação via `getPlayerById`). Outros membros recebem exceção de permissão (`Acesso negado: somente administradores ou o próprio jogador podem alterar o perfil.`). Na UI, o botão "Editar nome" é condicionado a `_canEditProfile` (igual ao de foto).

### 28. RLS de `players` já cobre a regra de renomear (revisão da T-B2/B3)
- **O que viu:** `pg_policies` da tabela `players` (02/11/2026): as policies de UPDATE (`players_update`, `players_admin_update`, `members_can_update_icon_and_sound`) permitem alterar a linha só se `creator_id = auth.uid()` (dono) ou se o usuário é admin de um grupo em que o jogador está (`group_members`).
- **Impacto:** `updatePlayer` sem `groupId` ou com `creatorId` forjado no objeto não consegue gravar no banco; a checagem de permissão do app serve para mostrar a mensagem amigável. O banco é a barreira real.
- **Ação:** nenhuma no código. Observação: o RLS libera o dono a alterar QUALQUER coluna da própria linha (não só o nome); se um dia isso importar, restringir por coluna ou RPC.

---

### 29. Respostas do Passo 0 — Bug B5 (Fila de Partidas Outbox e Idempotência)
- **(a) O formato exato de um job em `pending_matches_v1` (campos e tipos):**
  - `match_id`: `String` (UUID da partida).
  - `attempts`: `int` (contagem de tentativas acumuladas, começa em 0).
  - `match`: `Map<String, dynamic>` com dados da tabela `matches`:
    - `id`: `String` (UUID da partida, idêntico a `match_id`)
    - `session_id`: `String` (UUID da sessão)
    - `group_id`: `String` (UUID do grupo)
    - `score_red`: `int`
    - `score_white`: `int`
    - `played_at`: `String` (data/hora em ISO 8601)
    - `duration_seconds`: `int`
  - `lineups`: `List<Map<String, dynamic>>` (sem `match_id`), onde cada item contém:
    - `player_id`: `String` (UUID do atleta)
    - `team`: `String` (`'red'` ou `'white'`)
    - `is_goalkeeper`: `bool`
  - `events`: `List<Map<String, dynamic>>` (sem `match_id`), onde cada item contém:
    - `player_id`: `String` (UUID do atleta)
    - `assist_player_id`: `String?` (UUID do assistente ou `null`)
    - `event_type`: `String` (ex.: `'goal'`)
    - `team`: `String` (`'red'` ou `'white'`)
    - `minute`: `String?` (minuto do evento ou `null`)
  - *Campos novos opcionais (Bug B5):*
    - `permanent_failures`: `int` (contagem de erros permanentes consecutivos, começa em 0).
    - `status`: `String?` (`'failed'` após 2 falhas permanentes seguidas).
    - `error_code`: `String?` (ex.: `'23503'`).
    - `error_message`: `String?` (texto curto do erro).
    - `failed_at`: `String?` (timestamp ISO 8601 da falha).
- **(b) Ordem das escritas em `savePendingMatch`, falhas parciais e idempotência (`isRetry`):**
  - **Ordem de escrita:**
    1. `_client.from("matches").upsert({...match, "id": matchId})`
    2. Se `isRetry == true`: executa em paralelo `_client.from("match_lineups").delete().eq("match_id", matchId)` e `_client.from("match_events").delete().eq("match_id", matchId)`.
    3. Executa em paralelo `insert` em `match_lineups` e `match_events`.
  - **O que fica gravado se falhar no meio:** Se falhar no passo 1, nada é gravado. Se falhar no passo 3, a linha em `matches` e parte de escalações/eventos podem ficar gravados.
  - **Idempotência e `isRetry`:** O reenvio (`isRetry == true`, ativado sempre que `attempts > 0`) usa `upsert` na tabela principal (`matches`) pelo `id` pré-gerado e faz `delete` prévio completo em `match_lineups` e `match_events` antes de reinserir. Portanto, **o envio é 100% idempotente e um reenvio NUNCA duplica dados**.
- **(c) Todos os pontos que leem a fila (`readAll`) e como o selo/diálogo obtém a lista:**
  - `SupabaseMatchOutbox.readAll()` é chamado exclusivamente em `SupabaseMatchesRepository._pendingMatches()` (`lib/data/supabase/matches_repository.dart:27`), o qual alimenta `getMatchesBySession` e `getMatchesByGroup` para mesclar partidas pendentes em memória no Histórico, Ranking e Estatísticas.
  - O selo da AppBar em `match_screen.dart:1721-1734` monitora `AppServices.instance.outbox.pending` via `ValueListenableBuilder<int>`.
  - O diálogo `_showPendingSyncDialog` (`match_screen.dart:3702-3734`) exibe a contagem de `outbox.pending` e o texto de `outbox.lastError`, sem listar as partidas. No Passo 3, ele passará a consumir `outbox.failedJobs()` quando `outbox.failed.value > 0`.

---

### 30. Descarte local vs. linhas parciais no Supabase em erros permanentes (Bug B5 - revisão Claude Code)
- **O que viu:**
  - Quando `savePendingMatch` falha com um erro permanente (por exemplo `23503` violação de chave estrangeira em `match_lineups` ou `match_events`), a ordem de escrita é:
    1. `_client.from("matches").upsert({...match, "id": matchId})` (bem-sucedido)
    2. Se `isRetry == true`: `delete` em `match_lineups` e `match_events`
    3. `insert` em paralelo em `match_lineups` e `match_events` (falha aqui)
  - Com isso, a linha principal na tabela `matches` (e possíveis escalações/eventos gravados antes da falha) já foi gravada e commitada no Supabase.
  - Quando o usuário toca em "Descartar" no diálogo de "Partidas com problema", o método `discardFailed(matchId)` remove o registro apenas do armazenamento local do dispositivo (`SharedPreferences`, chave `pending_matches_v1`). A linha parcial em `matches` permanece no Supabase.
- **Impacto:** A partida pode ficar no banco de dados remoto com registro de placar mas sem escalação completa ou sem eventos.
- **Ação:** Nenhuma alteração de código ou banco de dados nesta etapa (preservando a regra de não alterar tabelas/RPCs/RLS). Registrado aqui para futura avaliação de migração para RPC transacional atômica no Supabase para criação de partidas ou rotina de limpeza remota ao descartar.

---

### 31. Atualização e harmonização de documentação — Pós-Fase 1b (03/11/2026)
- **O que viu e corrigiu na documentação:**
  1. `docs/TASKS.md`:
     - Tabela de Status atualizada marcando a Fase 1b como concluída (217 testes passando).
     - Marcadas todas as tarefas da Fase 1b como concluídas com o nome de suas respectivas branches: T-B1 (`fix/create-group-season-id`), T-B1b (`fix/create-season-id`), T-B2/B3 (`fix/players-cache`), T-B4 (`feature/player-advanced-stats`), T-B5 (`fix/outbox-permanent-errors`), T-B6 (`fix/offline-startup`), T-B6b (`fix/groups-offline-cache`), T-B6c (`fix/home-pending-indicator`).
     - Pergunta em aberto 4: corrigida frase desatualizada ("o repositório continua exigindo admin"), registrando que a checagem no app (`checkPlayerUpdatePermission`) e as policies de RLS do Supabase (`creator_id = auth.uid()` ou admin do grupo em `group_members`) é que protegem a mutação, permitindo ao dono do perfil alterar o próprio nome.
     - Pergunta em aberto 6: atualizada com a decisão do Enzo de que todos os grupos antigos de teste e de terceiros foram apagados do banco em 02/11, adiando a discussão de arquitetura de grupos para após a versão offline.
  2. `docs/BACKLOG.md`:
     - Tabela da Seção 0 atualizada com B1, B2, B3 e B5 corrigidos com suas branches; B4 mantido como corrigido pelo Enzo; B6 mantido como decisão de desenho.
     - Seções 2b e 2c marcadas como resolvidas pela T-B6 (`fix/offline-startup`).
     - Corrigida a suposição antiga de que a HomePage "já usa cache" (agora a HomePage de fato possui cache implementado na T-B6b via `groups:my:<userId>`).
     - Adicionada a seção "Pendências deixadas pela Fase 1b" com as 9 pendências mapeadas e suas origens (DUVIDAS 30, DUVIDAS 26, DUVIDAS 28, DUVIDAS 27, revisão de outbox e testes).
  3. `docs/ARCHITECTURE.md`:
     - Status atualizado no topo para Fase 1 e Fase 1b concluídas (217 testes).
     - Tabela 4.1: adicionado getter `lastLoadFromCache` em `GroupsRepository`.
     - Seção 4.3b: interface `MatchOutbox` atualizada com `failed`, `failedJobs()`, `retryFailed()`, `discardFailed()` e `refreshCounts()`, além de registrar a presença do selo de pendências na HomePage.
     - Seção 9 (item 2): atualizados os gatilhos de envio da fila outbox (incluindo startup e resume do app); detalhado o isolamento de partidas com erros permanentes (`23503`, `23502`, `23514`, `22P02`) via `status: 'failed'`; removida a frase desatualizada que afirmava não existir reenvio ao abrir o app; e incluída a camada de cache de grupos `groups:my:<userId>` no item 3.
     - Seção 11: substituída por "Bugs conhecidos: resolvidos na Fase 1b" com resumo e link para o BACKLOG, mantendo o que permanece em aberto.
  4. `docs/ESTADO_ATUAL.md`:
     - Adicionada a seção curta "Atualização de 03/11/2026 (Fase 1b concluída)" no topo resumindo as 6 correções e a suíte de 217 testes, mantendo o restante do documento como levantamento histórico de 02/11/2026.
  5. `docs/CONTEXTO_NOVA_CONVERSA.md`:
     - Atualizados os tópicos "Onde estamos" e "Próximos passos" para refletir a conclusão da Fase 1b e apontar para a Fase 2 (site).
  6. `lib/main_personal.dart`:
     - Comentário com texto de instrução da tarefa em `_ProfileCheckState.initState` substituído por comentário normal de código.

---

### 32. Levantamento de compatibilidade com Web e modo somente leitura (Fase 2 / T5)
- **Mapeamento de pacotes e APIs nativas (`grep -rn "dart:io|path_provider|screenshot|share_plus|file_picker|audioplayers" lib`):**
  1. `dart:io` e `path_provider`:
     - Ocorrência: `lib/utils/share_helper_io.dart:1,3`.
     - Compatibilidade: Isolado em helper com compilação condicional (`share_helper.dart` exporta `share_helper_stub.dart` por padrão e `share_helper_io.dart` apenas se `dart.library.io` estiver disponível). Em `RankingScreen` e `HistoryScreen`, os botões de compartilhamento/exportação foram protegidos por `kIsWeb`, ficando invisíveis no navegador. Nenhuma tela de leitura acessa `dart:io` na web.
  2. `share_plus`:
     - Ocorrência: `lib/utils/share_helper_io.dart:4`.
     - Compatibilidade: Isolado em `share_helper_io.dart` via compilação condicional.
  3. `screenshot`:
     - Ocorrências: `lib/screens/ranking_screen.dart:8, 41, 632, 1658, 2195`.
     - Compatibilidade: O pacote opera capturando widgets na árvore de renderização do Flutter (`RenderRepaintBoundary`). É compatível com web, porém a ação de compartilhamento que o acionava via `_shareRanking()` foi desabilitada no web (`if (kIsWeb) return;` e botão oculto na AppBar).
  4. `audioplayers`:
     - Ocorrências:
       - `lib/screens/match_screen.dart:5`: Tela de partida ao vivo omitida na web quando `isReadOnly = true` (`TournamentDashboardScreen` monta abas apenas para `RankingScreen` e `HistoryScreen`).
       - `lib/screens/manage_badges_screen.dart:6`: Tela de gestão inacessível em modo somente leitura (`hasMembershipManagement=false`, `isReadOnly=true`).
       - `lib/screens/player_detail.dart:9`: O pacote possui implementação web (`audioplayers_web`); adicionalmente, os controles de reprodução/atribuição de áudios de gol estão condicionados a `AppServices.instance.features.hasGoalSounds` (desativado na web: `false`).
  5. `file_picker`:
     - Nenhuma ocorrência em `lib/` (presente em `pubspec.yaml`, mas não utilizado no código Dart).
- **Validação de fallback com snapshot local `players_<groupId>` vazio:**
  - Verificado que telas como `PlayerComparisonScreen` e `RankingScreen` realizam fallback transparente para `AppServices.instance.players.getPlayersByGroup(groupId)` quando a chave `players_<groupId>` do `SharedPreferences` não existe.
  - Cobertura assegurada por testes unitários dedicados em `test/screens/player_comparison_test.dart` e `test/screens/ranking_screen_fallback_test.dart`.
- **Compilação Web:**
  - Criado o entrypoint provisório `lib/main_web.dart` com `AppFeatures.webReadonly()`.
  - Executado `flutter build web -t lib/main_web.dart` com sucesso (código de saída 0).

---

### 33. Menu ⋮ de editar/excluir pelada oculto para não-admins (`sessions_screen.dart` e `session_list_tile.dart`)
- **O que viu:**
  - Em `lib/screens/sessions_screen.dart:152`, `SessionListTile` passou a receber `showActions: _canAdminister` (onde `_canAdminister = AppServices.instance.features.canAdminister(_isAdmin)`).
  - Em `lib/widgets/session/session_list_tile.dart:100`, o `PopupMenuButton` só é instanciado se `showActions && (onEdit != null || onDelete != null)`.
  - Antes desta alteração, no app personal (`isReadOnly = false`), o menu ⋮ aparecia para qualquer usuário e, ao tocar em "Editar" ou "Excluir", chamava `_denyPermission`, que exibia a SnackBar *"Apenas administradores podem alterar as peladas."*.
- **Impacto / Alinhamento:**
  - No app personal, o menu ⋮ passou a ficar completamente escondido para quem não é administrador do grupo.
  - Esse comportamento está alinhado à regra geral descrita na Seção 5 do `ARCHITECTURE.md` (*"Regra: tela de admin/engrenagem/edição aparece se AppFeatures permitir e PermissionService.isAdmin for true"*) e ao item 2.4 do Plano de Ação (*"Esconder em vez de mostrar e recusar"*).

---

### 34. Auditoria das gravações em SharedPreferences em `lib/screens/player_detail.dart`
- **Mapeamento das 5 ocorrências de `prefs.setString` e caminhos de execução:**
  1. **Linha 1237 (`_savePlayerName`):**
     - **Chave:** `'players_${widget.groupId}'` (atualiza nome do jogador no cache do elenco).
     - **Botão / Fluxo:** Acionado pelo botão `OutlinedButton.icon` com rótulo `'Editar nome'` (linha 3930), que abre o diálogo `_showEditNameDialog` (linha 1883). Ao pressionar 'Salvar' (linha 1914), chama `_savePlayerName(newName)`.
     - **Proteção:**
       - Na UI: botão condicionado a `if (_canEditProfile)`.
       - No diálogo: `_showEditNameDialog` inicia com guard `if (!_canEditProfile) return;`.
       - No método de gravação: `_savePlayerName` inicia com guard `if (!_canEditProfile) return;`.
       - O getter `_canEditProfile` (linhas 60-65) retorna `false` quando `isReadOnly == true` (pois `_canAdminister` é `false` e `if (AppServices.instance.features.isReadOnly) return false;`).
       - **Situação:** Inalcançável em modo somente leitura (`isReadOnly = true`).
  2. **Linha 1282 (`_savePlayerIcon`):**
     - **Chave:** `'players_${widget.groupId}'` (atualiza ícone/foto do jogador no cache do elenco).
     - **Botão / Fluxo:** O usuário toca no card `FifaCard` (`onIconTap: _canEditProfile ? _openIconPicker : null`, linha 3870) ou no botão `OutlinedButton.icon` com rótulo `'Mudar foto'` (linha 3920, condicionado a `if (_canEditProfile && _pendingIcon == null)`). Após selecionar um ícone no picker, surge o botão `ElevatedButton.icon` `'Salvar Ícone'` (linha 3878), que chama `_savePlayerIcon(_pendingIcon!)`.
     - **Proteção:**
       - Na UI: tanto o toque no avatar quanto o botão 'Mudar foto' são restritos a `_canEditProfile`.
       - No método de gravação: `_savePlayerIcon` inicia com guard `if (!_canEditProfile) return;`.
       - Como `_canEditProfile` é `false` quando `isReadOnly = true`, o fluxo inteiro está protegido.
       - **Situação:** Inalcançável em modo somente leitura (`isReadOnly = true`).
  3. **Linha 1336 (`_saveGoalSound`):**
     - **Chave:** `'players_${widget.groupId}'` (atualiza URL/label de som de gol no cache do elenco).
     - **Botão / Fluxo:** Acionado pelo container de som de gol (linha 3963, condicionado a `if (AppServices.instance.features.hasGoalSounds && _canEditProfile)`), que abre o modal `_showAudioPickerModal` (linha 1362). No modal, o botão "Salvar Som Selecionado" / "Usar Som Padrão" (linha 1585) chama `_saveGoalSound(...)`, e o botão "Redefinir para Padrão" (linha 1608) chama `_saveGoalSound(null)`.
     - **Proteção:**
       - Na UI: bloco visível apenas se `hasGoalSounds && _canEditProfile`. Na web, `hasGoalSounds = false` e `isReadOnly = true`.
       - No modal: `_showAudioPickerModal` possui guard `if (!AppServices.instance.features.hasGoalSounds || !_canEditProfile) return;`.
       - No método de gravação: `_saveGoalSound` possui guard `if (!AppServices.instance.features.hasGoalSounds || !_canEditProfile) return;`.
       - **Situação:** Inalcançável em modo somente leitura (`isReadOnly = true`).
  4. **Linha 1653 (`_saveManualBadge`):**
     - **Chave:** `'players_${widget.groupId}'` (adiciona troféu manual ao cache do elenco).
     - **Botão / Fluxo:** Acionado pelo botão `IconButton` com tooltip `'Dar Prêmio Manual'` (linha 2879), que abre `_showAddManualBadgeDialog` (linha 2066). Ao tocar em um troféu disponível na lista (linha 2219), chama `_saveManualBadge(...)`.
     - **Proteção:**
       - Na UI: botão condicionado a `if (_canAdminister)`.
       - No método de gravação: `_saveManualBadge` possui guard `if (!_canAdminister) return;`.
       - O getter `_canAdminister` avalia `AppServices.instance.features.canAdminister(_isAdmin)`, que retorna `!isReadOnly && _isAdmin`. Em modo somente leitura, é estritamente `false`.
       - **Situação:** Inalcançável em modo somente leitura (`isReadOnly = true`).
  5. **Linha 2314 (`_showRemoveManualBadgeDialog`):**
     - **Chave:** `'players_${widget.groupId}'` (remove troféu manual do cache do elenco).
     - **Botão / Fluxo:** Acionado por long-press em um card de insígnia manual no método `_buildBadgeCard` (linha 3014): `if (isManual && index != null && _canAdminister) { _showRemoveManualBadgeDialog(...); }`. No diálogo de confirmação "Remover Prêmio?", o botão "Remover" (linha 2259) remove o troféu e persiste na chave.
     - **Proteção:**
       - Na UI: o `onLongPress` é verificado com `_canAdminister`.
       - No diálogo: `_showRemoveManualBadgeDialog` possui guard `if (!_canAdminister) return;`.
       - Como `_canAdminister` é `false` quando `isReadOnly = true`, o fluxo é protegido.
       - **Situação:** Inalcançável em modo somente leitura (`isReadOnly = true`).
- **Conclusão:** Todas as 5 gravações em `SharedPreferences` de `player_detail.dart` já estão protegidas por guards de nível de método e por condicionais na UI via `_canEditProfile`, `_canAdminister` e `hasGoalSounds`, todas bloqueadas quando `isReadOnly = true`. Nenhuma chave de `SharedPreferences` foi alterada.

---

### 35. Telas que leem presentes (`SessionArrivalsRepository`) e resolução de repositórios em `getAllGroupMatches` — Tarefa T6b
- **Mapeamento das telas que leem presentes (`AppServices.instance.sessionArrivals`):**
  1. `lib/screens/sessions_screen.dart:61` (`getPlayerIdsBySessions`): busca a lista de IDs de jogadores confirmados para cada sessão exibida na lista de peladas, alimentando `_participants` para exibir avatares decorativos nos cards (`SessionListTile`). O comentário do código já prevê: *"Avatares dos confirmados são decorativos: falha (offline) não bloqueia a lista"*. No `TokenSessionArrivalsRepository`, o método devolve `{}` e a lista é renderizada sem avatares, de forma elegante e sem erros.
  2. `lib/screens/match_screen.dart:310, 383` (`replaceArrivals` e `getArrivals`): sincronização do rascunho de pelada em andamento na nuvem. A tela `MatchScreen` não é alcançável em modo somente leitura (`isReadOnly = true`), conforme blindado na T5.
  - Conclusão: `TokenSessionArrivalsRepository` devolvendo listas/mapas vazios atende perfeitamente ao modo web somente leitura.
- **Resolução de repositórios em `getAllGroupMatches` (`lib/utils/stats_calculator.dart:24-25`):**
  - **O que viu:** O método `getAllGroupMatches(groupId)` instanciava `SupabaseMatchesRepository()` e `SupabasePlayersRepository()` como fallback quando os parâmetros opcionais nomeados `matchesRepository` e `playersRepository` eram nulos.
  - **Impacto na Web:** Telas como `PlayerDetailScreen` (linha 209), `PlayersScreen` (linha 108), `PlayerComparisonScreen` (linha 94) e `GroupBootstrap` (linha 140) chamam `getAllGroupMatches(groupId)` sem passar os parâmetros nomeados. Na web, o cliente Supabase opera com a chave `anon` sem privilégio de `SELECT` direto nas tabelas, o que causaria erro de permissão ou retorno vazio.
  - **Ação:** O fallback foi ajustado para verificar `AppServices.isInitialized ? AppServices.instance.matches : SupabaseMatchesRepository()` (e o mesmo para `players` e `matchHistory`), utilizando a injeção em memória do `AppServices` ativo quando inicializado e preservando a instanciação direta prévia apenas caso o serviço global não esteja ativo (ex.: testes unitários isolados). Nenhuma fórmula matemática foi alterada.

---

### 36. Confirmação do cliente Supabase em `SupabaseMatchesRepository()` e `SupabasePlayersRepository()` — Tarefa T6b (Pós-Revisão)
- **O que viu:**
  - Em `lib/bootstrap_personal.dart:25-27`, a inicialização do app personal executa `await SupabaseConfig.initialize();` e obtém `final client = SupabaseConfig.client;`, passando essa instância explicitamente aos construtores `SupabaseMatchesRepository(client: client)` e `SupabasePlayersRepository(client: client)`.
  - Em `lib/data/supabase/matches_repository.dart:18`, o construtor possui `_client = client ?? supabase`.
  - Em `lib/data/supabase/players_repository.dart:93`, o construtor possui `_client = client ?? supabase`.
  - Em `lib/data/supabase/supabase_config.dart:26`, o getter de conveniência está definido como `SupabaseClient get supabase => SupabaseConfig.client;`, que por sua vez aponta para `Supabase.instance.client`.
- **Conclusão:**
  - Fica confirmado que instanciar `SupabaseMatchesRepository()` e `SupabasePlayersRepository()` sem argumentos utiliza exatamente a mesma instância de `SupabaseClient` (`SupabaseConfig.client` / `supabase`) configurada no `bootstrap_personal.dart`.

---

### 37. Auditoria de rotas e chamadas para `MatchScreen` na Web — Tarefa T6b (Pós-Revisão)
- **O que viu:**
  - Foi executado grep exaustivo em todo o projeto (`grep -rn "MatchScreen(" lib`).
  - A única ocorrência em todo o código que instancia `MatchScreen` é `lib/screens/tournament_dashboard_screen.dart:39`.
  - Em `TournamentDashboardScreen:34-45`:
    ```dart
    final isReadOnly = AppServices.instance.features.isReadOnly;
    final List<Widget> screens = [
      if (!isReadOnly)
        MatchScreen(
          tournamentName: widget.tournamentName,
          tournamentId: widget.tournamentId,
          totalPlayers: widget.totalPlayers,
          groupId: widget.groupId,
        ),
      RankingScreen(...),
      HistoryScreen(...),
    ];
    ```
  - E na navegação inferior (`navItems`, linhas 57-61):
    ```dart
    if (!isReadOnly)
      const BottomNavigationBarItem(
        icon: Icon(Icons.sports_soccer),
        label: "Campo",
      ),
    ```
- **Conclusão:**
  - Com `isReadOnly = true` (modo web somente leitura), a aba "Campo" e a tela `MatchScreen` não são construídas nem acessíveis de nenhum ponto da aplicação web. Nenhuma outra tela, rota ou botão abre `MatchScreen`.

---

### 38. Causa da perda do fragmento `#/g/<token>` na URL no Flutter Web e correção — Tarefa T6b (Correção 2)
- **O que viu (`lib/main_web.dart:71-103` e `lib/bootstrap_web.dart:24-85`):**
  1. **Investigação da perda do fragmento na barra de endereços:**
     - Ao acessar `http://localhost:5000/#/g/<token>`, o `bootstrapWeb()` lia o token de `Uri.base.fragment` e carregava o snapshot com sucesso.
     - Em seguida, `AppWeb` instanciava o `MaterialApp` utilizando apenas a propriedade `home: GroupDashboardScreen(...)`, sem definir `initialRoute`, `onGenerateInitialRoutes` ou `onGenerateRoute`.
     - No framework do Flutter (`packages/flutter/lib/src/widgets/app.dart:1711`), o `Navigator` da `WidgetsApp` é construído com `reportsRouteUpdateToEngine: true`.
     - Quando `initialRoute` não é explicitamente definida ou quando o gerador de rotas padrão do `Navigator` (`Navigator.defaultGenerateInitialRoutes`) não encontra rotas configuradas para `/g/<token>`, o `Navigator` gera a rota padrão `'/'` (`Navigator.defaultRouteName`).
     - Em `NavigatorState._flushHistory` (`navigator.dart:4571-4576`), ao registrar uma rota nomeada diferente da última anunciada, o Flutter executa:
       ```dart
       SystemNavigator.routeInformationUpdated(uri: Uri.parse(routeName));
       ```
     - O canal de plataforma web do Flutter (`BrowserHistory` / `HashUrlStrategy`) repassa essa URI ao navegador via `window.history.replaceState`, reescrevendo a URL na barra de endereços para `http://localhost:5000/#/` (ou `http://localhost:5000/`).
     - Foi verificado via grep que nenhuma tela ou componente utiliza `pushReplacement` ou `pushNamed`. A perda ocorria estritamente no reporte da rota inicial `'/'` do `Navigator` ao engine do Flutter Web.
     - Consequentemente, ao teclar F5, o navegador recarregava a URL sem o fragmento hash, fazendo `extractTokenFromUrl(Uri.base)` retornar `null` e exibindo a mensagem "Link inválido ou desativado".
  2. **Correção implementada:**
     - Em `lib/main_web.dart`:
       - Definida a rota inicial como `initialRoute: '/g/$token'`.
       - Fornecidos `onGenerateInitialRoutes` e `onGenerateRoute` mapeando `/g/$token` para `GroupDashboardScreen` com `RouteSettings(name: initialRoute)`.
       - Implementado o `_WebTokenRouteObserver` (estendendo `NavigatorObserver`) que monitora `didPush`, `didPop`, `didReplace` e `didRemove`, assegurando via `SystemNavigator.routeInformationUpdated` que a URL do navegador sempre contenha `/g/$token`.
       - Em caso de falha de conexão (`ConnectionErrorScreen`), a rota inicial também preserva `/g/$token` (via `BootstrapWebResult.token`), permitindo que retentativas ou recargas (F5) não percam o token.
     - Em `lib/bootstrap_web.dart`:
       - `BootstrapWebResult` preserva o token em memória.
       - `extractTokenFromUrl` aceita tanto o fragmento `#/g/<token>` quanto a rota interna `/g/<token>` (quando não houver domínio/scheme), mantendo a rejeição a URLs completas sem fragmento (como `https://.../g/<token>`).
     - **Armazenamento:** O token é mantido estritamente em memória e na URL; nenhum dado é gravado em `localStorage`, `sessionStorage` ou `cookies`.

---

### 39. Comportamento das flags do `flutter analyze` no Flutter 3.44.2 e execução no CI — Tarefa T7
- **O que viu (`.github/workflows/deploy-web.yml`):**
  - Na versão 3.44.2 do Flutter (Dart 3.12.2), o comando `flutter analyze` ativa por padrão `--fatal-infos` e `--fatal-warnings` (`defaults to on`).
  - Como o projeto possui 250 avisos de informação de lint pré-existentes (principalmente `curly_braces_in_flow_control_structures` mantidos para não alterar o código original) e 14 warnings legados, a execução crua de `flutter analyze` retorna código de saída `1`, o que faria o passo do GitHub Actions falhar.
  - O projeto possui rigorosamente **0 erros** de compilação/análise (`0 errors`), preservando a regra de ouro das Fases 1 e 2.
- **Ação no workflow:**
  - O passo de análise do workflow foi configurado como `flutter analyze --no-fatal-infos --no-fatal-warnings`. Dessa forma, qualquer erro real de compilação ou tipagem causará a falha imediata da pipeline, enquanto as convenções de estilo e avisos pré-existentes não quebram o deploy automatizado.

---

### 40. Ajustes em `web/manifest.json` para tema neutro e escuro — Tarefa T7
- **O que viu (`web/manifest.json`):**
  - O manifest continha valores gerados pelo template inicial do Flutter: `"name": "app_do_fut"`, `"short_name": "app_do_fut"`, `"description": "A new Flutter project."`, e cores `"background_color": "#0175C2"` e `"theme_color": "#0175C2"` (azul padrão do Flutter).
- **Ajuste mínimo realizado:**
  - `name` e `short_name` alterados para `"Pelada"`, mantendo neutralidade em relação ao nome do grupo (que é dinâmico e obtido via snapshot no app).
  - `description` ajustada para `"Pelada"`.
  - `background_color` e `theme_color` ajustados para `"#121620"`, harmonizando com o fundo escuro da tela de carregamento (`web/index.html`) e o tema visual do aplicativo web, evitando qualquer flash claro durante a inicialização como PWA no celular.
  - A lista de ícones e demais configurações foram preservadas intactas.

---

### 41. Link curto no Cloudflare Pages via `_redirects` com fragmento `#` — Tarefa T7
- **O que viu (`.github/workflows/deploy-web.yml` e `build/web/_redirects`):**
  - A especificação do Cloudflare Pages permite regras de redirecionamento no formato `<origem> <destino> <status>`.
  - No caso do link curto `/fut`, o destino pretendido é `/#/g/<token>`.
  - Como o token fica após o `#` (fragmento do lado do cliente), o Cloudflare Pages repassa o header `Location: /#/g/<token>` com status HTTP `302`.
  - O navegador recebe o cabeçalho de redirecionamento e interpreta a navegação para o fragmento `#/g/<token>`, acionando o roteador web da aplicação.
  - No workflow de deploy, a linha é gerada em tempo de execução via `printf "/fut /#/g/%s 302\n" "$FUT_TOKEN" > build/web/_redirects`, garantindo que o secret `FUT_TOKEN` permaneça estritamente nas variáveis de ambiente do runner e nunca seja impresso na saída padrão (stdout/stderr) dos logs do GitHub Actions.

---

### 42. Ajustes de segurança, supply chain e PWA no workflow e web — Tarefa T7 (Pós-Revisão)
- **O que viu e o que mudou:**
  1. `.github/workflows/deploy-web.yml`:
     - **Fixação por commit SHA (Supply Chain Security):** Fixadas as GitHub Actions por SHA de commit: `actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # v4`, `subosito/flutter-action@1a449444c387b1966244ae4d4f8c696479add0b2 # v2` e `cloudflare/wrangler-action@9acf94ace14e7dc412b076f2c5c20b8ce93c79cd # v3`. Evita riscos de mutação de tags upstream e garante builds auditáveis e reproduzíveis.
     - **Permissões mínimas:** Restringido `permissions` a `contents: read` (removido `deployments: write`, desnecessário para deploy Direct Upload no Cloudflare Pages via Wrangler).
     - **Gatilho e execução restritos à `main`:** Adicionada condição `if: github.ref == 'refs/heads/main'` no job `deploy` e `paths-ignore: ['docs/**', '**.md']` no gatilho de `push`, evitando execuções redundantes ao alterar apenas documentação e garantindo que o deploy ocorra somente na branch principal.
     - **Concorrência serializada:** Ajustado `cancel-in-progress: false` no grupo de concorrência, impedindo que um deploy ativo seja cancelado no meio do upload para o Cloudflare Pages, o que poderia corromper ou deixar inconsistente o estado de publicação.
     - **Desativação de Service Worker:** Incluída a flag `--pwa-strategy=none` no comando `flutter build web --release -t lib/main_web.dart`, desabilitando o service worker gerado pelo Flutter para prevenir problemas de cache persistente e assegurar que novas versões sejam carregadas de imediato pelos navegadores (Safari/iOS em particular).
     - **Versão do Flutter confirmada:** Fixada em `'3.44.2'` com `channel: 'stable'` e `cache: true`, exatamente idêntica à versão utilizada localmente no ambiente de desenvolvimento do projeto.
     - **Remoção de passo redundante:** Removido o passo `Ensure Cloudflare headers and robots`, pois o comando `flutter build web` já copia automaticamente todos os arquivos da pasta `web/` (incluindo `robots.txt` e `_headers`) para o diretório de saída `build/web/`.
  2. `web/manifest.json`:
     - Atualizada a propriedade `"start_url"` de `"."` para `"/fut"`. Como no iPhone a ação "Adicionar à tela de início" grava a URL do manifest/barra de navegação, definir `/fut` garante que o atalho acione a regra de redirecionamento 302 do Cloudflare Pages para o link secreto `/#/g/<token>` mesmo se o token for rotacionado futuramente no secret `FUT_TOKEN`, sem necessidade de reinstalar o atalho.
  3. `web/_headers`:
     - Acrescentado o cabeçalho `X-Robots-Tag: noindex, nofollow` para o padrão `/*`. Reforça no nível de resposta HTTP que mecanismos de busca e rastreadores não devem indexar o site nem seguir links, complementando o `web/robots.txt` e a tag `<meta name="robots">` do `web/index.html`.
  4. `docs/DUVIDAS.md` (item 41):
     - Corrigida a quebra de linha acidental (`\n`) no trecho de documentação do comando `printf` do `_redirects`.



---

### 43. Aba "Peladas" na carta do jogador e tratamento de goleiros — Tarefa feat/player-recent-sessions
- **O que foi feito:** nova aba "Peladas" no bloco "Evolução" de `lib/screens/player_detail.dart` (3 últimas peladas + "Ver mais"), usando o mesmo histórico já filtrado pelo período da carta. Função pura em `lib/utils/player_session_summary.dart` e widget em `lib/widgets/player/player_sessions_list.dart`. Sem escrita e sem rede nova.
- **Goleiros (como a carta já trata):** `calculateGlobalStats` e `_calculateChartData` tratam o goleiro como jogador comum: a partida conta como jogo, entra em V/E/D e os gols/assistências dele somam. A aba segue exatamente isso, para a soma da lista bater com os totais da carta. (O `RankingScreen` usa ranking separado de goleiros; a carta não.)
- **Nome da pelada:** o histórico não traz o título da pelada. Ele é lido de `sessions.getCachedSession` (só cache local, sem rede). Se não houver no cache, a lista mostra "Pelada de dd/MM/aaaa".
- **Partidas pré-temporada:** no caminho legado (SharedPreferences) partidas com `isExactCurrentSeason == false` não entram nos totais da carta; a aba também as ignora.
- **Achado fora do escopo (não alterado):** `_calculateChartData` em `player_detail.dart` sai cedo quando o período filtrado não tem partidas e mantém o gráfico antigo na tela. A aba "Peladas" não sofre disso.


---

### 44. Aba "Início" (dashboard) — site e app
- **Onde aparece:** a aba "Início" é a PRIMEIRA aba do grupo no **site e no app** (por pedido do Enzo, sem restrição a `isReadOnly`). Isso muda a tela do app personal (ganha uma aba nova na frente); o restante das abas segue igual. Somente leitura, sem escrita e sem SharedPreferences.
- **Onde está:** funções puras em `lib/utils/dashboard_highlights.dart`, resultado guardado em `lib/services/dashboard_store.dart` (calculado uma vez por grupo, depois da carga inicial; não recalcula ao trocar de aba) e tela em `lib/screens/web/home_dashboard_screen.dart`. A lógica de soma por jogador foi copiada de `season_stats_screen.dart` (a tela não foi alterada).
- **Definições:**
  - **Destaque calculado ≠ selo manual.** "Destaque do mês" é calculado pelas partidas. "Craque do mês (selo oficial)" é o selo marcado à mão pelo admin (`monthly_highlight`).
  - **Mês = data da pelada** (sessão), em horário local, chave `aaaa-MM`. Pelada de 31/10 à noite fica em outubro. Partida sem pelada ou sem data é ignorada (nunca usa `DateTime.now()` como data da partida).
  - **Ordem:** G+A, depois gols, depois vitórias, depois nome. **Mínimo de 5 partidas** de linha no mês para entrar. Artilheiro ordena por gols e garçom por assistências (desempate vitórias, nome).
  - Gol contra não conta; assistência só em evento de gol; goleiros ficam de fora (partida como goleiro não conta como jogo).
  - **Última pelada:** a mais recente com status finalizada e ao menos uma partida. Maior goleada = maior diferença de gols (desempate: mais gols no total).
- **O que `monthly_highlight` guarda de fato:** é só um booleano na tabela `players` (coluna `monthly_highlight`), ou seja, **só quem é o portador atual**; não há mês nem data junto. Quem liga/desliga é o admin (`setMonthlyHighlight`). O número de estrelas vem de `monthly_star_count`/`craque_mes_count`. O snapshot do elenco já traz o campo (`GroupBootstrap.playerSnapshotMap` → `monthly_highlight`), então a aba não precisa de chamada nova de rede. Por isso o cartão "Craque do mês" não diz de qual mês é o selo.
- **Observação:** `GroupBootstrap.prefetch` ainda usa `compute()` quando há histórico (já era assim; no web roda inline). A aba Início não usa `compute()`.

---

### 45. Melhorias no Dashboard e Reformulação da Tela de Estatísticas da Temporada — Tarefa E1c
- **O que foi feito:**
  1. **Dashboard (`lib/screens/web/home_dashboard_screen.dart`):**
     - Saudação personalizada no topo: `"Bem-vindo ao $groupTitle, $_myPlayerName!"` no app mobile quando o perfil do usuário logado é identificado via `AppServices.instance.members.getMyMembership`. No site (web) ou para visitante/anônimo, exibe `"Bem-vindo ao $groupTitle!"`.
     - Hero card com gradiente escuro refinado e chips de resumo rápido para a data da última pelada e jogador #1 do mês.
     - Ícones dos jogadores atualizados para usar bordas de tier baseadas no Overall (`showTierBorder: true`).
     - Badges de tier integrados nos cartões de Artilheiros e Garçons do mês.
  2. **Tela de Estatísticas (`lib/screens/season_stats_screen.dart`):**
     - **Remoção do cabeçalho duplicado:** A tela continha uma `AppBar` interna redundante com a do `GroupDashboardScreen`, gerando duas setas de voltar sobrepostas. A `AppBar` interna foi removida da tela e substituída por um título limpo no corpo com botão de recarregar e `RefreshIndicator` nativo.
     - **Rankings no topo:** A classificação geral foi promovida para a primeira posição logo abaixo dos seletores de período da temporada.
     - **Padrão do ranking de pelada:**
       - Pódio Top 3 com pedestais proporcionais (2º, 1º e 3º), medalhas de ouro/prata/bronze, avatares com borda de tier (`showTierBorder: true`), estrelas cosméticas (`StarsBadge`), `GoalsAssistsText`, resumo de cartões (`🟨/🟥`), Hat-Tricks (`🎩 HT`), Nota Média (`RatingPill`), partidas e W/D/L (`WdlText`).
       - Top 4 a 8 exibido em cartões com layout e métricas idênticas às do ranking da pelada.
       - Filtro de ordenação interativo (G+A, Nota Média, Gols, Assistências, Vitórias, Partidas, Cartões, Hat Tricks) e alternância crescente/decrescente.
       - Alternador de abas entre Linha e Goleiros (com Clean Sheets, vitórias e média de gols sofridos).
       - Modal de tabela completa ("Ver todos"): substituídas as colunas de "Rating" e "Forma" por **"Nota Média"** (com `RatingPill`), e incluídas as colunas de **Cartões** (com detalhe de amarelos/vermelhos) e **Hat Tricks**.
     - **Reposicionamento dos quadros e evolução:** O gráfico de evolução (`EvolutionChartCard`) e os quadros de gols contra, nota média, taxa de vitórias e duplas dinâmicas (`_buildBoards()`) foram movidos para baixo do ranking geral, seguidos pelos pódios por categoria.
  3. **Componente de Avatar (`lib/widgets/shared/ranking_player_bits.dart`):**
     - Adicionado o parâmetro `showTierBorder: bool = false` em `RankAvatar`, calculando o overall via `playerOverallOf(player)` e aplicando as cores e espessuras de borda de acordo com o tier (`overallColor`): Lendária ($\ge 85$), Platina ($80-84$) e Ouro ($< 80$).

---

### 46. Estilos de Avatar (Fundo vs Auréola), Atualizações Recentes do Grupo e Notificações — Tarefa E1d
- **O que foi feito:**
  1. **Personalização do estilo visual de rating nos avatares:**
     - Criado `AvatarStyleManager` (`lib/services/avatar_style_manager.dart`) com suporte a três estilos: `off` (desligado, fundo neutro), `halo` (auréola/borda luminosa) e `background` (círculo preenchido com gradiente do tier).
     - Configuração por tela (`ranking`, `dashboard`, `stats`, `match`) e presets na tela de configurações (`SettingsScreen`).
     - Integração reativa em `RankAvatar` (`ranking_player_bits.dart`), `_SmallChip` (`fifa_card.dart`) e `SeasonStatsScreen`.
  2. **Seção de atualizações recentes no dashboard:**
     - Criada a função pura `computeGroupMilestones` (`lib/utils/group_milestones_calculator.dart`) acumulando jogos, gols, assistências, vitórias, hat-tricks e clean sheets cronologicamente e identificando limites atingidos.
     - Ordenação do mais recente para o menos recente.
     - Card de atualizações adicionado em `HomeDashboardScreen` com abas para alternar entre atualizações do grupo e notificações pessoais.
  3. **Central de notificações no app móvel:**
     - Botão de sino na AppBar de `GroupDashboardScreen` exclusivo do app móvel com usuário autenticado (`!kIsWeb && hasAuth && _myPlayerId != null`).
     - Modal `NotificationsSheet` com lista personalizada ("Você alcançou ...") e marcação automática como lida em `SharedPreferences` (`last_seen_notif_${groupId}_${playerId}`).
  4. **Testes unitários e de widgets:**
     - 12 novos testes adicionados (`group_milestones_calculator_test.dart`, `avatar_style_manager_test.dart`, `notifications_sheet_test.dart`), totalizando 320 testes passando na suíte.

---

### 47. Diagnóstico do AG de 15/11/2026 e verificação do Claude Code (tarefa C4)
- **O que é:** o AG leu os docs, rodou `flutter analyze` e `flutter test` e olhou trechos do código; o Claude Code verificou em sessão nova, somente leitura. Tabela completa em `docs/DIAGNOSTICO_AG_2026-11-15.md` (A1 a A9, com C1 a C5).
- **Números conferidos:** suíte com 322 testes passando; `flutter analyze` com 263 itens (14 warnings, o resto `info`; nenhum erro); 16 arquivos importam `supabase_flutter`, todos em `lib/data/supabase/`.

### 48. Histórico: quem pode alterar, e a senha `"0101"` — C3
- **O que viu (código de 15/11):** `history_screen.dart` esconde a lixeira "Limpar tudo" (linha 260-262), o lápis (326-328) e o toque longo (314) só com `isReadOnly`, **sem checar admin**; o lápis pede a senha fixa `"0101"` (linha 213). O menu ⋮ do grupo (`main_personal.dart:834-860`) também só checa `isReadOnly`, mas `updateGroup`/`deleteGroup` exigem admin (`groups_repository.dart:320, 349`): o botão aparece e o banco/o app recusa.
- **Decisão do Enzo:** todos veem a lista de partidas; só o admin altera; mesmo o admin digita senha. A senha no app é atrito contra clique acidental, não segurança; a proteção real é o RLS exigir admin. Menu ⋮ do grupo só para admin.
- **Aberto:** (C3c) como guardar a senha sem deixá-la literal num repositório público; (C3b) o RLS real de `matches`/`sessions`, a conferir com `pg_policies` (o Enzo roda o SQL que sair da investigação). Tarefas: investigação, C3a, C3b, C3c em `docs/C-TASK.md`.

### 49. Preview "Entra:" do diálogo de fim de partida sugere quem está saindo — C1
- **O que viu:** `_calculateEnteringPlayers` (`match_screen.dart:3682-3702`) só pula quem fica em campo (`stayingIds` = times menos quem sai) e quem desistiu, então os próprios jogadores que saem aparecem em "Entra:". O fluxo real (`_processMatchExit`, ~4119-4180) está certo e não muda.
- **A verificar:** o mesmo defeito em `enteringForSplit` (`match_screen.dart:3611-3614`), que filtra só os vencedores.
- **Regra:** a tarefa mexe no `match_screen`: exige teste de modo avião (ARCHITECTURE §8, item 9).

### 50. Nota do jogador: história inteira em todas as telas — C2 (feita)
- **O que era:** Elenco (`players_screen.dart:108-132`), comparação (`player_comparison_screen.dart:94-95`) e snapshot (`group_bootstrap.dart:193`) usavam todas as partidas; a carta (`player_detail.dart`) usava o período escolhido.
- **Decisão do Enzo e estado:** história inteira. Branch `fix/rating-all-history`, **já mesclada na `main`** (commits `cab6d49`, `d146233`, merge `027fb03`, 15/11/2026; a branch não existe mais, nem local nem remota). Gols, jogos e posição continuam respeitando o filtro de período. `ranking_screen.dart` (ranking da pelada) e `season_stats_screen.dart` (média do período) são legítimos e não mudam.

### 51. `F2_T6_share_link.sql` fora do repositório e pasta `docs/sql/` inexistente — C5
- Os docs da Fase 2 citavam `docs/sql/F2_T6_share_link.sql` e `docs/sql/S1a_players_select_rls.sql`, além do roteiro de testes (roteiro removido em 27/12). Só existe `docs/S1_players_select_rls.sql`. O arquivo `F2_T6_share_link.sql` existe só na máquina do Enzo. C5: o Enzo fornece o arquivo; entra em `docs/sql/` **sem nenhum token dentro**.

### 52. Fatiar `match_screen.dart` e `player_detail.dart` (backlog)
- Mais de 4.300 linhas cada (ver `wc -l`). Candidato a tarefa própria; qualquer mudança no `match_screen` exige teste de modo avião.

### 53. Avisos do `flutter analyze`
- Em 15/11/2026: 263 itens, dos quais **14 são `warning`** e o resto `info` (inclui `tool/`). O BACKLOG antigo falava em "24 avisos (268 itens)"; vale o número novo. Limpeza no backlog (DUVIDAS #39 explica o comportamento das flags no CI).


### 54. S1b: o que ficou de fora e o que conferir (feita em 03/12/2026, branch `fix/ghost-player-insert`)
- **Jogador órfão:** se o insert em `group_members` falhar depois do insert em `players`, o jogador fica no banco com `creator_id` nulo, sem grupo (invisível). Isso já era assim antes; **não foi criado "desfazer"** (a tarefa manda só registrar).
- **Plano B do elenco (`getPlayersByGroup`):** só mudou o ramo "consulta ok, mas elenco vazio" → agora devolve `[]`. O ramo de erro/rede **sem cache** continua caindo no `select()` sem filtro (como antes, para não mexer no comportamento offline). Com a policy nova (S1a) esse `select()` só devolveria os jogadores visíveis; avaliar se vale trocar por `[]` também.
- **Teste que NÃO foi possível:** o cliente Supabase não é simulável nos testes atuais, então o ramo "elenco vazio → `[]` sem consulta sem filtro" e o "erro com cache" só estão cobertos por leitura do código e pelo teste manual. A ordem do `createGhostPlayer` está testada pela função pura `createGhostPlayerFlow`.
- **Outros `.insert(...).select(...)` com `players` (grep em `lib/`):** `createPlayerWithUser` (`players_repository.dart`, grava `creator_id = userId`, fica legível, não muda) e `group_members_repository.dart:93` (conferir à mão na S1a se embute `players`). Nada além disso envolve a tabela `players`.

### 55. S1a: a v2 do SQL quebrou toda escrita em `players` (aplicada e desfeita em 14/12/2026)
- **O que aconteceu:** a v2 trocou só a `players_select`. Leituras funcionaram (Enzo viu 73 de 82, estranho 0, visitante 0, ranking sem perda de tempo), mas no app "criar jogador" deu `infinite recursion detected in policy for relation "players"` (42P17). Isso derruba qualquer escrita em `players` (criar, renomear, ícone, efeitos). Foi desfeito no mesmo dia com o bloco DESFAZER.
- **Causa:** o Postgres, ao expandir uma policy de `players` que tem subconsulta, marca `players` como "em expansão". A `players_select` nova tem subconsulta; as policies antigas de INSERT/UPDATE/DELETE leem `players` em subconsulta, então passam a "citar a si mesmas" e o Postgres aborta (mesmo sem recursão real). A policy antiga de leitura não tinha subconsulta, por isso nunca apareceu.
- **Correção (v3):** as 4 policies de escrita que liam `players` passam a usar funções `SECURITY DEFINER` com a mesma regra (`players_insert`, `players_update`, `players_delete`, `members_can_update_icon_and_sound`). Testado num Postgres local (imagem do Supabase + estrutura do backup): 18 testes de escrita/leitura/aprovação iguais à policy antiga, exceto as contagens de leitura, que é o objetivo da S1.
- **Lição:** nunca aplicar mudança de RLS direto em produção; testar antes num Postgres local com a estrutura do backup (`supabase db dump`) e rodar escritas, não só leituras.
- **Resolvido em 14/12/2026:** a v3 foi aplicada e o Enzo testou no celular (tudo certo). Os números do `teste123` (590 partidas e 1768 gols, contra 630 e 1920 do site) voltaram a bater depois; não se viu causa ligada à S1. A lentidão ao abrir pelada no celular **já existia sem a S1** (o site é rápido): ver #56.

### 56. Abrir uma pelada no celular é lento (site é rápido; não é da S1)
- **Visto em 14/12/2026 (Enzo):** no celular abrir uma pelada antiga demora; no site (que lê tudo numa só chamada, `get_group_snapshot`) é rápido. Continua lento com a policy antiga de `players` (S1 desfeita), então a causa é anterior.
- **Pistas (não investigadas):** `matches_repository.dart` busca `match_lineups(*, players(*))` e `match_events(*)` por partida, e as policies de `match_lineups`/`match_events`/`matches` chamam funções de grupo por linha (`is_group_member`/`is_group_admin`); no teste local a leitura do grupo inteiro levou ~0,5 s com ou sem a S1. Também pode ser tempo de parse no aparelho.
- **Quando:** pode importar para a versão offline (as telas de pelada lerão do cache local). Não resolver agora; medir no aparelho antes de mexer.

---

### 57. Escolhas de tipos SQLite e `sort_order` em `custom_badges` — Tarefa T8 (Fase 3)
- **Contexto:** Ao espelhar o schema do Supabase no SQLite local via `drift` (`lib/data/local/tables.dart` e `lib/data/local/app_database.dart`, `schemaVersion = 1`), tipos específicos de PostgreSQL não existem nativamente em SQLite.
- **Decisões técnicas aplicadas:**
  1. **UUIDs, timestamps (`timestamptz`) e datas (`date`)** são armazenados como `TEXT` (datas/timestamps em formato ISO-8601), preservando compatibilidade direta com os models Dart e evitando perda de fuso/formato.
  2. **Colunas `jsonb` (`players.advanced_stats` e `players.manual_badges`)** são armazenadas como `TEXT` contendo a string JSON serializada (ou `NULL`).
  3. **FKs para `auth.users`** (como `groups.creator_id` e `players.creator_id`) foram relaxadas no SQLite por não existir tabela `auth.users` no app público offline.
  4. **Tabela `custom_badges` (somente local):** além dos campos equivalentes ao formato salvo em `SharedPreferences` (`id`, `group_id`, `title`, `desc`, `icon`, `created_at`), foi incluída a coluna `sort_order` (`INTEGER NOT NULL DEFAULT 0`) para preservar a ordem exata da lista de insígnias personalizadas do grupo.
  5. **Tabelas omitidas:** `rating_history` e `group_action_logs` não foram criadas no SQLite v1, conforme definido em `ARCHITECTURE.md` §§ 4.1, 4.2 e 6.

### 58. `stats_calculator.dart:297` ignora goleiro se o mesmo id também estiver na linha (achado R1/R2)
- *(Renumerado de #57 na `main` ao mesclar com `feat/fase3-app-publico`, onde #57 já estava em uso.)*
- **O que viu:** em `lib/utils/stats_calculator.dart:340-349`, `calculateStats` processa `match['players']['red']` e `['white']` (`isGk: false`) antes de `gk_red` e `gk_white` (`isGk: true`). Como `processPlayer` (linha 297) usa `if (playerId.isEmpty || processed.contains(playerId)) return;`, se o mesmo `playerId` aparecer tanto na linha quanto no gol na mesma partida, ele é contado apenas como jogador de linha (`games += 1`, `gk_games` não sobe).
- **Ação:** nenhuma alteração em `stats_calculator.dart` (regra de não mexer nas fórmulas dos calculators). Com R2 bloqueando goleiro ativo na linha, o app não produz mais esse cenário.

## Maior goleada no dashboard (26/12/2026, fix/final-polish)
No teste manual de 26/12 o card "Última pelada" (`lib/screens/web/home_dashboard_screen.dart`) mostrou a maior goleada de um jeito que o Enzo estranhou. Hipótese: o placar saía sempre na ordem vermelho x branco ("Branco 0 x 3"). Passou a sair vencedor x perdedor. O critério de escolha não mudou: maior diferença e, no empate, a partida com mais gols (4x1 ganha de 3x0). Falta conferir os placares reais da pelada de teste.

## Card "Última pelada" não mostra a pelada mais recente (26/12/2026, teste da 1.2.0+4)
`lastSessionSummary` (`lib/utils/dashboard_highlights.dart`) só considera peladas com status `finalizada`. Toda pelada nova nasce `em_andamento` (`lib/widgets/session/session_form_sheet.dart`), editar mantém o status e `finalizeSession` (`lib/data/supabase/sessions_repository.dart`) não é chamado em lugar nenhum. Causa achada por leitura do código, não conferida nos dados. Já existia antes da `fix/final-polish`. Corrigido na `fix/last-session-card`: o card passou a considerar a pelada mais recente com partidas, sem olhar o status (o status salvo não muda).

## Aba Campo quebrava no resumo aberto pela "Última pelada" (26/12/2026, teste da 1.2.0+5)
O card abria o `TournamentDashboardScreen` com `totalPlayers: 0` (desde `b2ea3fa`), e a `match_screen` divide pelo número de jogadores por time (`IntegerDivisionByZeroException`). Passou a enviar o `playerCount` da pelada. Só ficou visível quando o card passou a abrir peladas em andamento.
