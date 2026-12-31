# Avaliação de Design — Lote 3 (Histórico, Edição e Janelas da Partida)

- **Método:** Impeccable Critique — Avaliação A (plataforma nativa `android`, referência `390×844dp` @ 2x, dados fictícios em `docs/design/telas/antes/`).
- **Escopo:** Histórico (`HistoryScreen`), Editar Partida (`EditMatchScreen`) e Janelas da Partida (`showInGameOptionsSheet`, `showSubstitutePlayerSheet`, `showMatchSettingsSheet`, `MatchFinishConfirmationDialog`).

---

## 1. Histórico (`HistoryScreen`)
**Imagem:** `docs/design/telas/antes/lote3_01_historico.png`
**Nota:** **31 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 4 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 2 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 3 |

### Problemas (máx. 5)
1. **[T3-01] [P1] Ícone de apagar histórico (`🗑`) colado nos ícones neutros e sem cor de alerta** — *Tamanho: pequena*
   - **Problema:** Na barra superior aparecem 3 ícones brancos idênticos lado a lado (`↓` ordenar, `⬇` baixar imagem, `🗑` limpar tudo). O ícone de apagar fica ao lado do de baixar, sem diferenciação visual de ação destrutiva, facilitando toque acidental.
   - **Proposta:** Mover "Limpar histórico" para um menu `⋮` (ou dar cor `tokens.error` com confirmação clara) e manter apenas ações seguras visíveis direto na barra.
2. **[T3-02] [P2] Dois ícones de seta para baixo (`↓` e `⬇`) na barra superior são fáceis de confundir** — *Tamanho: pequena*
   - **Problema:** Ordenação (`↓`) e download/compartilhar (`⬇`) usam setas para baixo muito parecidas e sem rótulo.
   - **Proposta:** Trocar o ícone de ordenação para `Icons.swap_vert` e o de compartilhar para `Icons.share` (igual ao `RankingScreen`, garantindo consistência).
3. **[T3-03] [P3] Rótulo "vit. Vermelho" quebra em 2 linhas no card de resumo** — *Tamanho: pequena*
   - **Problema:** Na fileira de 5 colunas do resumo (`2 jogos`, `8 gols`, `1 vit. Vermelho`, `1 empates`, `0 vit. Branco`), apenas `vit. Vermelho` quebra em 2 linhas, desalinhando a base dos textos.
   - **Proposta:** Usar rótulos curtos e uniformes (`Jogos`, `Gols`, `Vit. Verm.`, `Empates`, `Vit. Br.`) para manter todas as 5 colunas alinhadas em 1 linha.

### O que deve ficar
- Cartão de resumo da pelada no topo com artilheiro e garçom.
- Cartões de jogo limpos (`JOGO 2`, horário, duração, placar central tabular, goleiros, artilheiros com `ass.` abaixo e seta para expandir escalação completa).

---

## 2. Editar Partida (`EditMatchScreen`)
**Imagem:** `docs/design/telas/antes/lote3_02_editar_partida.png`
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
1. **[T3-04] [P2] Botão "SALVAR" no topo parece desabilitado (baixo contraste)** — *Tamanho: pequena*
   - **Problema:** O texto `SALVAR` no canto superior direito aparece em cinza apagado mesmo quando o usuário precisa saber claramente onde confirmar a edição.
   - **Proposta:** Quando houver alterações pendentes, destacar `SALVAR` como `FilledButton` compacto com `tokens.accent` e `tokens.onAccent`; quando não houver alterações, manter o estado desabilitado mais explícito.
2. **[T3-05] [P2] Ícone de goleiro em cada linha da escalação não tem rótulo/indicação óbvia** — *Tamanho: pequena*
   - **Problema:** O quadrado com emoji de luva ao lado dos 3 pontinhos só mostra uma borda laranja quando ativo; quem entra pela primeira vez pode não saber que tocar nele alterna o goleiro.
   - **Proposta:** Trocar o emoji por ícone vetorial `Icons.sports_handball` (ou `GK` compacto) com fundo preenchido suave quando ativo e `tooltip: 'Definir goleiro'`.
3. **[T3-06] [P3] Aviso "Placar manual · os lances somam 2 × 1" sem cor de atenção** — *Tamanho: pequena*
   - **Problema:** A divergência entre placar manual (`3 × 1`) e soma dos lances (`2 × 1`) está em cinza apagado, podendo passar despercebida antes de salvar.
   - **Proposta:** Destacar o aviso em `tokens.warning` com ícone de alerta discreto quando o placar divergir dos lances.

### O que deve ficar
- Separação clara em duas abas (`Escalações` e `Lances (4)`).
- Placar editável com botões `−` e `+` grandes e opção explícita "Ajustar à mão".
- Lista de jogadores por time com contagem de lances e botão `+ Adicionar jogador`.

---

## 3. Janela: Ações do Jogador em Campo (`showInGameOptionsSheet`)
**Imagem:** `docs/design/telas/antes/lote3_03_janela_opcoes_jogador.png`
**Nota:** **32 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 4 |
| 7. Flexibilidade e eficiência | 4 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T3-07] [P2] "Gol" tem o mesmo peso visual que "Gol contra" e "Vermelho"** — *Tamanho: pequena*
   - **Problema:** Todas as ações são `ActionChip` do mesmo tamanho; na beira da quadra, "Gol" (ação mais frequente do jogo) fica junto de "Gol contra", aumentando chance de toque errado.
   - **Proposta:** Dar destaque de botão principal ao "Gol" (primeira linha) e agrupar cartões/gol contra e substituição/coringa em linhas separadas.
