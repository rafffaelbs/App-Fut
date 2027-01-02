# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Sem número] - 2027-01-02

Novo nome **Peladex PRO** no app pessoal, 4 cores novas, 3 estilos novos e uniformes "Com camisa".

### Added
- **4 cores novas de tema:** Preto e branco, Petróleo, Dourado e Laranja (apps e site).
- **3 estilos novos de tema:** Figurinha, Jornal e Vidro — total de 98 combinações (7 estilos × 7 cores × claro/escuro).
- **Uniforme "Com camisa":** opção de uniforme com camisa para os times nos apps.
- **Uniforme do grupo (Peladex PRO):** o administrador pode salvar o uniforme padrão do grupo.

### Changed
- **Novo nome no app pessoal:** o aplicativo pessoal passa a se chamar **Peladex PRO** (mantendo `applicationId`, assinatura e dados locais para atualização por cima sem perda). O app público offline continua se chamando **Peladex**.

---

## [1.4.0] - 2027-01-01

App `1.4.0+17`. Login com Google, migração de contas existentes, telas novas de entrada e votação de notas no app e no site.

### Added
- **Login com Google e migração (app pessoal):** entrar/criar conta com Google (`signInWithOAuth`), deep link `io.github.enzzodani.appdofut://login-callback` restrito ao flavor `personal` (`flutter_deeplinking_enabled=false`), aviso "Conectar com o Google" na tela inicial (Conectar / Mais tarde 7 dias / Não exibir mais), item fixo em Configurações (`linkIdentity`) e escuta de retorno/erros pelo stream `onAuthStateChange`.
- **Telas de entrada redesenhadas:** login e cadastro separados em abas, completar o nome com aviso de conta existente, sem grupo (entrar com código ou criar grupo), entrar com código e tela fixa "Aguardando aprovação" com Atualizar e Sair (limpando o pedido salvo ao sair).
- **Votação de notas (app pessoal e site):** cartão na tela inicial quando aberta e elegível, tela Votar (um jogador por vez, 6 notas de 0 a 100, observação até 500 caracteres, pular, editar/apagar até fechar, resiliência offline) e tela "Gerenciar votação" em Configurações para o responsável (abrir, acompanhar andamento sem notas, fechar e baixar um `.csv` UTF-8 com BOM por votante com paginação `.range()`).
- **Site:** botão "Entrar" no topo preservando a tela inicial somente leitura e a retrospectiva aberta sem login, login com Google/e-mail com restauração automática de `#/g/<token>`, entrada com código / aguardando aprovação e votação para membros logados.

### Fixed
- App pessoal: botão Voltar do Android após tocar num grupo da lista agora retorna para a lista de grupos.
- Pagamento da pelada: colar uma lista com nova chave Pix reseta "Tipo da chave Pix" para "Automático".
- Histórico: "Limpar histórico" agora aguarda o `MatchOutboxDeletionGuard` antes de apagar cada partida.

---

## [1.3.0] - 2027-01-01

App `1.3.0+16`. Tudo o que mudou no app pessoal e no site desde a release `v3.2.0` (inclui as entradas "Sem número" e `1.2.0` logo abaixo).

### Added
- **Retrospectiva do ano**, do grupo e de cada jogador, com slide final "Resumo do ano" e imagens no formato stories, no app e no site. No app, o membro vê a própria e a do grupo, e o admin vê todas.
- **Partida:** troca entre os times em um toque (com Desfazer), troca em um passo, completar time, jogador coringa, modo placar, tela sempre ligada e colar a lista do WhatsApp.
- **Pelada:** pagamento com Pix Copia e Cola, resumo para o WhatsApp, cartão para stories, opção de evitar duplas repetidas e apagar uma partida só.
- **Grupo:** abre direto no último grupo, "Fila de agora", foto própria do jogador, aviso de conflito entre admins, registro de ações e importação de notas por `.csv`.
- **Visual:** 24 temas e telas padronizadas.
- **Site:** "Fila de agora", temas, tela "Novidades" e retrospectiva sem login.

### Changed
- Novo histórico com edição, fila equilibrada e uniformes.
- Pelada e jogadores podem ser criados sem internet; as telas principais abrem mais rápido.

---

## [Sem número] - 2027-01-01

Versão do app mantida em `1.2.0+15`.

