---
name: Peladex PRO / Peladex
description: Sistema visual multi-estilo (7 estilos × 7 cores × claro/escuro = 98 combinações) para gestão de peladas, placar ao vivo e estatísticas de futebol amador em Flutter.
colors:
  accent-azul: "#1d4ed8"
  accent-azul-deep: "#1e3a8a"
  accent-azul-light: "#93c5fd"
  accent-azul-pale: "#dbeafe"
  accent-azul-ink: "#172554"
  accent-verde: "#047857"
  accent-verde-deep: "#064e3b"
  accent-verde-light: "#6ee7b7"
  accent-verde-pale: "#d1fae5"
  accent-verde-ink: "#052e22"
  accent-vermelho: "#be123c"
  accent-vermelho-deep: "#881337"
  accent-vermelho-light: "#fda4af"
  accent-vermelho-pale: "#ffe4e6"
  accent-vermelho-ink: "#3f0a1a"
  accent-preto-branco: "#111827"
  accent-preto-branco-deep: "#000000"
  accent-preto-branco-light: "#f1f5f9"
  accent-preto-branco-pale: "#e5e7eb"
  accent-preto-branco-ink: "#2a303b"
  accent-petroleo: "#0e7490"
  accent-petroleo-deep: "#155e75"
  accent-petroleo-light: "#67e8f9"
  accent-petroleo-pale: "#cffafe"
  accent-petroleo-ink: "#083344"
  accent-dourado: "#7c5e0a"
  accent-dourado-deep: "#5c4505"
  accent-dourado-light: "#fcd34d"
  accent-dourado-pale: "#fbf0c4"
  accent-dourado-ink: "#332704"
  accent-laranja: "#c2410c"
  accent-laranja-deep: "#9a3412"
  accent-laranja-light: "#fdba74"
  accent-laranja-pale: "#ffedd5"
  accent-laranja-ink: "#431407"
  dark-bg: "#0c1016"
  dark-surface: "#151b24"
  dark-surface-alt: "#1c2430"
  dark-border: "#273142"
  dark-text-primary: "#f1f5f9"
  dark-text-muted: "#9aa8bc"
  light-bg: "#f3f5f8"
  light-surface: "#ffffff"
  light-surface-alt: "#eaeef4"
  light-border: "#d7dde6"
  light-text-primary: "#0f172a"
  light-text-muted: "#475569"
  varzea-dark-bg: "#171412"
  varzea-dark-surface: "#221e1b"
  varzea-dark-border: "#e7e0cf"
  varzea-light-bg: "#f6f0e1"
  varzea-light-surface: "#fffaf0"
  varzea-light-border: "#1c1917"
  semantic-success-dark: "#22c55e"
  semantic-success-light: "#15803d"
  semantic-warning-dark: "#eab308"
  semantic-warning-light: "#a16207"
  semantic-error-dark: "#ef4444"
  semantic-error-light: "#dc2626"
  semantic-info-dark: "#60a5fa"
  semantic-info-light: "#1d4ed8"
  rating-elite: "#1d4ed8"
  rating-good: "#15803d"
  rating-mid: "#a16207"
  rating-low: "#b91c1c"
  on-accent: "#ffffff"
typography:
  display-sumula:
    fontFamily: "Oswald, sans-serif"
    fontSize: "22px"
    fontWeight: 600
    lineHeight: 1.15
    letterSpacing: "0em"
  display-estadio:
    fontFamily: "Barlow Condensed, sans-serif"
    fontSize: "30px"
    fontWeight: 700
    lineHeight: 1.1
    letterSpacing: "0.02em"
  display-suave:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "26px"
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: "-0.015em"
  display-varzea:
    fontFamily: "Archivo Black, sans-serif"
    fontSize: "26px"
    fontWeight: 400
    lineHeight: 1.15
    letterSpacing: "0.04em"
  body-default:
    fontFamily: "Inter, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.4
  body-suave:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.4
  body-varzea:
    fontFamily: "Space Grotesk, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.4
  number-score:
    fontFamily: "Oswald, sans-serif"
    fontSize: "24px"
    fontWeight: 700
    lineHeight: 1.1
    fontFeature: "tnum"
  label-meta:
    fontFamily: "Inter, sans-serif"
    fontSize: "11px"
    fontWeight: 600
    lineHeight: 1.3
