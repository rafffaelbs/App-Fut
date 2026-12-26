# Especificação de Identidade Visual & Logo — Peladex

> Documento de referência para designer finalizar/polir a logo do aplicativo **Peladex** (anteriormente nomeado *Pelada Raiz* no tema neutro).

## 1. Sobre o Produto

- **Nome oficial:** Peladex
- **O que é:** Aplicativo de gestão e estatísticas de peladas (futebol amador entre amigos): placar ao vivo, histórico de partidas, notas dos jogadores, ranking, cartas e métricas individuais.
- **Tom de voz / Personalidade:**
  - Direto, esportivo, moderno e acessível.
  - Visual sério de app de estatísticas esportivas (referência de mercado: *SofaScore*, *FotMob*, *Strava* — **sem** cara infantil, **sem** clichê de desenho animado, **sem** excesso de efeitos).
  - Funciona em tema escuro e precisa ser instantaneamente legível em tamanhos pequenos (ícone de app no celular, favicon, cabeçalho).

## 2. Direção Criativa (O que buscar vs. O que evitar)

### Buscar
- **Minimalismo natural e geométrico:** poucas formas, traços limpos e espessura consistente.
- **Atmosfera de marca real (não "IA"):** simetria óptica, espaçamento respirável (respiro de ~20–25% nas bordas do ícone).
- **Conceitos que combinam com o nome *Peladex*:**
  - **Opção A (Monograma `P` + campo/bola):** letra `P` geométrica cujo bojo remete ao círculo central do campo ou a uma bola minimalista, com corte limpo de linha lateral.
  - **Opção B (Círculo central + `X` sutil):** símbolo de campo/bola bem simples com cruzamento diagonal formando um `X` discreto (referência a Pelade**x** / índice / estatística).
  - **Opção C (Wordmark tipográfico):** logotipo *Peladex* em caixa baixa ou título, com leve destaque geométrico no `X` ou no `P`.

### Evitar
- Gradientes chamativos, brilhos/glow neon, efeito 3D, vidro/glossy, sombras projetadas.
- Bola de futebol cheia de gomos hexagonais finos (perde leitura abaixo de 48px).
- Mascotes, silhuetas detalhadas (a logo antiga em `assets/images/logo.png` tinha uma silhueta de criança chutando bola em azul marinho `#021849`, fora do estilo atual).
- Mais de 2–3 cores na mesma peça.

## 3. Paleta de Cores Oficial

Extraída diretamente do tema neutro público do app (`lib/theme/neutral_theme.dart` → `NeutralColors`).

### Primária (uso principal na logo)
| Função | Token | Hex | Uso sugerido |
| :--- | :--- | :--- | :--- |
| Fundo escuro (principal) | `background` | `#0E1114` | Fundo do app icon e aplicações dark |
| Verde gramado (primária) | `primary` | `#10B981` | Símbolo principal, acento da marca |
| Verde claro (apoio) | `primaryLight` | `#34D399` | Hover/estado ativo (evitar misturar com `#10B981` dentro da mesma logo flat) |
| Contraste sobre verde | `onPrimary` | `#04140D` | Símbolo escuro quando o fundo for `#10B981` |
| Branco suave | `textPrimary` | `#F3F4F6` | Wordmark/símbolo em fundo escuro |

### Superfícies e neutros (mockups e contexto de UI)
| Token | Hex |
| :--- | :--- |
| `surface` | `#161B20` |
| `surfaceSubtle` | `#1E252C` |
| `surfaceElevated` | `#252E37` |
| `borderSubtle` | `#2B343E` |
| `textMuted` | `#9CA3AF` |
| `textDim` | `#6B7280` |

### Semânticas do app (não usar na logo principal)
| Token | Hex |
| :--- | :--- |
| `success` | `#22C55E` |
| `warning` | `#EAB308` |
| `danger` | `#EF4444` |

> **Nota sobre a paleta legada:** O arquivo `lib/constants/app_colors.dart` contém também o tema azul escuro original (`#0B1017` + `#2563EB` + `#00C853`). A identidade pública do **Peladex** adota oficialmente a paleta **NeutralColors** acima (grafite `#0E1114` + esmeralda `#10B981`).

## 4. Tipografia Existente no Projeto

As fontes já empacotadas em `assets/fonts/` (100% offline) são:

- **UI / Texto:** `Inter` (`Inter-Regular.otf`, `Inter-SemiBold.otf`)
- **Números / Placar / Destaque condensado:** `Oswald` (`Oswald-Regular.ttf`, `Oswald-Medium.ttf`, `Oswald-SemiBold.ttf`, `Oswald-Bold.ttf`)

