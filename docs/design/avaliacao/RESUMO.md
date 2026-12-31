# Resumo da Avaliação de Design — Para o Enzo Marcar

Enzo, avaliamos todas as telas do app (e do site) nos 4 estilos, no modo claro e escuro e nas 3 cores.
Abaixo estão todas as sugestões de melhoria **em português simples**, organizadas da **mais importante** para a **menos importante**.

**Como usar:** marque `[x]` só no que você quiser aplicar na Onda 3. O que ficar desmarcado não será tocado.

---

## Propostas de Configurações (C1 a C6 — de `docs/ONDAS_SWARM.md`)

*(Nenhuma delas muda o que fica salvo no celular nem o comportamento das regras; é só organização e clareza.)*

- [ ] **C1** *(média)* — Dividir a tela de **Configurações** em 4 grupos claros: **Partida**, **Aparência**, **Grupo**, **Segurança e dados** (hoje tem 7 itens misturados no topo).
- [ ] **C2** *(pequena)* — Colocar dentro do grupo **Partida**: goleiro obrigatório, fila equilibrada, timer de proteção, campo horizontal, formato do campo, uniformes e formações táticas.
- [ ] **C3** *(pequena)* — Trocar o campo de digitar **"Máximo de coringas por time"** por botões **−** e **+** (igual já existe na janela rápida da partida).
- [ ] **C4** *(pequena)* — Organizar a tela de **criar e editar pelada** em 3 blocos: **Básico**, **Partida**, **Coringa**.
- [ ] **C5** *(pequena)* — Trocar o título *"Comportamentos Padrão da Partida"* por **"Regras da partida"**, com aviso curto de que valem para todas as peladas deste celular.
- [ ] **C6** *(pequena)* — Quando o **coringa** estiver ligado, mostrar uma frase curta explicando como ele funciona.

---

## Prioridade Alta (P1 — atrapalham o uso ou a leitura)

- [ ] **T3-10** *(pequena)* — **Janela de Configurações da Partida:** os botões de liga/desliga (switches) quando estão ligados ficam todos azuis sem a bolinha branca aparecer. Corrigir para herdar o tema padrão (bolinha branca bem visível).
- [ ] **T1-12** *(média)* — **Partida (campo tático):** os nomes *"TIME VERMELHO"* e *"TIME BRANCO"* no topo do gramado ficam por baixo das cartas dos jogadores. Mover essa faixa para fora (acima) do gramado.
- [ ] **T1-13** *(pequena)* — **Partida (placar no topo):** *"Time Ver..."* e *"Time Bran..."* ficam cortados no celular. Usar nomes curtos (*"Vermelho"* / *"Branco"*) para caber inteiro.
- [ ] **ES-01** *(pequena)* — **Modo Claro (Suave e Várzea):** o nome dourado do 1º lugar no pódio fica quase ilegível no fundo claro/creme. Escurecer o tom de ouro no modo claro para dar leitura no sol.
- [ ] **T2-07** *(pequena)* — **Ranking da Pelada:** a 3ª aba aparece cortada (*"Melhor Ti..."*). Ajustar o rótulo/espaço para caber inteiro sem reticências.
- [ ] **T2-10** *(média)* — **Perfil do Jogador:** hoje tem 5 botões grandes de edição (foto, nome, comparar, atributos, som de gol) antes das estatísticas. Deixar só **Comparar** em destaque e juntar os de edição em um botão *"Editar perfil"*.
- [ ] **COM-05 / T2-11 / ES-02** *(pequena)* — **Pílula de nota (Ranking, Estatísticas e Perfil):** usar sempre a cor padrão da nota (tirar o rosa/magenta fixo do Perfil) e deixar a pílula com cantos retos no estilo **Várzea**.
- [ ] **T2-01** *(média)* — **Estatísticas:** reduzir de 5 para no máximo 3 linhas de filtros antes do pódio, para o 1º lugar aparecer mais rápido sem rolar.
- [ ] **T2-14** *(pequena)* — **Comparação X1:** os nomes *"Tática"* e *"Defesa"* no gráfico radar estão de cabeça para baixo. Deixar todos os 5 nomes na horizontal.
- [ ] **T3-01** *(pequena)* — **Histórico:** o botão de apagar tudo (lixeira) está branco e colado no botão de baixar imagem. Mover a lixeira para um menu `⋮` (ou destacar em vermelho afastado) para evitar clique sem querer.
- [ ] **T1-04** *(pequena)* — **Lista de Peladas:** colocar um selo verde discreto **"Em andamento"** na pelada aberta, para diferenciar na hora das peladas já finalizadas.

---