rounded:
  varzea: "0px"
  estadio-control: "2px"
  estadio-card: "4px"
  sumula-control: "8px"
  sumula-card: "12px"
  suave-control: "18px"
  suave-card: "20px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  base: "16px"
  lg: "20px"
  xl: "24px"
components:
  app-card:
    backgroundColor: "{colors.dark-surface}"
    textColor: "{colors.dark-text-primary}"
    rounded: "{rounded.sumula-card}"
    padding: "14px"
  app-page-header:
    backgroundColor: "{colors.dark-surface}"
    textColor: "{colors.dark-text-primary}"
    typography: "{typography.display-sumula}"
    padding: "16px 16px 14px"
  app-segmented-tab-active:
    backgroundColor: "{colors.accent-azul}"
    textColor: "{colors.on-accent}"
    rounded: "{rounded.sumula-control}"
    height: "40px"
    padding: "0px 8px"
  app-rating-pill:
    backgroundColor: "{colors.rating-good}"
    textColor: "{colors.on-accent}"
    rounded: "6px"
    padding: "4px 8px"
  button-primary:
    backgroundColor: "{colors.accent-azul}"
    textColor: "{colors.on-accent}"
    rounded: "{rounded.sumula-control}"
    padding: "12px 16px"
---

# Design System: Peladex PRO / Peladex

## Overview

**Creative North Star: "O Placar de Beira de Quadra"** *(suposição registrada sem entrevista interativa)*

O sistema visual do Peladex PRO (e sua variante offline Peladex) combina a precisão instantânea de um placar esportivo com a flexibilidade de sete atmosferas intercambiáveis — **Súmula**, **Estádio**, **Suave**, **Várzea**, **Figurinha**, **Jornal** e **Vidro** — em sete cores de destaque (**Azul**, **Verde**, **Vermelho**, **Preto e branco**, **Petróleo**, **Dourado** e **Laranja**) e dois modos (**Escuro** e **Claro**), totalizando 98 combinações governadas por um único contrato de tokens (`AppThemeTokens` em `lib/theme/app_theme_tokens.dart`).

A estrutura, a hierarquia de informação e a posição dos controles permanecem idênticas em todos os temas. O que muda entre os estilos é a materialidade: raio de cantos, espessura de borda, uso de sombra ou degradê, tratamento de cabeçalho e família tipográfica — tudo empacotado localmente em `assets/fonts/` para funcionamento 100% offline.

**Key Characteristics:**
- **Mesma estrutura, sete atmosferas:** Súmula (placar limpo), Estádio (transmissão esportiva com degradê e itálico), Suave (cartões arredondados e sombra leve), Várzea (cartaz brutalista com borda forte de 2dp e sombra dura sem desfoque), Figurinha (álbum de figurinhas esportivo), Jornal (editorial/impresso clássico) e Vidro (superfícies translúcidas com leve desfoque).
- **Números em primeiro plano:** placares, cronômetro, OVR, posições e notas usam fonte display com algarismos tabulares (`FontFeature.tabularFigures()`) para leitura instantânea sem salto horizontal.
- **Cores semânticas inegociáveis:** verde de sucesso, amarelo de alerta, vermelho de erro/cartão, azul informativo e as 4 faixas da pílula de nota nunca mudam de cor ao trocar o tema.
- **100% offline:** todas as 6 famílias tipográficas são locais (OFL), sem qualquer chamada de rede para fontes.

## Colors

Paleta construída sobre neutros frios de alto contraste (ou creme/carvão quente no estilo Várzea) combinados a uma única cor de destaque ativa por vez, sempre com contraste `>= 5.4:1` sobre texto branco.