Para o **wordmark** *Peladex*, o designer pode:
1. Customizar a partir da `Inter` (SemiBold/Bold, tracking levemente ajustado em `-0.02em`), mantendo coesão total com a interface; **ou**
2. Propor uma sans geométrica equivalente / ajuste vetorial sutil no `P` ou no `X`.

## 5. Variações Necessárias

1. **App Icon (Símbolo isolado):**
   - Versão escura: símbolo `#10B981` (ou `#10B981` + `#F3F4F6`) sobre fundo `#0E1114`.
   - Versão verde: símbolo `#0E1114` (ou `#04140D`) sobre fundo `#10B981`.
2. **Logo Horizontal (Símbolo + `Peladex`):**
   - Fundo escuro (`#0E1114`) e fundo claro (`#F3F4F6` ou transparente).
3. **Monocromática (1 cor):**
   - 100% branca (`#FFFFFF`) e 100% preta (`#000000`) para marcas d'água, prints e exportações de placar/cartas.

## 6. Especificações Técnicas de Entrega

- **Vetor mestre:** `.SVG` (paths convertidos em curvas, sem fontes vivas) e arquivo editável (`.FIG`, `.AI` ou `.EPS`).
- **App Icon (lojas e launchers):**
  - `1024 × 1024 px` PNG **opaco** (sem transparência, **sem** cantos arredondados aplicados — o sistema operacional recorta a máscara).
  - **Android Adaptive Icon:** camadas separadas `foreground` (108×108dp, arte dentro da safe zone central de `66×66dp` / ~61%) e `background` (cor sólida `#0E1114` ou `#10B981`).
  - **Ícone monocromático Android (themed icon):** SVG/PNG 1 cor.
- **Legibilidade mínima (teste obrigatório):**
  - Testar o símbolo em `24 × 24 px`, `48 × 48 px`, `192 × 192 px` e `512 × 512 px`.
  - Nenhum traço ou gap pode colapsar em `24 px`.
- **Área de respiro:** margem mínima equivalente à espessura de 1 traço principal (ou ~20% de cada lado no ícone quadrado).

## 7. Checklist Rápido de Aprovação

- [ ] Parece uma logo natural e atemporal (sem cara de geração automática/IA)?
- [ ] Funciona em 1 cor (preto/branco) sem perder identidade?
- [ ] Continua clara e reconhecível em `24 × 24 px`?
- [ ] Combina com as cores `#0E1114`, `#10B981` e `#F3F4F6`?
- [ ] Arquivos entregues sem transparência no ícone principal e com camada segura para Android Adaptive Icon?

## 8. Protótipos Vetoriais Iniciais (Referência)

Três protótipos minimalistas 100% flat (SVG + PNG) foram gerados usando exatamente os tokens de `NeutralColors`:

- **Conceito A — Monograma `P` (fundo escuro `#0E1114`):** `docs/brand/peladex_conceito_a_monograma_p.svg` / `.png`
  - Mais forte para reconhecimento imediato como marca (**P** geométrico + ponto central de bola/saída).
- **Conceito B — Círculo central + `X` (fundo verde `#10B981`):** `docs/brand/peladex_conceito_b_circulo_x.svg` / `.png`
  - Explora a ligação visual com o `X` de *Peladex* (revisar para não parecer ícone de "fechar/alvo").
- **Conceito C — Meio-campo `P` contínuo (fundo escuro `#0E1114`):** `docs/brand/peladex_conceito_c_campo_p.svg` / `.png`
  - Traço contínuo arredondado que lembra o contorno do campo/área com a bola destacada em `#F3F4F6`.
- **Conceito D — Monograma `P` + Bola de futebol (fundo escuro `#0E1114`):** `docs/brand/peladex_conceito_d_bola_p.svg` / `.png`
  - Letra `P` com haste `#10B981` e bojo em formato de bola minimalista (`#F3F4F6` + pentágono/costuras `#0E1114`).
- **Conceito E — Escudo + Meio-campo + Bola (fundo escuro `#0E1114`):** `docs/brand/peladex_conceito_e_escudo_bola.svg` / `.png`
  - Evolução limpa do escudo já usado no flavor `public`, com divisão de meio-campo e bola central.
- **Conceito F — Campo de futebol minimalista (fundo escuro `#0E1114`):** `docs/brand/peladex_conceito_f_campo.svg` / `.png`
  - Retângulo do gramado em `#10B981`, áreas, círculo central e bola no centro em `#F3F4F6`.

> Esses arquivos servem apenas como ponto de partida conceitual para o designer refinar proporções ópticas, curvas, alinhamentos e criar o wordmark *Peladex* + variações de entrega.