## Prioridade Média (P2 — incomodam, mas dá para usar)

- [ ] **COM-01 / T1-01 / T4-12** *(pequena)* — **Barra inferior (App e Site):** mostrar o nome embaixo de todos os 4 ícones (*Início, Peladas, Jogadores, Estatísticas*) o tempo todo, não só na aba aberta.
- [ ] **COM-02 / T1-07 / T1-19** *(pequena)* — **Aba Chegada:** dar espaço extra no fim da lista para o botão `+` nunca ficar em cima dos três pontinhos `⋮` do último jogador.
- [ ] **COM-03 / T1-10 / T2-02 / T2-13** *(pequena)* — **Chips de filtro horizontais (Jogadores, Estatísticas, Perfil):** colocar um sombreado leve na borda direita para mostrar que dá para arrastar para o lado.
- [ ] **COM-04 / T2-03 / T2-08** *(pequena)* — **Pódio (Ranking e Estatísticas):** deixar a pílula de nota compacta e centralizada (em vez de esticar a coluna inteira quase encostando nas vizinhas).
- [ ] **T1-14** *(pequena)* — **Campo tático (mini-cartas):** a bolinha colorida do time fica em cima do número de OVR da carta. Mover a bolinha para não tampar o número.
- [ ] **T1-15** *(pequena)* — **Aba Partida:** aproveitar melhor o espaço vazio abaixo do campo (mostrar resumo dos últimos lances ou botões rápidos no alcance do polegar).
- [ ] **T1-17** *(pequena)* — **Aba Próximos:** não mostrar tempos gigantes tipo *"No banco há 257h16"* quando a pelada foi criada em outro dia (ocultar acima de 12h).
- [ ] **T1-09** *(média)* — **Tela de Jogadores:** na visão de cartas em ordem alfabética, colocar 2 cartas lado a lado sem deixar meio espaço vazio a cada letra nova.
- [ ] **T1-02 / T4-13** *(pequena)* — **Início (App e Site):** quando ainda não houver jogadores com mínimo de jogos na temporada, trocar *"(0 ativos na temporada)"* por *"no elenco do grupo"*.
- [ ] **T1-05** *(pequena)* — **Sessões:** botão de criar pelada com rótulo **"+ Nova pelada"** e sem borda preta sobrando.
- [ ] **T1-08** *(pequena)* — **Painel da Pelada:** alinhar o nome da aba inferior *"Campo"* com *"Partida"* para não confundir quem usa pela primeira vez.
- [ ] **T2-12** *(pequena)* — **Perfil:** colocar *"Histórico completo"* como subtítulo menor abaixo de *"Nota do App"*, evitando quebrar o título em 2 linhas apertadas.
- [ ] **T2-15** *(pequena)* — **Comparação X1:** evitar cortar o nome do 2º jogador no topo (*"Lucas Mend..."*).
- [ ] **T3-02** *(pequena)* — **Histórico:** trocar os dois ícones parecidos de seta para baixo (`↓` e `⬇`) por ícones distintos (ordenar e compartilhar, igual ao Ranking).
- [ ] **T3-04** *(pequena)* — **Editar Partida:** destacar melhor o botão **SALVAR** no topo quando houver mudança pronta para gravar.
- [ ] **T3-05** *(pequena)* — **Editar Partida:** trocar o emoji de luva do goleiro por ícone vetorial `GK` com destaque claro quando selecionado.
- [ ] **T3-07** *(pequena)* — **Janela de ações do jogador em campo:** dar destaque principal ao botão **Gol** (separado de *Gol contra* e cartões) para evitar toque errado na correria.
- [ ] **T3-11** *(pequena)* — **Janela de Configurações da Partida:** dividir as 8 opções em 2 blocos (*Visual do campo* e *Regras desta pelada*).
- [ ] **T3-13** *(pequena)* — **Janela de Fim de Partida:** adicionar um botão explícito **"Cancelar"** (ou `×` no topo) para voltar ao jogo se tocou sem querer.
- [ ] **T4-02** *(pequena)* — **Configurações:** tirar *"Admin & Debug Cache"* da 2ª posição da tela e mover para o fim do bloco *Segurança e dados*.
- [ ] **T4-04** *(pequena)* — **Backup (.db) no Peladex:** deixar *"Importar banco"* com estilo de contorno/atenção diferente de *"Exportar banco"* (já que importar substitui os dados).
- [ ] **T4-05** *(pequena)* — **Customizações (Troféus):** usar a cor do tema ativo no lugar do amarelo fixo na aba e no botão *"Criar Primeiro Troféu"*.
- [ ] **T4-06** *(pequena)* — **Solicitações de entrada:** mostrar *"Jogador sem nome"* caso algum pedido venha sem nome, em vez de deixar o cartão em branco.
- [ ] **T4-07** *(pequena)* — **Gerenciar Temporadas:** afastar o botão de excluir (lixeira) do botão de editar (lápis) para evitar toque acidental.
- [ ] **ES-03** *(pequena)* — **Estilo Estádio:** aplicar caixa alta também nos títulos de `AppBar` (como na tela de Partida) para combinar com o resto do estilo.
- [ ] **ES-04** *(pequena)* — **Estilo Várzea:** reduzir o título principal de `26` para `22` na fonte *Archivo Black* para evitar quebrar *"RANKING DA PELADA"* em 2 linhas.