### Primary (Cor de Destaque Ativa — 1 de 7)
- **Azul Placar** (`#1D4ED8`, deep `#1E3A8A`, light `#93C5FD`, pale `#DBEAFE`, ink `#172554`): padrão do Peladex PRO (app pessoal) e do site somente leitura; usado em botões primários, aba ativa, links de ação e cabeçalho do Estádio/Várzea.
- **Verde Gramado** (`#047857`, deep `#064E3B`, light `#6EE7B7`, pale `#D1FAE5`, ink `#052E22`): padrão do Peladex (app público offline); contraste ~5.5:1 contra branco.
- **Vermelho Framboesa** (`#BE123C`, deep `#881337`, light `#FDA4AF`, pale `#FFE4E6`, ink `#3F0A1A`): destaque esportivo intencionalmente afastado do vermelho semântico de erro/cartão (`#DC2626` / `#EF4444`).
- **Preto e branco** (`preto_branco`: `#111827`, deep `#000000`, light `#F1F5F9`, pale `#E5E7EB`, ink `#2A303B`): visual monocromático clássico de alto contraste.
- **Petróleo** (`petroleo`: `#0E7490`, deep `#155E75`, light `#67E8F9`, pale `#CFFAFE`, ink `#083344`): destaque azul-esverdeado sóbrio para leitura confortável em claro e escuro.
- **Dourado** (`dourado`: `#7C5E0A`, deep `#5C4505`, light `#FCD34D`, pale `#FBF0C4`, ink `#332704`): tom metálico escurecido para manter contraste sobre branco.
- **Laranja** (`laranja`: `#C2410C`, deep `#9A3412`, light `#FDBA74`, pale `#FFEDD5`, ink `#431407`): destaque quente energético, separado do vermelho semântico de erro.

### Neutral (Superfícies e Textos)
- **Fundo Base** (`#0C1016` escuro / `#F3F5F8` claro; Suave usa degradê suave de `ink`/`pale` para o fundo; Várzea usa `#171412` carvão / `#F6F0E1` papel creme).
- **Superfície de Cartão** (`#151B24` escuro / `#FFFFFF` claro; Várzea `#221E1B` / `#FFFAF0`).
- **Superfície Alternativa** (`#1C2430` escuro / `#EAEEF4` claro): campos de entrada, chips inativos e linhas alternadas.
- **Borda Estrutural** (`#273142` escuro / `#D7DDE6` claro; Várzea `#E7E0CF` / `#1C1917` em 2dp).
- **Texto Primário** (`#F1F5F9` escuro / `#0F172A` claro; Várzea `#F5EFE0` / `#1C1917`).
- **Texto Secundário / Muted** (`#9AA8BC` escuro / `#475569` claro; Várzea `#C3BAA6` / `#57534E`).

### Semantic (Fixas em qualquer tema)
- **Sucesso / Vitória** (`#22C55E` escuro / `#15803D` claro).
- **Alerta / Empate / Cartão Amarelo** (`#EAB308` escuro / `#A16207` claro).
- **Erro / Destrutivo / Cartão Vermelho** (`#EF4444` escuro / `#DC2626` claro).
- **Informativo** (`#60A5FA` escuro / `#1D4ED8` claro).
- **Contorno do Time Branco** (`#94A3B8` escuro / `#64748B` claro): garante legibilidade de ícones/badges brancos no modo claro.
- **Pílula de Nota** (sempre texto `#FFFFFF`): Elite `>= 8.5` (`#1D4ED8`), Boa `>= 7.0` (`#15803D`), Média `>= 6.0` (`#A16207`), Baixa `< 6.0` (`#B91C1C`).

### Named Rules
**The Semantic Lock Rule.** Nenhuma cor com significado esportivo ou de estado (cartões, vitórias, pílula de nota, erros) pode herdar `tokens.accent`; elas usam exclusivamente os tokens semânticos fixos ou `AppThemeTokens.ratingPillColor()`.

**The Crimson Separation Rule.** O destaque "Vermelho" usa tom vinho/framboesa (`#BE123C`) para jamais ser confundido com erro ou cartão vermelho (`#DC2626` / `#EF4444`).

