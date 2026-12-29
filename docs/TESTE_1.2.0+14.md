# Checklist de teste, versão 1.2.0+14

APKs em `apks/1.2.0+14/` (use os `arm64-v8a`).

> **ATENÇÃO:** o app pessoal grava no Supabase de PRODUÇÃO do grupo. Use uma pelada de teste e jogadores de teste (nomes como "ZZ Teste 1"). Os itens marcados com 🔴 mudam dados reais. Antes de instalar: sem partida pendente de envio e backup do Peladex exportado.

## App pessoal

### Ranking de goleiros
- [ ] Ranking da Pelada > Goleiros: o número grande do pódio e da lista muda com "Ordenar por" (Nota, Jogos, Clean Sheets, Gols Sofridos, Gols, Assistências), com o rótulo certo.
- [ ] Ordenar por Gols Sofridos: quem sofreu menos fica em 1º.
- [ ] A linha de detalhes mostra o resto (sem sofrer, sofridos, gols, assistências).
- [ ] "1 jogo" no singular.
- [ ] "Ver todos" (a partir do 4º goleiro): colunas Nota, CS, GS, Jgs, G, A; tocar em cada título reordena; a coluna do critério fica em destaque.
- [ ] Estatísticas > Goleiros: a lista mostra "sem sofrer" e "sofridos".

### Pelada offline (SH5). Como admin, com o grupo aberto antes com internet. Modo avião:
- [ ] 1. Criar uma pelada: aparece na lista e abre.
- [ ] 2. Criar 2 jogadores avulsos: aparecem no elenco e no seletor de presentes.
- [ ] 3. Sortear, jogar e finalizar uma partida.
- [ ] 4. O selo da tela inicial mostra 4 itens (2 jogadores, 1 pelada, 1 partida).
- [ ] 5. Fechar o app por completo e reabrir sem internet: tudo continua lá.
- [ ] 6. 🔴 Religar a internet (ou "Tentar agora"): tudo sobe uma vez só, sem erro, o selo zera, nada duplicado.
- [ ] Extra: quem não é admin, ou nunca abriu o grupo com internet, vê erro claro ao tentar criar.

### Velocidade offline (SH10, parte)
- [ ] Modo avião, pelada já vista com internet: abrir o ranking e o histórico dela sem a espera longa.
- [ ] A primeira abertura logo depois de perder o sinal ainda pode demorar (não foi corrigido).

### Fila e formação
- [ ] Próximos: arrastar para cima e para baixo; o jogador para onde soltou (1→2, 1→3, 1→5, 2 times de fora).
- [ ] Aba Partida: o campo usa a formação escolhida em Configurações.

### Carta do jogador
- [ ] Siglas RIT, FIN, PAS, DRI, DEF, FIS na carta, nas notas da comunidade e na explicação da nota.
- [ ] Explicação da nota diz "em todo o histórico de partidas".

### Tela de admin: Configurações > Link do site
- [ ] Como admin, o item aparece; como não admin, não aparece.
- [ ] A tela mostra o link; "Copiar" copia (cole em outro lugar para conferir).
- [ ] Sem internet: aparece "Erro ao carregar" com "Tentar de novo", que funciona ao religar.
- [ ] Atenção: esta versão não tem botão "Abrir no navegador" (cole o link no navegador).
- [ ] 🔴 Girar link: pede confirmação; mostra o novo link e o aviso do /fut e do FUT_TOKEN. Troca o link que o grupo usa: só faça se aceitar atualizar o FUT_TOKEN no GitHub e rodar o deploy.
- [ ] 🔴 Desativar link: pede confirmação; volta para "Link do site desativado" com o aviso do /fut; "Gerar link" cria um novo.

### Dados de teste: apagar depois
- Apagar a pelada de teste e os jogadores "ZZ Teste" pelo próprio app (Jogadores e Histórico), conferindo que não sobrou duplicado.

## Peladex (exporte o backup antes)
- [ ] Instalar por cima: os dados continuam lá.
- [ ] Partida completa, fechando e reabrindo no meio.
- [ ] Ranking de goleiros: mesmos itens do app pessoal (critério, "Ver todos", "1 jogo").
- [ ] Fila em Próximos e formação padrão (mesmos itens).
- [ ] Carta do jogador: siglas em português e explicação da nota; troféus, editar nome, comparar.
- [ ] Configurações: não aparece o item do link do site.
- [ ] Exportar o backup.
- [ ] Partida offline: goleiros, fim de partida e "Entra:".

## Fora deste build
- Troca de jogador estilo Sofascore (SH8) e sortear a fila quando faltam jogadores (SH9).
- Mostrar o cache primeiro nas telas (resto da SH10).
- Botão "Abrir no navegador" no Link do site.
