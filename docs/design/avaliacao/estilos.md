# Avaliação de Design — Lote 5 (Estilos, Claro/Escuro e Cores)

- **Método:** Impeccable Critique — Avaliação A (plataforma nativa `android`, referência `390×844dp` @ 2x).
- **Escopo:** Partida (`MatchScreen`), Ranking (`RankingScreen`) e Perfil (`PlayerDetailScreen`) nos **4 estilos** (`Súmula`, `Estádio`, `Suave`, `Várzea`) em **Escuro** e **Claro** (24 capturas), mais Partida nas **3 cores** (`Azul`, `Verde`, `Vermelho`) (3 capturas), totalizando 27 capturas em `docs/design/telas/antes/estilo_*.png` e `cor_*.png`.
- **Validação das novas fontes locais (Onda 1B):**
  - **Súmula:** `Oswald` + `Inter` preservados sem mudança.
  - **Estádio:** `Barlow Condensed` Bold Italic nos cabeçalhos e números — identidade esportiva de transmissão excelente.
  - **Suave:** `Plus Jakarta Sans` em títulos e corpo — leitura macia, harmonizada com cantos `20dp` e sombra suave.
  - **Várzea:** `Archivo Black` nos títulos/números + `Space Grotesk` no corpo — personalidade forte de cartaz com borda `2dp` e sombra dura.

---

## Matriz de Notas por Estilo (0 a 40)

| Estilo / Recorte | Modo Escuro | Modo Claro | Principais destaques |
|---|---|---|---|
| **A · Súmula** (Partida, Ranking, Perfil) | **30 / 40** | **29 / 40** | Mais equilibrado e consistente em todas as telas |
| **B · Estádio** (Partida, Ranking, Perfil) | **29 / 40** | **28 / 40** | `Barlow Condensed` dá ótima presença; falta caixa alta no `AppBar` |
| **C · Suave** (Partida, Ranking, Perfil) | **30 / 40** | **27 / 40** | Cartões separados lindos no claro; contraste do nome dourado falha no claro |
| **D · Várzea** (Partida, Ranking, Perfil) | **28 / 40** | **26 / 40** | Identidade marcante; pílulas arredondadas no Ranking quebram cantos `0dp` e nome dourado perde leitura no creme |
| **Cores na Partida** (Azul, Verde, Vermelho) | **30 / 40** | — | Contraste >= 5.5:1 nas 3 cores; vinho `#BE123C` bem separado do erro |

---

## Problemas Encontrados na Matriz de Estilos e Cores (máx. 5)

1. **[ES-01] [P1] Nome dourado e estrela `★1` no pódio ficam quase ilegíveis nos modos Claros (Suave Claro e Várzea Claro)** — *Tamanho: pequena*
   - **Evidência:** `estilo_suave_claro_ranking.png` e `estilo_varzea_claro_ranking.png` (`Gabriel Silva` em amarelo claro sobre fundo branco/creme).
   - **Problema:** O efeito de nome `'gold'` usa amarelo claro pensado apenas para fundo escuro; sobre fundo claro (`#F8FAFC` / `#F6F0E1`), o contraste cai muito abaixo de 4.5:1.
   - **Proposta:** Em `Theme.of(context).brightness == Brightness.light`, escurecer a paleta do efeito `'gold'` (ex.: âmbar/ouro escuro `#92400E` ou `#A16207` com brilho sutil) para garantir leitura sob sol em todos os 4 estilos claros.
2. **[ES-02] [P1] Pílulas de nota no Ranking e Estatísticas continuam arredondadas no estilo Várzea** — *Tamanho: pequena*
   - **Evidência:** `estilo_varzea_claro_ranking.png` (`8.9`, `9.2`, `8.0`, `8.4`).
   - **Problema:** Embora o Várzea use `cardRadius: 0` e `chipRadius: 0`, o pódio e as linhas de `RankingScreen` ainda aplicam `BorderRadius.circular(20)` hardcoded na pílula de nota, destoando dos cartões quadrados de borda preta `2dp`.
   - **Proposta:** Trocar o raio fixo da pílula para `tokens.style == AppStyle.varzea ? 0 : 6` (mesmo padrão de `AppPlayerListRow`).
   - **Referência compartilhada:** `COM-05`.