## Typography

**Display & Number Fonts:** `Oswald` (Súmula), `Barlow Condensed` (Estádio — caixa alta, itálico, bold 700), `Plus Jakarta Sans` (Suave — semibold 600, tracking `-0.3`), `Archivo Black` (Várzea — caixa alta, peso nativo 400, tracking `+1.0`).
**Body & UI Fonts:** `Inter` (Súmula e Estádio), `Plus Jakarta Sans` (Suave), `Space Grotesk` (Várzea). Todas empacotadas em `assets/fonts/` sob licença SIL OFL.

### Hierarchy
- **Display / Page Title** (`AppPageHeader`): Súmula `22sp` Oswald w600; Estádio `30sp` Barlow Condensed w700 itálico maiúsculo; Suave `26sp` Plus Jakarta Sans w600; Várzea `26sp` Archivo Black maiúsculo.
- **AppBar Title**: `20sp` (ou `24sp` no Estádio) via `tokens.displayStyle()`.
- **Podium / Hero Number**: `24sp` w700 na fonte display do estilo ativo com `tabularFigures`.
- **Section Subtitle / Card Header**: `15–16sp` w600 na fonte body.
- **Body / List Item**: `14sp` w400–w600 na fonte body.
- **Segmented Tab / Compact Control**: `13sp` w600–w700.
- **Subtitle / Chip / Legend**: `12sp` w400–w600 em `textMuted`.
- **Metadata / Micro-label**: `11sp` (piso absoluto de `10sp`, garantido por `assert(fontSize >= 10)`).

### Named Rules
**The Tabular Scoreboard Rule.** Todo número dinâmico ou comparável (placar, cronômetro, nota, OVR, posição em ranking) deve usar `tokens.numberStyle()` com `FontFeature.tabularFigures()` para manter alinhamento vertical perfeito.

## Layout

- **Referência principal:** Android compacto (`390×844dp`, densidade 2x–3x), uso com uma mão na vertical; telas web compartilham os mesmos widgets com largura adaptativa.
- **Ritmo de espaçamento:** múltiplos de 4dp (`4`, `8`, `12`, `16`, `20`, `24`).
- **Padding horizontal padrão de tela:** `14dp` a `16dp`.
- **Padding interno de cartão (`AppCard`):** `14dp`.
- **Navegação principal:** `NavigationBar` inferior para seções do grupo (`Início`, `Peladas`, `Jogadores`, `Estatísticas`), `AppPageHeader` ou `AppBar` no topo, `AppSegmentedTabs` para sub-visões e bottom sheets para ações de partida e filtros.

## Elevation & Depth

A profundidade muda intencionalmente conforme o estilo ativo, sem sombras arbitrárias fora dos tokens:
- **Súmula:** plano (flat) com separação por borda de `1dp` (`tokens.border`) e contraste tonal entre `bg` e `surface`.
- **Estádio:** plano com hierarquia por degradê direcional (`headerGradient`, `accentGradient`) e borda inferior de `3dp` no cabeçalho.
- **Suave:** elevado no modo claro com sombra ambiente suave (`0 6px 18px rgba(15, 23, 42, 0.08)`) e plano tonal no modo escuro; linhas de lista viram cartões separados (`margin-bottom: 8dp`).
- **Várzea:** sombra dura tipo impressão/cartaz (`3px 3px 0px <border>`) combinada a bordas sólidas de `2dp` (e `3dp` no cabeçalho).

## Shapes

Os cantos definem a personalidade imediata de cada estilo via 3 tokens (`cardRadius`, `controlRadius`, `chipRadius`):
- **Súmula:** funcional e equilibrado (`12dp` cartões, `8dp` controles e chips).
- **Estádio:** geométrico e esportivo (`4dp` cartões, `2dp` controles e chips).
- **Suave:** acolhedor e orgânico (`20dp` cartões e chips, `18dp` controles, avatares circulares).
- **Várzea:** reto e gráfico (`0dp` em cartões, controles, chips, avatares e pílulas de nota).