### Added
- **SH7 (pessoal):** Registro de ações administrativas (`group_action_logs`) e tela "Registro de ações" com filtros por admin/tipo e paginação de 50 em 50.
- **SH6 (pessoal):** Controle de anotador único por pelada (`sessions.live_extras.editor`), detecção de partidas repetidas (`group_conflicts`), tela "Revisar conflitos" (pendentes, resolvidos e possíveis repetidos) e proteção contra edição simultânea.
- **T-B5b (pessoal):** Descarte seguro de partidas com erro permanente na fila, apagando no servidor apenas se a partida estiver incompleta.
- **SH3 (pessoal e Peladex):** Foto própria do jogador com recorte quadrado (512×512 PNG até 512 KB), widget unificado `PlayerImage`, armazenamento em nuvem (`player-photos`, limite de 50 por grupo) e tabela local `player_photos` no Peladex (drift `schemaVersion = 3`).
- **SH4 (pessoal e Peladex):** Boas-vindas com escolha de tema no primeiro uso (`welcome_seen_v1`), cartão do jogador compartilhável como imagem (`PlayerDetailScreen`), animações leves respeitando `disableAnimations`, acessibilidade 48dp/130% e Novidades atualizadas.

---

## [Sem número] - 2026-12-31

Versão do app ainda em `1.2.0+15`. A lista em português para quem joga está na
tela "Novidades" (`lib/constants/news_data.dart`).

### Added
- 24 temas (4 estilos × 3 cores × claro/escuro) nos apps e no site.
- Completar time com quem acabou de sair, jogador coringa e troca de jogador em um passo.
- "Fila de agora" (app pessoal e site) e registro de trocas e coringas no histórico.
- Tela "Novidades" nos apps e no site.
- App pessoal: ícone de paleta para quem não é administrador escolher o tema.

### Changed
- Componentes visuais padronizados (`lib/widgets/shared/app_*.dart`).
- Cache primeiro nas telas principais do app pessoal.

### Technical
- Supabase: colunas aditivas `matches.extras` e `sessions.live_extras`; drift `schemaVersion = 2` no Peladex.

---

## [1.2.0] - 2026-11-15 a 2026-12-30

Numeração do `pubspec.yaml` (`1.2.0+3` a `1.2.0+15`). Inclui o que foi publicado como "3.1.0" (abaixo).

### Added
- Site somente leitura por link.
- Peladex, app público sem internet e sem conta, com backup `.db`.
- Aba Início, avisos pessoais, novo histórico com edição, fila equilibrada e uniformes.
- Pelada e jogadores criados sem internet no app pessoal.

### Changed
- Dados do app pessoal no Supabase, atrás de interfaces (`lib/domain/`).

---

## [3.1.0] - 2026-11-20

### Added
- **Estatísticas de Times & Parcerias:** Nova aba em `SeasonStatsScreen` com rankings de times mais vitoriosos, mais goleadores, mais sólidos defensivamente e maior saldo de gols, com filtros de duplas a 5+.
- **Validador Tático no Campo:** Widget `TeamPitchValidator` que simula combinações de 2 a 11 jogadores, exibindo retrospecto em tempo real e histórico de confrontos.
- **Suporte a Cards FIFA e Chips:** Opção configurável em `SettingsScreen` e botão de alternância rápida no campinho para exibir cartas estilo FIFA ou chips com foto do atleta.
- **Melhor Time da Pelada:** Nova aba em `RankingScreen` com mini campo tático e estatísticas da equipe campeã da sessão.
- **Top Rivalidades e Troféus da Resenha:** Mapeamento de duelos diretos e troféus cômicos ("Inimigo do Gol", "Pé Torto" e "Açougueiro") na temporada.
- **Formações Táticas Padrão:** Presets táticos expandidos de 4x4 a 11x11 e nova tela `ManageFormationsScreen` com persistência via `FormationManager`.
- **Confirmação do administrador** nas ações destrutivas (limpar histórico, editar partida, editar/excluir grupo, excluir pelada): autenticação do aparelho (digital, PIN ou padrão) ou senha do app (hash SHA-256 com sal; bloqueio de 30 s após 5 erros). Escolha nas Configurações, por aparelho.
- "Esqueci a senha": redefine só depois de autenticar pelo aparelho.

### Fixed
- **Cálculo de Gols da Virada:** Correção em `findSpecialGoals` para detectar viradas reais após desvantagem no placar (`whiteEverLed` / `redEverLed`).
- **Renderização de Avatares:** Correção no carregamento de fotos para suportar assets locais (`assets/icons/...`) e imagens remotas com fallback para iniciais.

### Changed
- Ações de edição do histórico e o menu ⋮ do grupo só aparecem para o admin (C3a).
- Nota do jogador considera a história inteira (C2).