2. **[T3-08] [P3] Falta alça superior (drag handle) no bottom sheet** — *Tamanho: pequena*
   - **Problema:** Não há a barrinha cinza padrão de bottom sheet no topo indicando que pode arrastar para fechar.
   - **Proposta:** Adicionar `showDragHandle: true` (ou barrinha padronizada de `36×4dp`) em todos os bottom sheets da partida.
   - **Referência compartilhada:** `COM-06`.

### O que deve ficar
- Linguagem direta, ícones claros com cores semânticas corretas (verde Gol, amarelo Cartão, vermelho Expulsão) e fechamento imediato ao tocar.

---

## 4. Janela: Substituir Jogador (`showSubstitutePlayerSheet`)
**Imagem:** `docs/design/telas/antes/lote3_04_janela_substituir.png`
**Nota:** **34 / 40** *(Bom — excelente fluxo em 1 toque)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 4 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 4 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 4 |
| 7. Flexibilidade e eficiência | 4 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T3-09] [P3] Falta alça superior (drag handle) e subtítulo indicando ação imediata** — *Tamanho: pequena*
   - **Problema:** O usuário de primeira viagem não sabe se tocar no nome substitui na hora ou abre outra confirmação.
   - **Proposta:** Adicionar alça superior (`COM-06`) e subtítulo curto `"Toque em quem vai entrar no lugar"`.

### O que deve ficar
- Fluxo em 1 toque estilo Sofascore, ordem numérica da fila (`1`, `2`), seta verde de entrada e opção separada `"Apenas tirar de campo"` em vermelho no rodapé.

---

## 5. Janela: Configurações da Partida (`showMatchSettingsSheet`)
**Imagem:** `docs/design/telas/antes/lote3_05_janela_config_partida.png`
**Nota:** **23 / 40** *(Aceitável — bug visual visível nos switches)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 1 |
| 2. Linguagem do usuário | 3 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 2 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 2 |
| 9. Recuperação de erros | 2 |
| 10. Ajuda contextual | 1 |

### Problemas (máx. 5)
1. **[T3-10] [P1] Switches ligados estão sem bolinha (thumb) visível — pílula azul chapada** — *Tamanho: pequena*
   - **Problema:** Nos 5 switches ligados (`Campo tático ou lista`, `Usar cards no campo tático`, `Obrigatório ter goleiro`, `Timer de proteção`, `Fila equilibrada`), o círculo interno (`thumb`) está com a mesma cor azul do fundo (`track`), desaparecendo visualmente e deixando difícil saber se o botão está ligado ou travado.
   - **Proposta:** Remover a sobrescrita manual de `activeColor`/`activeTrackColor` nos `SwitchListTile` deste sheet para herdar o `switchTheme` do `AppTheme` (onde `thumbColor` selecionado é `tokens.onAccent` branco sobre `tokens.accent`, como já funciona corretamente em `Gerenciar Membros`).
2. **[T3-11] [P2] Oito opções seguidas sem divisão por assunto** — *Tamanho: pequena*
   - **Problema:** Mistura opções visuais do campinho (3 primeiras) com regras do jogo (goleiro, timer, fila equilibrada, coringa) numa lista única longa.
   - **Proposta:** Separar em 2 subtítulos curtos dentro do sheet: `"Visual do campo"` e `"Regras desta pelada"`.
3. **[T3-12] [P3] Falta alça superior (drag handle) e botão "Fechar"** — *Tamanho: pequena*
   - **Problema:** O sheet ocupa quase toda a altura da tela sem alça superior nem botão `×` no cabeçalho.
   - **Proposta:** Adicionar alça superior (`COM-06`) e botão `×` à direita de `"Configurações da Partida"`.

### O que deve ficar
- Descrições claras abaixo de cada opção explicando o efeito de ligado vs. desligado.
- Controle `− 1 +` para `"Máximo de coringas por time"` (excelente padrão que inspirou a proposta C3 nas Configurações gerais).

---

## 6. Janela: Fim de Partida (`MatchFinishConfirmationDialog`)
**Imagem:** `docs/design/telas/antes/lote3_06_janela_fim_partida.png`
**Nota:** **33 / 40** *(Bom — muito claro e seguro)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 4 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 2 |
| 4. Consistência e padrões | 4 |
| 5. Prevenção de erros | 4 |
| 6. Reconhecimento vs. memória | 4 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T3-13] [P2] Falta botão explícito "Cancelar / Voltar ao jogo"** — *Tamanho: pequena*
   - **Problema:** Na base do diálogo existem apenas `"Alterar na Mão"` e `"Confirmar"`. Se o organizador tocou em encerrar por engano, precisa adivinhar que tocar fora ou usar o botão Voltar do Android cancela.
   - **Proposta:** Adicionar um botão `TextButton("Cancelar")` discreto abaixo ou um ícone `×` no canto superior direito do diálogo.
2. **[T3-14] [P3] Rótulos "Sai:" e "Fica:" podem duplicar prefixo se o resumo já vier com "Sai:"** — *Tamanho: pequena*
   - **Problema:** A linha monta `Sai: <leavingSummary>`; se o texto já contiver o prefixo, aparece `"Sai: Sai: ..."`.
   - **Proposta:** Garantir que o prefixo nunca se repita (ou manter apenas o rótulo fixo do widget).

### O que deve ficar
- Placar final bem grande no topo, caixa destacada com a regra padrão (`PADRÃO`), resumo legível de `Sai`, `Fica` e `Entra`, checkbox de descanso dos coringas e botões equivalentes `"Alterar na Mão"` e `"Confirmar"`.