---

## Prioridade Baixa (P3 — acabamento fino)

- [ ] **COM-06 / T3-08 / T3-09 / T3-12** *(pequena)* — Colocar a barrinha cinza no topo (alça de arrastar) em todas as janelas que sobem de baixo na Partida.
- [ ] **T1-03** *(pequena)* — Garantir área de toque confortável (`48×48`) e dica (tooltip) nos 3 ícones do topo da tela Início.
- [ ] **T1-06** *(pequena)* — Melhorar o contraste da bolinha `+7` na lista de peladas.
- [ ] **T1-11** *(pequena)* — Escurecer o ícone `⋮` dentro da carta dourada na tela de Jogadores.
- [ ] **T1-16** *(pequena)* — Compactar os 5 botões de formação (`2-2-1`, `2-1-2`...) na aba Partida em um único botão compacto `Formação: 2-2-1 ▾`.
- [ ] **T1-18** *(pequena)* — Colocar legenda curta no topo da aba Próximos: *"Segure e arraste para mudar a ordem"*.
- [ ] **T1-20** *(pequena)* — Na aba Chegada, trocar a bolinha azul `1` do avatar pela ordem de chegada (`1º`, `2º`...) e mostrar jogos por escrito.
- [ ] **T2-04** *(pequena)* — Em Estatísticas, encurtar *"Classificação Geral"* para não quebrar em 2 linhas apertadas.
- [ ] **T2-06** *(pequena)* — Em Estatísticas, encurtar a aba *"Times & Parcerias"* para *"Times"* (evita corte com fonte grande).
- [ ] **T2-09** *(pequena)* — Aumentar área de toque do botão `ⓘ` de critérios no Ranking.
- [ ] **T2-16** *(pequena)* — Adicionar barrinha visual de comparação (azul × laranja) sob os números na tela X1.
- [ ] **T3-03** *(pequena)* — No resumo do Histórico, alinhar as 5 colunas em 1 linha (*Vit. Verm.*, *Vit. Br.*).
- [ ] **T3-06** *(pequena)* — Destacar em amarelo de atenção o aviso quando o placar manual divergir dos lances em Editar Partida.
- [ ] **T3-14** *(pequena)* — Garantir que *"Sai:"* e *"Fica:"* nunca apareçam duplicados na janela de Fim de Partida.
- [ ] **T4-08** *(pequena)* — Corrigir singular/plural em Formações (*"1 defensor"*, *"1 meia"*, *"1 atacante"*).
- [ ] **T4-09** *(pequena)* — Adicionar busca na tela de Gerenciar Membros quando o grupo tiver muitos jogadores.
- [ ] **T4-10** *(pequena)* — Adicionar botão **Colar** e exemplo no campo de código da tela Entrar em um Grupo.
- [ ] **T4-11** *(pequena)* — Trocar o texto *"Girar link"* por **"Gerar novo link"** na tela Link do Site.
- [ ] **ES-05** *(pequena)* — No tema Vermelho da tela de Partida, colocar o ícone da camisa ao lado de *"Sequência: 1"* para separar melhor a cor do tema da cor do time.

---

## Suposições anotadas durante a avaliação
1. Plataforma de referência considerada: **Android** (`390×844dp`, densidade 2x), uso com uma mão na beira da quadra (sol e noite).
2. Estilo **Várzea** usa `Archivo Black` no peso nativo (`w400`, único peso da família) para manter nitidez sem negrito artificial; **Estádio** usa `Barlow Condensed` (Regular/SemiBold/Bold/BoldItalic) com `Inter` no corpo; **Suave** usa `Plus Jakarta Sans` em títulos e corpo; **Súmula** permanece intacto (`Oswald` + `Inter`).
3. Nenhuma tela fora do escopo foi alterada nesta onda (apenas fontes/temas, docs e gerador de capturas).
4. Telas propositalmente fora da avaliação: **Draft** e **Admin & Debug Cache**.
