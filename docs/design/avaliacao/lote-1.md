# Avaliação de Design — Lote 1 (Fluxo Principal e Partida)

- **Método:** Impeccable Critique — Avaliação A (plataforma nativa `android`, referência `390×844dp` @ 2x, dados fictícios em `docs/design/telas/antes/`).
- **Escopo:** Início, Sessões (Peladas), Painel da Pelada, Jogadores e as três abas da Partida (`CHEGADA`, `PARTIDA`, `PRÓXIMOS`).
- **Nota técnica sobre as capturas:** Em ambiente Linux headless, emojis nativos (`⚽`, `👟`, `🔥`) aparecem como blocos monocromáticos nas imagens de teste; isso é limitação do renderizador de teste e não entra como defeito do app.

---

## 1. Início (`GroupDashboardScreen` / `HomeDashboardScreen`)
**Imagem:** `docs/design/telas/antes/lote1_01_inicio.png`
**Nota:** **30 / 40** *(Bom — sólido, com melhorias pontuais)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T1-01] [P2] Barra inferior sem rótulo nas abas inativas** — *Tamanho: pequena*
   - **Problema:** Na barra inferior (`NavigationBar`), apenas a aba ativa ("Início") exibe texto; as outras três abas (Peladas, Jogadores, Estatísticas) mostram só o ícone, exigindo memória do usuário na primeira visita.
   - **Proposta:** Exibir o rótulo curto em todas as 4 abas (`labelBehavior: NavigationDestinationLabelBehavior.alwaysShow`).
   - **Referência compartilhada:** `COM-01`.
2. **[T1-02] [P2] Subtítulo "(0 ativos na temporada)" gera estranheza quando há 12 jogadores** — *Tamanho: pequena*
   - **Problema:** O cartão "Jogadores" mostra `12` e logo abaixo `(0 ativos na temporada)` quando os jogos ainda não atingiram o mínimo da temporada, podendo dar a impressão de erro nos dados.
   - **Proposta:** Quando ativos = 0 e total > 0, mostrar "no elenco do grupo" ou "ativos após 1ª pelada" em vez de "0 ativos".
3. **[T1-03] [P3] Ações do topo sem dica visual clara de destino** — *Tamanho: pequena*
   - **Problema:** Os 3 ícones no topo direito (sino, boneco de perfil, engrenagem) ficam próximos e sem separação visual entre ação pessoal (meu perfil/notificações) e configuração do grupo.
   - **Proposta:** Garantir `tooltip` claro nos 3 ícones e espaçamento mínimo de 48×48dp em cada alvo de toque.

### O que deve ficar
- Cartão de boas-vindas com nome do jogador e data da última pelada.
- Grade 2×2 de resumo geral (`Partidas jogadas`, `Sessões jogadas`, `Jogadores`, `Gols marcados`) com números grandes e legíveis.
- Blocos "Atualizações Recentes" e "Destaque do mês" com mensagem clara quando há poucos jogos.

---

## 2. Sessões / Peladas (`SessionsScreen`)
**Imagem:** `docs/design/telas/antes/lote1_02_sessoes.png`
**Nota:** **29 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 2 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T1-04] [P1] Status da pelada ("Em andamento" vs. "Finalizada") não aparece no cartão** — *Tamanho: pequena*
   - **Problema:** Pelada #18 (em andamento) e Pelada #17 (finalizada) têm aparência visual quase idêntica no cartão, dificultando identificar rapidamente qual pelada está aberta na beira da quadra.
   - **Proposta:** Adicionar uma tag discreta "AO VIVO" / "Em andamento" com cor semântica verde (`tokens.success`) no cartão da sessão ativa.
2. **[T1-05] [P2] Botão flutuante (`+`) sem rótulo e com borda preta grossa sobrando** — *Tamanho: pequena*
   - **Problema:** O FAB de criar pelada tem apenas `+` sem texto ("Nova pelada") e herda uma sombra/contorno escuro que destoa do estilo plano do Súmula.
   - **Proposta:** Usar `FloatingActionButton.extended` com ícone `+` e rótulo "Nova pelada" (ou alinhar elevação ao estilo ativo).
3. **[T1-06] [P3] Avatares empilhados no cartão com contraste baixo no círculo "+7"** — *Tamanho: pequena*
   - **Problema:** O último círculo `+7` usa fundo muito próximo ao do cartão, perdendo destaque.
   - **Proposta:** Aplicar borda `1dp` em `tokens.border` e texto em `tokens.textPrimary` no indicador `+N`.

### O que deve ficar
- Agrupamento por mês (`DEZEMBRO 2026`) claro e escaneável.
- Cartão limpo com nome da pelada, data, formato (`5×5`), prévia dos jogadores presentes e menu `⋮`.

---

