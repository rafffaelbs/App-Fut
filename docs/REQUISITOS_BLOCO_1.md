# Requisitos técnicos: Bloco 1

Arquivo para salvar no repositório como docs/REQUISITOS_BLOCO_1.md. Os prompts do swarm apontam para ele.

## Objetivo
Entregar quatro tarefas nos dois apps (pessoal e Peladex): SH9 (completar time), SH11 (jogador coringa), SH8 (troca de jogador em um passo) e o resto da SH10 (abrir as telas sem espera com sinal ruim).
Antes de começar, todos leem docs/ARCHITECTURE.md e CLAUDE.md. Ponto de partida: main em 522301e (versão 1.2.0+15). Se a main mudou, avise antes de continuar.

## Divisão do trabalho
Três workers e um verificador. Cada worker que edita usa uma CÓPIA PRÓPRIA do repositório (git worktree) e junta o seu trabalho na branch feat/bloco-1 antes de ser removido.

@partida (um só, em sequência; é o ÚNICO que mexe em lib/screens/match_screen.dart)
  1. SH9
  2. SH11, a parte da partida (usa as funções do @coringa)
  3. SH8
  4. SH10, item da janela de adicionar jogadores à pelada
  Arquivos: match_screen.dart, lib/screens/match/*, lib/widgets/match/*, lib/utils/entering_players_calculator.dart, lib/utils/bench_time_calculator.dart.
  Um commit (ou mais) por tarefa, nessa ordem.

@coringa (em paralelo com o passo 1 do @partida)
  Funções puras da SH11 em arquivo novo em lib/utils/ (fila de coringas, quem entra, distribuição entre os times, descanso, liga/desliga), armazenamento do máximo de coringas em chave local nova, testes, e a tela de criar/editar pelada (lib/widgets/session/session_form_sheet.dart, incluindo esconder o draft).
  Publica no quadro as assinaturas das funções antes de o @partida começar a SH11.
  Não mexe em match_screen.dart.

@telas (em paralelo com os outros)
  SH10, menos o item do @partida.
  Não mexe em match_screen.dart, lib/screens/match/*, lib/widgets/match/* nem session_form_sheet.dart.

@verificador
  Lê as diferenças, roda flutter analyze e flutter test (partida de referência: 613 testes passando) e devolve os problemas a quem escreveu. Confere que só lib/data/supabase/ e lib/bootstrap_personal.dart importam supabase_flutter.

Coordenador: no fim, junta tudo em feat/bloco-1, atualiza docs/TASKS.md, docs/ARCHITECTURE.md e docs/TESTES_PENDENTES.md, e para. Temas e padronização ficam em docs/REQUISITOS_DESIGN.md, em outro pedido. Não faça push, não faça merge na main, não mude a versão nem gere APK.

## Regras para todos
- Não alterar fórmulas dos calculators, tabelas/colunas do Supabase, RLS, RPCs nem chaves de SharedPreferences existentes.
- Não adicionar pacotes.
- Nenhum SQL no banco de produção.
- Não mudar o identificador (com.example.app_do_fut) nem a assinatura do app pessoal.
- As regras marcadas como [SUPOSIÇÃO] devem ser seguidas como estão e listadas no resumo final.
- Dúvidas vão para docs/DUVIDAS.md.

## Quando duas tarefas se cruzam (vale sobre o texto de cada tarefa)
1. Completar time (SH9) vale só para jogadores normais. O coringa não entra nessa conta: ele segue a fila própria. [SUPOSIÇÃO]
2. Com coringa ligado, a fila "basta" ou não olhando só os jogadores normais, e as vagas do time contam só os normais.
3. Partidas jogadas como coringa contam como jogo se ele voltar a ser normal no mesmo dia. [SUPOSIÇÃO]
4. Dividir o vencedor divide só os normais; os coringas saem e a fila deles define quem entra.
5. Se não há outro coringa esperando, o coringa que acabou de sair volta na partida seguinte, a não ser que esteja descansando. [SUPOSIÇÃO]
6. A SH11 desativa o modo draft. A frase da SH9 sobre draft quer dizer apenas "não mexa no código do draft": uma pelada antiga de draft passa a funcionar como normal, com a regra da SH9.
7. Na troca (SH8), normal só é trocado por normal, e coringa só pelo próximo da fila de coringas (ou sai sem ninguém entrar).
8. Quem é substituído (SH8) ganha o jogo nas estatísticas, mas continua NÃO contando na SH9 nem no tempo de banco.
9. O lugar onde a tarefa diz "Branch:" não vale neste pedido: na Etapa 1 tudo vai para feat/bloco-1.


---

SH9 - Completar time com quem acabou de sair   [versão 2]

Esta tarefa vem ANTES da SH11 (coringa).

COMO É HOJE (main 522301e, lib/screens/match_screen.dart)
- No fim da partida, quem sai vai para o fim da fila, mas NÃO pode voltar na hora: o "Entra:" só pega quem estava fora de campo (EnteringPlayersCalculator.forExit).
- Se a fila tem menos gente que as vagas, o time fica incompleto.
- "Dividir o time vencedor" já completa com quem perdeu, mas pela ordem, sem olhar quantos jogos cada um tem.

COMO DEVE FICAR
1. Quando a fila não basta para preencher as vagas, entram todos da fila e o que faltar é completado por quem acabou de sair.
2. Voltam os que têm MENOS jogos na linha nesta pelada (contando a partida que acabou). Quem tem mais jogos sai.
   Partida jogada NO GOL não conta: quem se ofereceu para o gol não pode ser punido por isso. Nas estatísticas ela continua contando como hoje.
   Quem saiu de campo no meio da partida não ganha essa partida na contagem, como já é hoje.
   Se o time que fica em campo está com menos gente, ele também é completado.
3. Empate em jogos: sorteio.
4. O sorteio é feito uma vez só. O "Entra:" mostrado no aviso tem de ser exatamente quem entra ao confirmar, inclusive se trocar de opção no aviso e voltar.
5. Vale para todas as saídas: tirar um time, tirar os dois e dividir o vencedor.
6. Quem voltou não aparece na lista de quem saiu (aviso "Sai:" e janela depois de confirmar). Quem saiu de vez vai para o fim da fila, como hoje.
7. Quem volta preenche as vagas junto com os da fila, com o mesmo equilíbrio por força de hoje. O equilíbrio decide o LADO de cada um, nunca QUEM volta.
8. Vale para os dois apps (pessoal e Peladex).

MODO DRAFT
Esta regra NÃO vale no modo draft. O draft fica como está hoje; será desenvolvido mais tarde.

ONDE MEXER
- lib/utils/entering_players_calculator.dart: a regra nova, em função pura e testável (forExit e forSplit). Receber o sorteio (Random) por parâmetro para os testes.
- lib/screens/match_screen.dart: _buildMatchExitOptions, _planEntering, _processMatchExit e _splitWinner. Aviso: hoje _planEntering é calculado de novo na confirmação; o resultado do sorteio não pode mudar entre as duas contas.
- A contagem vem de _finishedMatches (a partida recém-encerrada já está lá quando o aviso abre). Hoje FinishedMatchInfo.playerIds (lib/utils/bench_time_calculator.dart) junta linha e goleiro: guardar também quem foi goleiro, nas três origens (lineups com is_goalkeeper, gk_red/gk_white do histórico local e _recordFinishedMatchForBench) e descontar só nesta regra. O tempo de banco mostrado na fila continua como hoje.
- lib/widgets/match/match_finish_confirmation_dialog.dart: "Sai:" e "Entra:". O "Entra:" hoje corta a lista em 4 nomes; conferir que quem voltou por completar dá para ver.

NÃO FAZER
- Não alterar fórmulas dos calculators, tabelas/colunas do Supabase, RLS, RPCs nem chaves de SharedPreferences. Não precisa de chave nova.
- Não adicionar pacotes.
- Quando a fila basta para as vagas, o app se comporta como hoje.
- Não mexer no primeiro sorteio dos times.

TESTES (times de 5)
- 12 presentes, sai um time: entram os 2 da fila e voltam os 3 com menos jogos.
- 10 presentes (fila vazia): sai um time e os mesmos voltam; saem os dois e os times são refeitos.
- 14 presentes, saem os dois: entram os 4 da fila e voltam 6.
- Empate em jogos: o "Entra:" é igual ao que entra ao confirmar.
- Dividir o vencedor com fila curta.
- 15 ou mais presentes: nada muda.
- Jogador que foi ao gol em uma partida: ela não entra na contagem dele.
- Modo draft: comportamento igual ao de hoje.
- Fechar e abrir o app no meio da pelada: a contagem de jogos continua certa, inclusive sem internet.
- Rodar flutter analyze e flutter test. Dúvidas vão para docs/DUVIDAS.md.


---

SH11 - Coringa (jogador "café com leite")   [versão final]


COMO FUNCIONA
1. Coringa é um ESTADO do jogador naquela pelada, não um tipo de jogador. É uma condição especial da fila. Pode ser ligado e desligado durante a pelada (ex.: um bom jogador se machucou).
2. Ao criar a pelada, escolher se terá coringa. Se sim, definir o máximo de coringas por time (1, 2, ...). [SUPOSIÇÃO: dá para mudar ao editar a pelada]
3. O coringa é um jogador a mais: com 5 por time e máximo 1, o time com coringa fica com 6.
4. Coringas têm fila própria, separada da normal. Entram os primeiros dessa fila, até o limite; os outros esperam.
5. A cada partida o coringa sai, mesmo se o time dele ganhar. [SUPOSIÇÃO: vai para o fim da fila de coringas]
6. Gols e assistências contam como os de qualquer jogador. A nota continua sendo calculada como hoje.
7. No equilíbrio o coringa NÃO entra na conta: primeiro equilibre os jogadores normais, depois coloque os coringas.
8. Um coringa só: vai para o time mais fraco (6 contra 5).
9. Dois ou mais: distribuir por igual entre os times, o mais forte no time mais fraco. [SUPOSIÇÃO: o Enzo disse "poderia ser"]
10. Vale para os dois apps (pessoal e Peladex).
11. Coringa pode ser goleiro.
12. O modo draft fica desativado no app todo por enquanto. Desativar, não apagar o código. Esconder a opção ao criar ou editar a pelada; peladas antigas marcadas como draft funcionam como peladas normais.
13. Só dá para DESATIVAR o coringa de quem está esperando na fila, ou no fim da partida, na hora de escolher quem sai. Durante a partida, quem está em campo não pode ser desativado. [SUPOSIÇÃO: desativado no fim da partida, ele sai e vai para o fim da fila normal]
14. Descanso: o coringa cansa e nem sempre quer jogar. No fim da partida, dá para escolher que os coringas descansem na próxima, ou tirar coringas quando os times já estiverem prontos. Descansar não desativa o estado de coringa. [SUPOSIÇÃO: quem descansa mantém o lugar na fila de coringas e nenhum outro entra no lugar, a não ser que o organizador coloque]
15. No meio do jogo dá para: tirar o coringa sem entrar ninguém; trocá-lo pelo próximo da fila de coringas; ou colocar um coringa num time (até o máximo). Jogador normal nunca entra no lugar do coringa. Tirar de campo não desativa o estado de coringa (a regra 13 continua valendo). [SUPOSIÇÃO: quem é tirado vai para o fim da fila de coringas]
16. Nas configurações da pelada ficam as opções de coringa: fila de coringa ativada ou desativada, e o máximo por time. Desativada, todos são jogadores normais, inclusive quem era coringa. [SUPOSIÇÕES: vale a partir do fim da partida em andamento; quem era coringa vai para o fim da fila normal; as marcas são lembradas se a fila for ativada de novo]

SUPOSIÇÕES (confirmar ou trocar)
a. Quem vira coringa esperando: sai da fila normal e vai para o fim da fila de coringas.
b. Quem deixa de ser coringa esperando: vai para o fim da fila normal.
c. ATIVAR coringa em quem está jogando (ex.: se machucou): só vale depois da partida. Ele termina onde está e vai para o fim da fila nova, mesmo se o time ganhar; a vaga é preenchida pela fila.
d. O máximo e as marcas de coringa ficam salvos no celular, sem mexer no banco. Em outro celular, ou se o app for reinstalado, será preciso marcar de novo.

ONDE MEXER
- lib/widgets/session/session_form_sheet.dart: opção de coringa e máximo por time (ao criar e ao editar a pelada); esconder o modo draft.
- lib/screens/match_screen.dart: marcar/desmarcar coringa, sorteio, "misturar times", saída e entrada de times, dividir o vencedor, aviso de desequilíbrio, adicionar jogador ao time, botão de iniciar partida, fila "próximos times".
- Toda contagem de vagas (totalPlayers) deve contar só os jogadores normais.
- O coringa fica fora da fila normal e da "fila equilibrada" (queue_balancer).
- O campo desenhado precisa mostrar os jogadores a mais.
- A marca fica como um campo "coringa" na lista de presentes (como já é feito com "desistiu"). O máximo vai numa chave local NOVA, sem renomear nenhuma existente.

NÃO FAZER
- Não alterar fórmulas dos calculators, tabelas/colunas do Supabase, RLS, RPCs nem chaves de SharedPreferences existentes.
- Não adicionar pacotes.
- Em pelada sem coringa, o app se comporta como hoje (salvo o draft desativado).

TESTES
- Máximo 1 e 2, com 0, 1, 2, 3 e 5 coringas: sorteio, um time sai, os dois saem, empate, dividir o vencedor.
- Ligar coringa de quem está na fila e de quem está jogando. Desligar de quem está na fila e no fim da partida, inclusive com um coringa só (durante a partida a opção fica bloqueada).
- Coringas descansando; tirar um coringa com os times prontos; no meio da partida: tirar coringa sem substituto, trocar pelo próximo coringa e colocar coringa; um jogador normal não pode entrar na vaga dele.
- Desativar e reativar a fila de coringa no meio da pelada.
- Criar pelada sem opção de draft; abrir uma pelada antiga de draft funciona como normal.
- Fechar e abrir o app no meio da pelada mantém os coringas e o máximo.
- Rodar flutter analyze e flutter test. Dúvidas vão para docs/DUVIDAS.md.


---

SH8 - Troca de jogador em um passo, estilo Sofascore
[Confirmado pelo Enzo]

COMO É HOJE
- Tocar num jogador em campo abre as opções; "Substituir" (ou o toque com a partida parada) pergunta "Remover?" e apenas tira o jogador, que vai para o fim da lista. Colocar outro é um segundo passo, separado.

COMO DEVE FICAR
1. Tocar no jogador em campo > "Substituir" abre a lista de quem está fora, na ordem da fila, sem quem desistiu.
2. Tocar num nome faz a troca de uma vez: quem entra ocupa o lugar (time e posição no campo) de quem sai.
3. Quem sai vai para o fim da fila.
4. O aviso depois da troca mostra quem saiu e quem entrou (setas, saída em vermelho e entrada em verde), com "Desfazer".
5. Continua existindo a opção de só tirar o jogador, sem ninguém entrar.
6. Funciona com a partida rolando ou parada, na linha e no gol (o "Trocar goleiro" continua como está).
7. Gols e assistências de quem saiu continuam na partida.

ESTATÍSTICAS (decidido pelo Enzo; substituição é rara)
- Quem é substituído ganha o jogo, como os outros do time em que estava. [SUPOSIÇÃO: ganha também a nota da partida]
- Quem entrou também conta, como hoje.
- Ao gravar a partida, incluir o substituído na escalação (match_lineups local, fila de envio e histórico do celular), sem coluna nova e sem repetir o mesmo jogador (se voltar a campo ou mudar de time, fica uma linha só, do último time).
- Ele NÃO volta para o time em campo nem para a conta de quem sai: isso vale só para o registro da partida.
- Para a SH9 e o tempo de banco não o contarem, guardar no celular, em chave local NOVA, quem foi substituído em cada partida. [SUPOSIÇÃO: em outro celular ou após reinstalar, essa marca se perde]
- Vale só para troca com alguém entrando. Só tirar o jogador ou marcar desistência continua como hoje. [SUPOSIÇÃO]
- Não alterar fórmulas dos calculators.

NÃO FAZER: não criar tipo de evento novo nem gravar a substituição no banco.

TESTES: trocar com partida rolando e parada; desfazer; fila vazia (só dá para tirar); quem desistiu não aparece; coringa e normal não se misturam; fechar e abrir o app mantém a troca; o substituído aparece com o jogo nas estatísticas e não conta na SH9; editar no histórico uma partida com substituição não quebra.


---

SH10 (resto) - Mostrar o que está salvo no celular antes de esperar a internet

COMO É HOJE
- Ranking e histórico da pelada já mostram o cache primeiro (não refazer; use-os como modelo).
- As outras telas esperam o servidor (até 8 segundos com sinal ruim) antes de mostrar algo.

COMO DEVE FICAR
Mostrar na hora o que está salvo e atualizar em segundo plano, sem apagar a lista se a atualização falhar:
1. Lista de peladas (sessions_screen.dart)
2. Jogadores (players_screen.dart)
3. Estatísticas da temporada (season_stats_screen.dart)
4. Carta do jogador (player_detail.dart) e comparação (player_comparison_screen.dart)
5. Janela de adicionar jogadores à pelada (_showMultiSelectDialog em match_screen.dart) - item do @partida

ONDE MEXER
- Onde faltar leitura só do cache (peladas do grupo, partidas do grupo, temporadas), criar o método na interface em lib/domain/repositories/ e implementar em TODAS as implementações (nuvem, local, web por link e as falsas dos testes).
- Usar as chaves de cache que já existem. Se uma lista não tiver cache hoje, chave nova pode; renomear não.
- Sem cache salvo, continua o carregamento de hoje.

TESTES: cada tela com cache e sem internet abre na hora; com internet atualiza; falha na atualização não apaga a lista; flutter test.