### Removed
- A senha fixa "0101" do histórico.

### Technical
- Novos pacotes: `local_auth` e `crypto`; `MainActivity` agora é `FlutterFragmentActivity`; permissão `USE_BIOMETRIC`; `NSFaceIDUsageDescription` no iOS.
- 3 novas chaves de SharedPreferences: `admin_gate_mode`, `admin_gate_pass_hash`, `admin_gate_pass_salt`.

---

## [1.1.0] - 2026-05-01

### Added

#### Authentication & Security
- **Firebase Authentication** — secure your data with a personal email/password login
- Persistent session management to keep you logged in across app restarts

#### Season Management
- **Season Intervals** — define custom seasons (e.g. "Summer 2026") to organize match history
- Filter all statistics and rankings by specific seasons, the current month, or all-time history

#### Advanced Statistics & Visuals
- **Interactive Podiums** — high-fidelity visual cards for the Top 3 players in Ratings, Goals, Assists, and G+A
- **Evolution Charts** — line charts visualizing player performance trends and group technical quality over time
- **Player Comparison** — head-to-head comparison tool to settle stats debates between any two players
- **Achievement Badges** — automated badges (e.g., "King of Wins") and manual honorary badges for players

#### Sharing & Export
- **Ranking Snapshots** — export the statistics leaderboard as a high-quality image to share on WhatsApp or social media
- Improved JSON backup stability

#### Dynamic Rating System 2.0
- Refined rating algorithm including bonuses for win streaks and defensive performance
- Penalties for yellow/red cards and own goals integrated into the final "Nota"

#### UI & UX
- Full Material 3 design implementation with premium dark theme aesthetics
- Expanded player icon library with more diverse avatar options
- Smooth micro-animations and transitions between screens

---

## [1.0.0] - 2026-04-27

### Added

#### Group Management
- Create, edit, and delete football groups (e.g. "Futebol de Quinta")
- Each group maintains its own independent roster, sessions, and statistics
- Groups persist locally across app restarts via `shared_preferences`

#### Sessions (Peladas)
- Create match sessions with a custom name, date picker, players-per-team count, and duration
- Sessions are sorted newest-first and display live/finished status with a visual indicator
- Edit or delete existing sessions at any time

#### Live Match Screen
- **Arrival Queue** — add players as they show up and drag to reorder the priority list
- **Random Team Draw** — auto-shuffle the arrival queue into two balanced teams
- **Live Scoreboard** — real-time score counter with a match timer and overtime detection
- **Goal & Assist Logging** — record goal scorers and assist providers with timestamps
- **Goal Scorers Panel** — live display of who scored for each team below the scoreboard
- **Own Goal support** — log own goals correctly attributed to the opposing team
- **Goalkeeper Rotation** — swap in a goalkeeper from the waiting list mid-match
- **Next Teams tab** — preview which players are queued for the next match
- Audio whistle sound effect on match start and when overtime is reached
- Full match state persistence (timer, score, teams, events) across screen changes

#### Player Management
- Full player roster per group with custom avatar icons and star ratings (1–5)
- Add, edit, and remove players from the group roster
- Player icons chosen from a built-in set of football player avatars

#### Player Detail & Advanced Analytics
- Individual player profile with all-time stats: Goals, Assists, G+A, Wins, Draws, Losses, Games
- Win/draw/loss ratio visualised as a colour bar
- Historical ranking position within the group
- **Advanced stats section:**
  - Hat-tricks (3+ goals in a single match)
  - Favourite assist partner (who they most set up)
  - Favourite assister (who most sets them up)
  - Most played with teammate
  - Most wins / most losses with a teammate
  - Biggest rival (most losses against)
  - Most dominated opponent (most wins against)
  - Most balanced rival (most draws against)
- Edit player name directly from the detail screen

#### Rankings
- Per-session ranking screen with sortable columns: G+A, Goals, Assists, Wins, Draws, Losses, Games
- Performance score ("Nota") calculated from match results and goal contributions
- Group-wide all-time leaderboard with month filter (view any specific month's standings)
- Medal icons (🥇🥈🥉) for the top 3 players
- Tap a player row to navigate directly to their detail screen

#### Data Sync & Backup
- **Cloud Sync** via Firebase Firestore — back up and restore all data across devices using a personal sync code
- **Export** — save the full local database as a structured JSON file
- **Import** — restore data from a previously exported JSON file via the file picker

#### App Infrastructure
- Dark-themed Material 3 UI with a consistent blue colour palette
- Firebase Core initialisation on app launch
- MIT License
