# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

- **Organizador da pelada (admin):** pessoa que gerencia o grupo de futebol amador semanal, registra chegada dos jogadores, sorteia times, controla placar, cronômetro, trocas e fila na beira da quadra — muitas vezes com uma mão só, sob pressão de tempo e com internet instável ou ausente.
- **Jogador participante:** acompanha sua carta (OVR e atributos), ranking da pelada e da temporada, histórico de partidas, estatísticas individuais e comparação com colegas.
- **Visitante somente leitura (site web):** amigos (especialmente em iPhone) que acessam o link secreto do grupo para ver o painel, rankings, estatísticas e cartas sem login nem edição.

## Product Purpose

Organizar peladas de futebol amador de ponta a ponta — da ordem de chegada e sorteio de times até o registro ao vivo de gols, assistências, substituições, coringas, histórico de partidas e estatísticas acumuladas por temporada — sem perder dados quando a internet cai na quadra.

Sucesso significa que o organizador consegue tocar a pelada inteira em ritmo de jogo (toques rápidos, sem travar, sem perder a partida em andamento) e que o grupo confia nos números de ranking, notas e histórico.

## Positioning

Um único código Flutter gera três variantes coesas a partir do mesmo motor de regras e estatísticas:
- **Peladex PRO (personal):** online com Supabase, multiusuário, cosméticos, sons de gol e proteção offline em 4 camadas (estado local da partida, fila de envio `CombinedOutbox`, cache primeiro e snapshot do elenco).
- **Peladex (public):** 100% offline em SQLite local (drift), sem login nem internet, com backup/restauração em arquivo `.db`.
- **Site somente leitura (web_readonly):** acesso por link secreto com token via RPC única (`get_group_snapshot`), sem tela de partida ao vivo.

## Operating Context

- **Beira de quadra / campo:** iluminação forte (sol) ou noturna, uso com uma mão, interrupções frequentes (chamar próximo time, atender celular, bloquear tela), conexão 4G instável ou modo avião.
- **Pós-jogo / semana:** jogadores conferem ranking, cartas estilo FIFA, comparações e histórico em casa pelo celular ou navegador.
- **Comunicação:** todo o produto é em português do Brasil, com linguagem simples, direta e de futebol amador ("pelada", "próximos", "coringa", "súmula", "goleiro").

## Capabilities and Constraints

- **Funcionalidades confirmadas:** gestão de grupos e temporadas, sessões/peladas, ordem de chegada, sorteio e fila equilibrada (`QueueBalancer`), modo coringa ("café com leite"), partida ao vivo com cronômetro/gols/assistências/cartões/substituição em 1 passo, histórico de partidas e edição protegida por admin, ranking por pelada e temporada, estatísticas de jogadores e times, carta do jogador (OVR + 6 atributos `RIT/FIN/PAS/DRI/DEF/FIS` + evolução + insígnias), comparação entre jogadores, backup `.db` (Peladex), link compartilhável somente leitura (personal) e personalização de tema (7 estilos × 7 cores × claro/escuro = 98 combinações).
- **Restrições técnicas duráveis:**
  - 100% das fontes empacotadas localmente (`assets/fonts/`); nenhum download de fonte em runtime.
  - Fórmulas de `lib/utils/*_calculator.dart` são invariantes.
  - Isolamento do Supabase restrito a `lib/data/supabase/` e `lib/bootstrap_personal.dart`.
  - Chaves de `SharedPreferences` existentes e proteção offline não podem ser quebradas.
  - Cores com significado esportivo/semântico (verde sucesso, amarelo alerta, vermelho erro/cartão, azul informação, faixas da pílula de nota) são fixas em qualquer tema.
  - `match_screen` não existe na variante `web_readonly`.
- **Decisões em aberto:** migração futura de cosméticos e sons de gol para o Peladex; desligamento da tabela legada `sync_data`; revisão de telas de Configurações (propostas C1–C6 aguardando aprovação).

## Brand Commitments

- **Nomes:** "Peladex PRO" (personal, grupo real "Fut do INF") e "Peladex" (app público offline).
- **Tom de voz:** direto, informal sem exagero, focado no vocabulário da pelada brasileira, sem jargão técnico voltado ao usuário final.
- **Ativos existentes:** ícones de jogadores (`assets/players_icons/`), insígnias (`assets/badges/`), padrões de carta (`assets/card_patterns/`), áudios de gol (`assets/audio/`), fontes locais OFL (`assets/fonts/`).
- **Suposição registrada (execução sem entrevista interativa):** foco principal de design em uso móvel Android (390×844dp de referência), priorizando legibilidade sob sol e em ambiente noturno, e clareza operacional na beira da quadra.

## Evidence on Hand

- Grupo real em produção: "Fut do INF" (71 jogadores ativos, histórico real de peladas e temporadas).
- Especificação visual dos 4 estilos em `docs/design/TOKENS.md`, `docs/design/estilos.html` e `docs/design/*.dc.html`.
- Implementação de tokens e componentes compartilhados em `lib/theme/app_theme_tokens.dart`, `lib/theme/app_theme.dart` e `lib/widgets/shared/app_*.dart`.
- **Ausências a não fabricar:** não existem métricas de analytics de uso em produção nem testes de usabilidade formais gravados; qualquer avaliação vem do código e das telas renderizadas com dados fictícios.

## Product Principles

1. **Ritmo de jogo em primeiro lugar:** ações da beira da quadra (marcar gol, trocar jogador, iniciar/encerrar partida, ver quem entra) devem exigir o mínimo de toques e nunca bloquear o jogo.
2. **Offline sem susto:** a pelada não para quando o sinal cai; o estado salvo localmente e o cache visível preservam a confiança do organizador.
3. **Números confiáveis e legíveis de relance:** placares, cronômetro, notas, OVR e posições devem ter hierarquia clara e algarismos tabulares que não "pulam".
4. **Personalização sem perder estrutura:** os 7 estilos, 7 cores e 2 modos mudam a atmosfera visual mantendo sempre o mesmo layout, ordem de informações e cores semânticas fixas.
5. **Proteção proporcional ao risco:** ações rápidas de jogo fluem sem atrito; ações destrutivas ou administrativas exigem permissão e confirmação clara.

## Accessibility & Inclusion

- Contraste mínimo WCAG AA (4.5:1 para texto normal, >= 5.4:1 nas cores primárias sobre branco) em modo claro e modo escuro.
- Alvos de toque confortáveis para uso com polegar na beira da quadra (meta Material 3 de 48×48dp para controles primários).
- Nenhum texto abaixo de 10sp; algarismos tabulares para placares e tabelas.
- Significados críticos (erro, cartão, empate/vitória, coringa, goleiro) não devem depender apenas de cor, mas também de ícone ou rótulo curto.