## 3. Painel da Pelada (`TournamentDashboardScreen`)
**Imagem:** `docs/design/telas/antes/lote1_03_painel_pelada.png`
**Nota:** **29 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 2 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T1-07] [P2] FAB `+` sobrepõe o menu `⋮` do último jogador visível na lista** — *Tamanho: pequena*
   - **Problema:** Na aba `CHEGADA` dentro do painel da pelada, o botão flutuante `+` fica exatamente em cima do ícone `⋮` do jogador no fim da tela, causando toques acidentais ao tentar abrir o menu daquele jogador.
   - **Proposta:** Adicionar `padding: EdgeInsets.only(bottom: 84)` na lista da aba Chegada para permitir rolar o último item acima do FAB.
   - **Referência compartilhada:** `COM-02`.
2. **[T1-08] [P2] Dois níveis de abas simultâneos (superior `CHEGADA/PARTIDA/PRÓXIMOS` + inferior `Campo/Ranking/Histórico`)** — *Tamanho: pequena*
   - **Problema:** A combinação de barra de abas superior + barra inferior funciona bem, mas o título da aba inferior "Campo" não bate exatamente com o nome da aba interna "PARTIDA", gerando pequena ambiguidade para quem usa pela primeira vez.
   - **Proposta:** Manter a navegação em 2 níveis (é rápida na quadra), mas alinhar o rótulo inferior para "Jogo" ou "Partida" e destacar claramente a linha separadora da barra inferior.

### O que deve ficar
- Barra inferior dedicada da pelada (`Campo`, `Ranking`, `Histórico`) sempre acessível com o polegar.
- Placar e cronômetro persistentes no topo enquanto alterna entre Chegada, Partida e Próximos.

---

## 4. Jogadores (`PlayersScreen`)
**Imagem:** `docs/design/telas/antes/lote1_04_jogadores.png`
**Nota:** **28 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 3 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 2 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T1-09] [P2] Modo grade em ordem alfabética gera uma carta por linha quando há 1 jogador por letra** — *Tamanho: média*
   - **Problema:** Agrupar por inicial (`A`, `B`, `C`) em cartas grandes ocupa metade da tela vazia à direita de cada carta, exigindo rolagem longa para achar jogadores.
   - **Proposta:** Exibir grade 2 colunas contínua na visualização por cartas (mantendo a ordenação A–Z sem quebrar a linha a cada letra), ou deixar os divisores de letra apenas no modo lista.
2. **[T1-10] [P2] Chips de filtro horizontal cortados à direita sem dica de rolagem** — *Tamanho: pequena*
   - **Problema:** O chip `"Com e..."` aparece cortado na borda direita sem gradiente ou indicação de que a fileira rola horizontalmente.
   - **Proposta:** Aplicar fade sutil na borda direita da fileira de filtros horizontais.
   - **Referência compartilhada:** `COM-03`.
3. **[T1-11] [P3] Ícone `⋮` dentro da carta dourada tem baixo contraste** — *Tamanho: pequena*
   - **Problema:** Os três pontinhos no canto superior direito da carta ficam em cinza claro sobre fundo dourado, quase invisíveis.
   - **Proposta:** Usar a mesma cor escura da tipografia da carta (`#2B2110`) no ícone `⋮` com área de toque de pelo menos 36×36dp.

### O que deve ficar
- Busca rápida no topo + alternância clara entre ordenação alfabética e por nível.
- Cartas com siglas em português (`RIT/FIN/PAS/DRI/DEF/FIS`) e botão de alternar grade/lista.

---

## 5. Partida — Aba `PARTIDA` (`MatchScreen`)
**Imagem:** `docs/design/telas/antes/lote1_05_partida_aba_jogo.png`
**Nota:** **24 / 40** *(Aceitável — ajustes críticos de legibilidade no campo)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 3 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 2 |
| 5. Prevenção de erros | 2 |
| 6. Reconhecimento vs. memória | 2 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 2 |
| 9. Recuperação de erros | 2 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T1-12] [P1] Rótulos "TIME VERMELHO" e "TIME BRANCO" atropelam as cartas dos jogadores no campo tático** — *Tamanho: média*
   - **Problema:** No campo tático horizontal com cards, as pílulas `"TIME VERMELHO"` e `"TIME BRANCO"` no topo do gramado ficam por baixo/atrás das cartas dos atacantes (`Gabriel S...`, `Rafael C...`, `Felipe Sa...`, `Diego Fer...`), deixando o texto ilegível e poluindo o topo do campo.
   - **Proposta:** Mover a barra de identificação dos dois times e o botão de zoom para fora (logo acima) da moldura do gramado, deixando o retângulo do campo 100% livre para os jogadores.