3. **[ES-03] [P2] Cabeçalho `AppBar` no estilo Estádio não respeita caixa alta (`headerUppercase`)** — *Tamanho: pequena*
   - **Evidência:** `estilo_estadio_escuro_partida.png` (`Pelada de Quinta #18` em minúsculas) vs. `estilo_varzea_escuro_perfil.png` (`GABRIEL SILVA` em maiúsculas no `AppPageHeader`).
   - **Problema:** Telas que usam `AppBar` direto exibem título em caixa mista no Estádio e Várzea, enquanto telas com `AppPageHeader` aplicam `headerUppercase`.
   - **Proposta:** Padronizar os títulos de `AppBar` principais (ou um helper `tokens.formatTitle(text)`) para respeitar `tokens.headerUppercase` de forma uniforme.
4. **[ES-04] [P2] Título `Archivo Black` em `26sp` no Várzea quebra títulos médios em 2 linhas** — *Tamanho: pequena*
   - **Evidência:** `estilo_varzea_claro_ranking.png` (`RANKING DA\nPELADA`).
   - **Problema:** `Archivo Black` tem largura horizontal maior que `Oswald` e `Barlow Condensed`; em `26sp`, títulos de 2–3 palavras quebram em 2 linhas e aumentam a altura do cabeçalho.
   - **Proposta:** Ajustar o tamanho de fonte do `AppPageHeader` para `21–22sp` no estilo `AppStyle.varzea` (mantendo impacto sem quebrar linha à toa).
5. **[ES-05] [P3] Cor de tema Vermelho na Partida aproxima visualmente o seletor de aba do indicador do Time Vermelho** — *Tamanho: pequena*
   - **Evidência:** `cor_vermelho_partida.png`.
   - **Problema:** O vinho `#BE123C` dos botões `Campo tático` e `2-2-1` fica bem separado do erro, mas como fica logo acima de `Sequência: 1` (vermelho vivo do time), gera leve competição visual.
   - **Proposta:** Usar o ícone da camisa do time (`TeamKitIcon`) ao lado de `Sequência: 1` e manter um respiro vertical de `8dp` entre os seletores do tema e o indicador do time em sequência.

---

## O que deve ficar
- As 4 novas fontes locais (`Barlow Condensed`, `Plus Jakarta Sans`, `Archivo Black`, `Space Grotesk`) deram personalidade instantânea e distinta a cada estilo sem precisar baixar nada da internet.
- As 3 cores (`Azul`, `Verde`, `Vermelho`) mantêm excelente contraste em cabeçalhos, botões e abas selecionadas.
- O degradê do `Estádio`, a sombra suave com cartões separados do `Suave` e a borda `2dp` + sombra dura do `Várzea` funcionam em harmonia sem mudar a posição de nenhum botão ou dado.

---

## Lista de Itens Compartilhados (Problemas Repetidos entre Telas)

Estes 6 itens aparecem em mais de uma tela; corrigir no componente compartilhado (`lib/widgets/shared/` ou `lib/theme/`) resolve todas de uma vez na Onda 3 (`@base`):

| Código | Gravidade | Tamanho | Onde se repete | Proposta unificada |
|---|---|---|---|---|
| **COM-01** | P2 | pequena | `GroupDashboardScreen` (app e site web) | Mostrar rótulo em todas as 4 abas da `NavigationBar` (`alwaysShow`) para evitar ícones soltos sem legenda. |
| **COM-02** | P2 | pequena | `MatchScreen` (aba Chegada) e `TournamentDashboardScreen` | Garantir `padding` inferior de `84dp` nas listas com FAB `+` para que o botão nunca cubra o menu `⋮` do último item. |
| **COM-03** | P2 | pequena | `PlayersScreen`, `SeasonStatsScreen`, `PlayerDetailScreen` | Adicionar fade sutil na borda direita das fileiras horizontais de chips de filtro para indicar rolagem. |
| **COM-04** | P2 | pequena | `SeasonStatsScreen` e `RankingScreen` (pódios) | Padronizar largura compacta centralizada (`minWidth: 54`) na pílula de nota do pódio em vez de esticar 100% da coluna. |
| **COM-05** | P1 | pequena | `RankingScreen`, `SeasonStatsScreen`, `PlayerDetailScreen` | Respeitar `tokens.style == AppStyle.varzea ? 0 : 6` nas pílulas de nota e usar `AppThemeTokens.ratingPillColor()` em todas as notas (removendo o magenta hardcoded do Perfil). |
| **COM-06** | P3 | pequena | `showInGameOptionsSheet`, `showSubstitutePlayerSheet`, `showMatchSettingsSheet` | Adicionar alça superior padrão (`drag handle` `36×4dp`) em todos os bottom sheets da partida. |
