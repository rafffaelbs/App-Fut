# Tokens de Design — App do Fut (SH1 + SH2)

Documento de referência gerado após refinamento dos 4 arquivos de `docs/design/*.dc.html` seguindo `docs/REQUISITOS_DESIGN.md` e os critérios de contraste e consistência do **Impeccable**.

## Fontes (100% offline, sem novos pacotes)

O ambiente não utiliza download de fontes em tempo de execução e o Flutter exige `.ttf`/`.otf` locais. Mantemos as fontes já empacotadas em `assets/fonts/` e declaradas em `pubspec.yaml`:

- **Inter** (`Regular` 400, `SemiBold` 600) — corpo, botões, rótulos e UI em geral.
- **Oswald** (`Regular` 400, `Medium` 500, `SemiBold` 600, `Bold` 700) — placares, OVR, notas e títulos de destaque.

Cada estilo diferencia a voz tipográfica por combinação de família, peso, itálico, caixa alta e `letterSpacing`:

| Estilo | Título (`display`) | Corpo (`body`) | Caixa alta | Itálico | Letter-spacing título |
|---|---|---|---|---|---|
| **A · Súmula** | Oswald w600 | Inter | Não | Não | `0.0` |
| **B · Estádio** | Oswald w700 | Inter | Sim | Sim | `0.5` |
| **C · Suave** | Inter w600 | Inter | Não | Não | `-0.3` |
| **D · Várzea** | Oswald w700 | Inter | Sim | Não | `1.0` |

> **Nota:** caso `.ttf`/`.otf` de `Barlow Condensed`, `Plus Jakarta Sans`, `Archivo Black` e `Space Grotesk` (com licença OFL) sejam adicionadas futuramente em `assets/fonts/`, basta trocar os campos `displayFontFamily` / `bodyFontFamily` em `AppThemeTokens`.

---

## Cores do Tema (3 opções — fácil adicionar novas)

Todas as cores primárias têm contraste `>= 5.4:1` contra branco (`#FFFFFF`), garantindo legibilidade em botões, cabeçalhos e pódio destacado.

| Cor (`AppThemeColor`) | `main` (`accent`) | `deep` (`accentDeep`) | `light` (`accentText` escuro) | `pale` (`accentSoft` claro) | `ink` (`accentSoft` escuro) | Contraste `main` vs `#FFFFFF` |
|---|---|---|---|---|---|---|
| **Azul** (`azul`) | `#1D4ED8` | `#1E3A8A` | `#93C5FD` | `#DBEAFE` | `#172554` | ~6.7:1 |
| **Verde** (`verde`) | `#047857` | `#064E3B` | `#6EE7B7` | `#D1FAE5` | `#052E22` | ~5.5:1 |
| **Vermelho** (`vermelho`) | `#BE123C` | `#881337` | `#FDA4AF` | `#FFE4E6` | `#3F0A1A` | ~6.2:1 |

> **Separação semântica do vermelho:** o vermelho do tema (`#BE123C`, tom vinho/framboesa) é claramente distinto do vermelho semântico de erro/cartão (`#DC2626` no claro / `#EF4444` no escuro).

---

## Cores de Superfície e Texto por Modo

### Estilos A (Súmula), B (Estádio) e C (Suave)

| Token | Escuro (`Brightness.dark`) | Claro (`Brightness.light`) |
|---|---|---|
| `bg` | `#0C1016` (C: degradê `ink → #0C1016`) | `#F3F5F8` (C: degradê `pale → #F8FAFC`) |
| `surface` | `#151B24` | `#FFFFFF` |
| `surfaceAlt` | `#1C2430` (C: `#1D2634`) | `#EAEEF4` (C: `#EEF2F7`) |
| `border` | `#273142` (C: `#2B3547`) | `#D7DDE6` (C: `#E2E8F0`) |
| `textPrimary` | `#F1F5F9` | `#0F172A` |
| `textMuted` | `#9AA8BC` | `#475569` |

### Estilo D (Várzea — cartaz)

| Token | Escuro (`Brightness.dark`) | Claro (`Brightness.light`) |
|---|---|---|
| `bg` | `#171412` | `#F6F0E1` (creme) |
| `surface` | `#221E1B` | `#FFFAF0` |
| `surfaceAlt` | `#2E2823` | `#EDE5D1` |
| `border` | `#E7E0CF` (`2dp`) | `#1C1917` (`2dp`) |
| `textPrimary` | `#F5EFE0` | `#1C1917` |
| `textMuted` | `#C3BAA6` | `#57534E` |

---

## Geometria, Bordas, Sombras e Cabeçalho por Estilo

| Token | A · Súmula | B · Estádio | C · Suave | D · Várzea |
|---|---|---|---|---|
| `cardRadius` | `12` | `4` | `20` | `0` |
| `controlRadius` | `8` | `2` | `18` | `0` |
| `chipRadius` | `8` | `2` | `20` | `0` |
| `borderWidth` | `1.0` | `1.0` | `1.0` | `2.0` |
| `cardShadow` | nenhuma | nenhuma | claro: `blur 18, offset(0,6), 8%`; escuro: nenhuma | dura: `blur 0, offset(3,3), cor=border` |
| `headerBg` | `surface` | degradê `deep → main` | transparente | `accent` |
| `headerText` | `textPrimary` | `#FFFFFF` | `textPrimary` | `#FFFFFF` |
| `headerBorderWidth` | `1.0` (`border`) | `3.0` (`light`) | `0.0` | `3.0` (`border`) |
| `highlightFirstPodium` | `false` | `true` | `false` | `true` |

---

## Cores Semânticas Fixas (não mudam com a cor do tema)

| Token | Modo Claro | Modo Escuro | Uso |
|---|---|---|---|
| `success` | `#15803D` | `#22C55E` | Sucesso, ativo, confirmações |
| `warning` | `#A16207` | `#EAB308` | Alertas, atenção |
| `error` | `#DC2626` | `#EF4444` | Erros, ações destrutivas, cartão vermelho |
| `info` | `#1D4ED8` | `#60A5FA` | Informações neutras |
| `whiteTeamBorder` | `#64748B` | `#94A3B8` | Contorno de legibilidade do time Branco |

### Pílula de nota (fixa em qualquer tema, texto `#FFFFFF`)

- `>= 8.5`: `#1D4ED8`
- `>= 7.0`: `#15803D`
- `>= 6.0`: `#A16207`
- `< 6.0`: `#B91C1C`

---

## Escala de Espaçamentos e Tamanhos de Texto (SH2)

- **Espaçamentos:** `4`, `8`, `12`, `16`, `20`, `24`.
- **Padding horizontal padrão de tela:** `14` (ou `16`).
- **Tamanhos de texto:**
  - `11`: metadados / rótulos compactos
  - `12`: subtítulos de linha, chips, legendas
  - `13`: abas segmentadas, controles compactos
  - `14`: corpo / texto padrão
  - `15`: título de linha / item de lista
  - `16`: subtítulo de seção / destaque médio
  - `20`: título de página (`Súmula`) / `24–28` em `Estádio`/`Suave`/`Várzea`
  - `24`: números de pódio

---

## Padrões por App

- **personal**: Súmula + Azul + Escuro
- **public (Peladex)**: Súmula + Verde + Escuro
- **web_readonly**: fixo Súmula + Azul + Escuro (não lê nem grava preferências)

## Chaves de `SharedPreferences` (NOVAS)

- `app_theme_style_v1` (`sumula` | `estadio` | `suave` | `varzea`)
- `app_theme_color_v1` (`azul` | `verde` | `vermelho`)
- `app_theme_mode_v1` (`dark` | `light`)