2. **[T1-13] [P1] Nomes dos times truncam no placar ("Time Ver..." / "Time Bran...")** — *Tamanho: pequena*
   - **Problema:** Em `390dp`, o cabeçalho do placar não tem largura suficiente para `"Time Vermelho"` e `"Time Branco"` ao lado das camisas e do placar gigante, cortando os dois nomes.
   - **Proposta:** Usar rótulos curtos no placar (`Vermelho` / `Branco`, ou o nome curto do uniforme) para caber sem reticências em `390dp`.
3. **[T1-14] [P2] Bolinha indicadora de time sobrepõe o número OVR nas mini-cartas do campo** — *Tamanho: pequena*
   - **Problema:** O pequeno círculo colorido no canto superior esquerdo de cada mini-carta do campo fica exatamente em cima do número de OVR (`84`, `76`, etc.), tornando o número ilegível.
   - **Proposta:** Posicionar o indicador de time na borda da carta ou fora do número de OVR (ex.: canto superior direito ou barra inferior).
4. **[T1-15] [P2] Grande área vazia abaixo do campo antes da barra do último lance** — *Tamanho: pequena*
   - **Problema:** Entre o fim do campo tático e o painel de lances no rodapé sobram ~140dp vazios, enquanto o botão de encerrar/ações da partida não está imediatamente visível nessa dobra.
   - **Proposta:** Aproveitar esse espaço para mostrar os últimos 2–3 lances em resumo ou os botões rápidos de controle da partida (Encerrar / Trocar goleiro) no alcance do polegar.
5. **[T1-16] [P3] Cinco botões de formação (`2-2-1`, `2-1-2`, ...) competem com o seletor `Campo tático / Lista`** — *Tamanho: pequena*
   - **Problema:** A fileira de formações ocupa altura permanente mesmo durante o jogo rolando, quando a formação raramente muda.
   - **Proposta:** Transformar o seletor de formação em um chip compacto único (`Formação: 2-2-1 ▾`) alinhado à direita da linha `Sequência: 1`.

### O que deve ficar
- Placar central com algarismos tabulares grandes, cronômetro e botão Play verde de fácil acesso.
- Alternância rápida entre `Campo tático` e `Lista`.
- Painel deslizável de lances no rodapé com o último evento visível.

---

## 6. Partida — Aba `PRÓXIMOS` (`MatchScreen`)
**Imagem:** `docs/design/telas/antes/lote1_06_partida_aba_proximos.png`
**Nota:** **31 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 3 |
| 3. Controle e liberdade | 4 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 4 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T1-17] [P2] Tempo "No banco há 257h16" quando a pelada foi criada em outro dia/horário** — *Tamanho: pequena*
   - **Problema:** Quando a sessão não tem horário de início recente ou foi retomada depois, o contador de espera no banco mostra centenas de horas (`257h16`), confundindo quem olha a fila.
   - **Proposta:** Limitar ou ocultar o tempo de espera quando passar de 12h (mostrar apenas `0 jogos` ou `aguardando`), mantendo o cálculo exato durante a pelada real.
2. **[T1-18] [P3] Sem subtítulo curto explicando que dá para arrastar a fila** — *Tamanho: pequena*
   - **Problema:** O ícone `=` à direita indica arrastar para reordenar, mas usuários novos podem não perceber sem uma legenda curta no topo da aba.
   - **Proposta:** Adicionar linha discreta no topo: `"Fila de espera · segure e arraste para mudar a ordem"`.

### O que deve ficar
- Destaque azul no `#1` (próximo a entrar), número grande de posição e alça `=` para reordenar rapidamente.

---

## 7. Partida — Aba `CHEGADA` (`MatchScreen`)
**Imagem:** `docs/design/telas/antes/lote1_07_partida_aba_chegada.png`
**Nota:** **30 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 4 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 2 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T1-19] [P2] FAB `+` cobre o menu `⋮` do último jogador da lista** — *Tamanho: pequena*
   - **Problema:** Mesmo conflito da tela do Painel da Pelada: sem margem inferior extra na lista, o botão `+` fica em cima do `⋮` do último item.
   - **Proposta:** Adicionar `padding` inferior de `84dp` no `ListView` da aba Chegada.
   - **Referência compartilhada:** `COM-02`.
2. **[T1-20] [P3] Selo azul minúsculo `1` no canto do avatar não é autoexplicativo** — *Tamanho: pequena*
   - **Problema:** O badge azul `1` no canto inferior direito do avatar indica número de jogos (ou ordem/status), mas sem legenda pode ser confundido com a ordem de chegada (todos aparecem com `1`).
   - **Proposta:** Mostrar a posição de chegada à esquerda (`1º`, `2º`, `3º`) e exibir jogos apenas como texto secundário claro (ex.: `"1 jogo"`).

### O que deve ficar
- Barra de resumo clara no topo (`12/15 chegaram | 2 Times | Restam 2`).
- Cartões limpos com nome, caixa de OVR e menu de ações `⋮`.