## Components

Todos os componentes compartilhados vivem em `lib/widgets/shared/app_*.dart` e leem `context.appTokens`:

- **AppCard** (`app_card.dart`): recipiente padrão de conteúdo. Usa `tokens.surface`, `tokens.border` (`tokens.borderWidth`), `tokens.cardRadius` e `tokens.cardShadow`; envolve com `Material` + `InkWell` quando `onTap` é fornecido.
- **AppPageHeader** (`app_page_header.dart`): cabeçalho unificado de tela com título display (respeitando `headerUppercase`, `headerItalic` e tamanho por estilo), subtítulo opcional (`12sp` em 85% opacidade), `leading` e `actions`, fundo sólido ou `headerGradient` e borda inferior `headerBorderWidth`.
- **AppSegmentedTabs** (`app_segmented_tabs.dart`): seletor segmentado de abas com altura de `40dp`, fundo `tokens.surface`, borda `tokens.border`, aba selecionada preenchida com `tokens.accent` (ou `tokens.accentGradient` no Estádio) e texto `tokens.onAccent`.
- **AppPodiumCard / AppPodiumRow** (`app_podium_card.dart`): cartões de 1º/2º/3º lugar alinhados pela base (`2º, 1º, 3º`). Nos estilos com `highlightFirstPodium: true` (Estádio e Várzea), o 1º lugar recebe fundo `accent` (ou degradê) e texto `onAccent`.
- **AppPlayerListRow** (`app_player_list_row.dart`): linha padronizada de ranking e estatísticas com posição tabular, avatar, nome + subtítulo e pílula de nota (`minWidth: 42`, raio `6dp` ou `0dp` no Várzea). No estilo Suave, renderiza como cartão individual (`radius: 16`, `margin-bottom: 8`).
- **AppStateViews** (`app_state_views.dart`): estados padronizados `AppLoadingState`, `AppEmptyState` e `AppErrorState` (com botão "Tentar de novo") centralizados com padding de `24dp`.
- **Buttons & Inputs** (`app_theme.dart`): `ElevatedButton` / `FilledButton` (`tokens.accent` + `tokens.onAccent`, `elevation: 0`, `controlRadius`), `OutlinedButton` / `TextButton` (`tokens.accentText`), `InputDecoration` preenchida (`tokens.surfaceAlt`) com foco em `tokens.accent` (`1.5dp`).

## Do's and Don'ts

### Do:
- **Do** ler cores, raios, bordas, sombras e fontes sempre via `context.appTokens` (`AppThemeTokens`).
- **Do** usar `tokens.numberStyle()` para qualquer placar, nota, OVR, cronômetro ou contador alinhado.
- **Do** usar `AppThemeTokens.ratingPillColor(rating)` e os tokens semânticos (`success`, `warning`, `error`, `info`) para qualquer indicador de significado fixo.
- **Do** testar novas telas ou componentes tanto no modo Claro quanto no Escuro e nos 4 estilos (especialmente Várzea com borda `2dp` + sombra dura e Suave com raio `20dp`).
- **Do** manter textos legíveis com tamanho mínimo de `11sp` para metadados (`10sp` piso absoluto) e contraste >= 4.5:1.

### Don't:
- **Don't** usar cores hardcoded (`Colors.white`, `Colors.black`, `Color(0xFF...)`) para fundos, superfícies ou textos que precisam adaptar entre modo claro, modo escuro e Várzea.
- **Don't** baixar fontes da internet em runtime (`google_fonts` é proibido); toda fonte deve ser empacotada em `assets/fonts/`.
- **Don't** alterar a estrutura ou ordem de informações entre estilos; o estilo muda a pele visual, não o fluxo da tela.
- **Don't** usar `tokens.accent` para comunicar erro, cartão vermelho ou vitória/derrota.
- **Don't** criar novos componentes de cartão, cabeçalho ou abas segmentadas duplicando `lib/widgets/shared/app_*.dart`.
