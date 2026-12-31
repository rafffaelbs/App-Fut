# Avaliação de Design — Lote 2 (Estatísticas, Ranking, Perfil e Comparação)

- **Método:** Impeccable Critique — Avaliação A (plataforma nativa `android`, referência `390×844dp` @ 2x, dados fictícios em `docs/design/telas/antes/`).
- **Escopo:** Estatísticas (`SeasonStatsScreen` — Individual), Estatísticas de Times (`SeasonStatsScreen` — Times & Parcerias), Ranking (`RankingScreen`), Perfil (`PlayerDetailScreen`) e Comparação (`PlayerComparisonScreen`).
- **Nota sobre captura de `lote2_02_estatisticas_times.png`:** A aba se chama `"Times & Parcerias"` no código (não `"Times"`), então a captura automática gravou a aba Individual; a avaliação da aba Times abaixo combina a leitura do código em `lib/screens/season_stats_screen.dart` com os componentes compartilhados vistos em `lote2_01_estatisticas.png`.

---

## 1. Estatísticas Individuais (`SeasonStatsScreen`)
**Imagem:** `docs/design/telas/antes/lote2_01_estatisticas.png`
**Nota:** **26 / 40** *(Aceitável — excesso de filtros antes do conteúdo)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 3 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 2 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 2 |
| 9. Recuperação de erros | 2 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T2-01] [P1] Cinco faixas de filtros empilhadas antes do pódio (sobrecarga cognitiva)** — *Tamanho: média*
   - **Problema:** Antes de ver o 1º lugar, o usuário passa por: (1) Temporada, (2) 4+ chips de período, (3) `Individual / Times & Parcerias`, (4) `Classificação Geral + Linha/Goleiros`, (5) `ORDENAR POR + seta`. Isso consome quase metade da tela em `390×844dp`.
   - **Proposta:** Compactar Temporada + Período em uma única linha com botão de filtro (sheet) ou chips enxutos, reduzindo de 5 para no máximo 3 linhas de controle acima do pódio.
2. **[T2-02] [P2] Chips de período cortados à direita sem indicação de rolagem** — *Tamanho: pequena*
   - **Problema:** À direita de `"Todo o Histórico"`, aparece uma lasca de outro chip cortado na borda da tela.
   - **Proposta:** Aplicar fade sutil na borda direita e/ou encurtar `"Todo o Histórico"` para `"Tudo"` (igual já é feito no Perfil).
   - **Referência compartilhada:** `COM-03`.
3. **[T2-03] [P2] Pílula de nota no pódio estica a largura inteira da coluna** — *Tamanho: pequena*
   - **Problema:** No pódio, as pílulas `8.4`, `8.5`, `7.8` ocupam 100% da largura da coluna (quase encostando umas nas outras), diferente das pílulas compactas da lista logo abaixo.
   - **Proposta:** Centralizar a pílula de nota no pódio com largura fixa/mínima (`minWidth: 54`, `horizontal: 12`), criando respiro entre 2º, 1º e 3º lugares.
   - **Referência compartilhada:** `COM-04`.
4. **[T2-04] [P3] Título "Classificação Geral" quebra em 2 linhas apertadas ao lado de `Linha / Goleiros`** — *Tamanho: pequena*
   - **Problema:** O texto `Classificação\nGeral` fica espremido contra o seletor `Linha | Goleiros`.
   - **Proposta:** Usar título curto `"Ranking"` ou `"Geral"` na mesma linha, ou posicionar `Linha | Goleiros` centralizado acima da ordenação.

### O que deve ficar
- Pódio visual 2º–1º–3º com destaque para o 1º lugar e cores fixas na pílula de nota (`AppThemeTokens.ratingPillColor`).
- Cartões de 4º em diante com posição, avatar, resumo `V / E / D`, métrica principal e nota.
- Botão de atualizar no cabeçalho.

---

## 2. Estatísticas de Times & Parcerias (`SeasonStatsScreen` — aba Times)
**Referência:** `lote2_01_estatisticas.png` + `lib/screens/season_stats_screen.dart`
**Nota:** **27 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 3 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 2 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 2 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T2-05] [P2] Herda o excesso de filtros superiores da tela de Estatísticas** — *Tamanho: média*
   - **Problema:** Ao trocar para `Times & Parcerias`, o topo continua consumindo 3–4 linhas de filtros antes dos cartões de duplas/times.
   - **Proposta:** Compartilhar a compactação de filtros de `T2-01` para ganhar espaço vertical útil.
2. **[T2-06] [P3] Nome da aba "Times & Parcerias" é longo para telas estreitas** — *Tamanho: pequena*
   - **Problema:** Em telas de `360–390dp` com fonte aumentada do sistema (acessibilidade), `"Times & Parcerias"` pode truncar.
   - **Proposta:** Encurtar para `"Times"` (ou `"Duplas e Times"` em subtítulo interno) para garantir folga em `font_scale 1.3`.

### O que deve ficar
- Separação clara entre desempenho individual e desempenho coletivo/parcerias na mesma tela.

---

## 3. Ranking da Pelada (`RankingScreen`)
**Imagem:** `docs/design/telas/antes/lote2_03_ranking.png`
**Nota:** **29 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 2 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T2-07] [P1] Rótulo da 3ª aba truncado ("Melhor Ti...")** — *Tamanho: pequena*
   - **Problema:** Na barra segmentada (`Linha` | `Goleiros` | `🏆 Melhor Ti...`), o ícone de troféu somado ao texto faz `"Melhor Time"` cortar com reticências em `390dp`.
   - **Proposta:** Remover o ícone da aba ou usar rótulo `"Time Ideal"` / `"Seleção"` com padding horizontal reduzido para caber 100% sem corte.
2. **[T2-08] [P2] Pílula de nota no pódio larga demais e inconsistente com o estilo Várzea** — *Tamanho: pequena*
   - **Problema:** Mesma pílula esticada do pódio de Estatísticas (`8.9`, `9.2`, `8.0`); além disso, nas linhas abaixo (4º–6º), a pílula usa raio arredondado fixo mesmo no estilo Várzea (que deveria ser `0dp`).
   - **Proposta:** Centralizar a pílula no pódio com largura compacta e respeitar `tokens.style == AppStyle.varzea ? 0 : 6` no raio das pílulas.
   - **Referência compartilhada:** `COM-04` e `COM-05`.
3. **[T2-09] [P3] Botão `ⓘ` de critério de ordenação pequeno e sem indicação de toque** — *Tamanho: pequena*
   - **Problema:** O ícone `ⓘ` à direita do dropdown `G+A` tem aparência discreta demais e área de toque justa.
   - **Proposta:** Envolver em `IconButton` de `44×44dp` com tooltip `"Entender critérios do ranking"`.

### O que deve ficar
- Hierarquia limpa: abas no topo, ordenação, pódio 2º–1º–3º e lista completa abaixo.
- Botão de compartilhar imagem do ranking no canto superior direito.

---

## 4. Perfil do Jogador (`PlayerDetailScreen`)
**Imagem:** `docs/design/telas/antes/lote2_04_perfil.png`
**Nota:** **25 / 40** *(Aceitável — ruído de ações acima das estatísticas)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 3 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 2 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 2 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 2 |
| 9. Recuperação de erros | 2 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T2-10] [P1] Cinco botões de edição/ação empilhados entre a carta e as estatísticas** — *Tamanho: média*
   - **Problema:** `Mudar foto`, `Editar nome`, `Comparar`, `Atributos` e o cartão inteiro de `Som de Gol` ocupam ~210dp de altura com 3 cores de borda diferentes (cinza, verde, amarelo) antes mesmo da primeira estatística do jogador aparecer.
   - **Proposta:** Deixar apenas `Comparar` como ação principal visível abaixo da carta e agrupar as ações de edição (`Mudar foto`, `Editar nome`, `Atributos`, `Som de Gol`) num botão/menu `"Editar perfil"` (ou ícone lápis na carta/AppBar).
2. **[T2-11] [P1] Pílula "9.4 / 10" em rosa-magenta quebra a regra fixa de cores da pílula de nota** — *Tamanho: pequena*
   - **Problema:** A nota `9.4 / 10` aparece em magenta vibrante (`#E040FB`), contradizendo `AppThemeTokens.ratingPillColor()` (onde `>= 8.5` é azul `#1D4ED8`) e criando ruído visual.
   - **Proposta:** Usar `AppThemeTokens.ratingPillColor(rating)` também na pílula de Nota do App no perfil.
3. **[T2-12] [P2] Título "Nota do App (histórico completo)" quebra em 2 linhas apertadas** — *Tamanho: pequena*
   - **Problema:** Colocar `(histórico completo)` no mesmo tamanho e peso do título faz o texto quebrar em 2 linhas espremidas ao lado da pílula.
   - **Proposta:** Exibir `"Nota do App"` em `15sp` w600 e `"Histórico completo"` como subtítulo em `12sp` `textMuted` logo abaixo.
4. **[T2-13] [P2] Chips de período cortados à direita ("Personal...")** — *Tamanho: pequena*
   - **Problema:** O chip `"Personalizado"` aparece cortado como `"Personal"` na borda direita.
   - **Proposta:** Aplicar fade sutil na borda direita da fileira de chips.
   - **Referência compartilhada:** `COM-03`.

### O que deve ficar
- Carta estilo FIFA como protagonista no topo, com OVR, categoria (`PLATINA`) e os 6 atributos em português (`RIT/FIN/PAS/DRI/DEF/FIS`).
- Indicação transparente `"Em Avaliação (Estreante)"` quando o jogador ainda tem poucos jogos.

---

## 5. Comparação X1 (`PlayerComparisonScreen`)
**Imagem:** `docs/design/telas/antes/lote2_05_comparacao.png`
**Nota:** **29 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 3 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T2-14] [P1] Rótulos "Tática" e "Defesa" do gráfico radar estão de cabeça para baixo** — *Tamanho: pequena*
   - **Problema:** Os dois rótulos inferiores do gráfico radar (`Tática` e `Defesa`) são renderizados rotacionados em 180°, dificultando a leitura.
   - **Proposta:** Ajustar `titlePositionPercentageOffset` e `getTitle` no `RadarChartData` (usando `angle: 0` para todos os rótulos) para que todos os 5 eixos fiquem sempre na horizontal.
2. **[T2-15] [P2] Nome do jogador à direita trunca ("Lucas Mend...") sem opção de trocar o adversário** — *Tamanho: pequena*
   - **Problema:** O cabeçalho `Gabriel Silva VS Lucas Mend...` corta o segundo nome e não mostra indicação visual de se dá para tocar e trocar o jogador comparado.
   - **Proposta:** Exibir primeiro nome + inicial do sobrenome (ou 2 linhas centralizadas abaixo do avatar) e adicionar seta discreta `▾` caso seja selecionável.
3. **[T2-16] [P3] Tabela frente a frente sem barra comparativa visual** — *Tamanho: pequena*
   - **Problema:** Os números verdes indicam quem vence cada linha, mas uma barra horizontal fina proporcional sob cada métrica aceleraria a leitura de relance.
   - **Proposta:** Adicionar barra sutil de proporção (azul vs. laranja, mesmas cores do radar) sob os números principais.

### O que deve ficar
- Comparação visual clara com cores distintas (azul × laranja) no cabeçalho e no gráfico radar.
- Tabela "Estatísticas Frente a Frente" alinhada com algarismos tabulares e destaque verde no vencedor de cada critério.
