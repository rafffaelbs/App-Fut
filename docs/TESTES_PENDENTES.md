# TESTES_PENDENTES.md — o que já está na main e ainda falta testar no aparelho

> Atualizado em 20/12/2026. Tudo abaixo **já está mesclado na `main`** (último commit `3b3948b`, de 05/12), via a branch `test/apk-completo`. Antes (03/12) este arquivo dizia "nada foi mesclado"; isso mudou. O que falta é só o **teste manual no aparelho** de cada item. Última contagem de testes automáticos registrada: 360 (03/12); rode `flutter test` e `flutter analyze` para o número atual.

## 1. C1 — preview "Entra:" · na main (commit `c45bbc7`)
- **O que mudou:** cálculo de quem entra em `lib/utils/entering_players_calculator.dart` (função pura). `_processMatchExit`, fila offline e estado da partida não foram alterados. Corrigido também o "Dividir o time vencedor".
- **Atenção:** o fim de partida mudou de novo na D1 (fila equilibrada, seção 4); teste os dois juntos.
- **Teste manual (modo avião; feito em 13/12 segundo o Obsidian, TST1):**
  1. Modo avião, pelada com 8 jogadores (4 em cada time). Finalize a partida: **Entra:** deve dizer "Nenhum jogador na fila".
  2. Repita com 2 extras na fila: **Entra:** mostra esses 2, nunca alguém do time que sai.
  3. Teste "Sair os 2 times" e "Dividir o time vencedor" e confira que o preview bate com quem entra depois de confirmar.
  4. Jogador da fila marcado como "desistiu" não pode aparecer em "Entra:".

## 2. S1b — `createGhostPlayer` sem RETURNING · na main (commit `85cabd0`)
- **O que mudou (só `players_repository.dart`):** jogador fantasma inserido sem pedir a linha de volta; vincula ao grupo; só então lê por id. Grupo sem elenco devolve lista vazia (não busca `players` sem filtro).
- **Teste manual (checklist 1 a 4 e 9 do ARCHITECTURE; feito segundo o Obsidian, TST1):** criar jogador novo e vê-lo no elenco; adicioná-lo a uma pelada; abrir o grupo em modo avião e ver o elenco do cache; abrir grupo recém-criado sem jogadores (deve ficar vazio).
- **Depois a S1a é sua:** instalar o app novo nos admins → backup → rodar `docs/S1_players_select_rls.sql`. Ver `docs/DUVIDAS.md` #54.

## 3. TL2 — warnings do analyze · na main (commit `78a0cb0`, parcial)
- Feito: 18 → 5 avisos, só código morto. Restam de propósito: `match_screen.dart`, `rating_calculator.dart` e `tool/legacy/fix_event_times_service.dart`.
- **Teste manual leve:** abrir Ranking, Carta do jogador, Draft e Gerenciar emblemas sem erro.

## 4. D1 — fila equilibrada · na main (commits `4da0c54`, `a297ed7`, `3b3948b`)
- **O que mudou:** `QueueBalancer` (`lib/utils/queue_balancer.dart`): quem sai volta alternando forte/fraco; até 2 vagas podem ir para alguém logo atrás se isso equilibrar (quem foi pulado entra garantido no jogo seguinte). Após uma vitória só, ninguém é misturado; mistura só após empate ou limite de vitórias. Opção "Fila Equilibrada" em Configurações (chave `queue_balance_enabled`, padrão ligada). `tool/simulate_queue.dart` simula uma noite.
- **Teste manual:** (a) com a opção ligada, finalizar partidas com fila grande e ver "Equilíbrio" e "Fila" no diálogo; o "Entra:" bate com quem entra. (b) Desligar a opção: fila na ordem pura. (c) Vitória simples: sem aviso de "Times Desbalanceados". (d) Empate e limite de vitórias: opção de misturar aparece. (e) Repetir em modo avião.

## 5. D2 — novo histórico · na main (commits `213c66e`, `ef8a285`, `a14d150`)
- **O que mudou:** tela de leitura (resumo da pelada, cartão por jogo com escalações e linha do tempo, ordenação, puxar para atualizar); tela de edição com 3 partes (placar, escalações, lances) e aviso ao sair sem salvar; assistência abaixo de cada artilheiro. `updatePartialMatch` agora grava a escalação nova antes de apagar a antiga.
- **Teste manual (partida real, com cuidado: use um grupo de teste, a edição grava no Supabase):** abrir o histórico e ver os dados corretos; editar um gol, trocar um jogador passando os lances, mudar de time, adicionar/remover; salvar e reabrir; sair sem salvar (deve avisar). Confirmar que o time dos eventos antigos (gravados todos como `red`) aparece certo pela escalação. Conferir também como admin e como não admin (ações de edição escondidas).

## 6. D3 — uniformes · na main (commit `51eaef0`)
- **O que mudou:** em Configurações, cor e tipo (camisa, colete, sem camisa) de cada lado; aparece no placar, campo tático, eventos, histórico e no dashboard. Chaves de SharedPreferences novas: `team_style_left` e `team_style_right`.
- **Teste manual:** trocar cor e tipo, abrir uma partida e conferir placar, campo e eventos; reabrir o app e ver se manteve; ver o histórico e o dashboard.

## 7. D4 e D5 — estatísticas e abertura mais rápida · na main (commits `b77a679`, `604d7ee`)
- **D4:** "Jogos" conta só jogos de linha; jogos de goleiro ficam à parte (`gk_*`); gols e assistências contam em qualquer posição. Conferir os números de um goleiro na carta do jogador, no ranking e nas conquistas.
- **D5:** consultas de grupos e admin em paralelo; histórico de partidas baixado uma vez e guardado 20 s em memória (limpo a cada escrita de partida). Conferir: abrir o app com rede e sem rede (modo avião), e que uma partida recém-salva aparece logo no histórico.

## 8. Tarefas que NÃO dá para adiantar (e por quê)
| Tarefa | Motivo |
|---|---|
| C5 | O arquivo `F2_T6_share_link.sql` só existe na sua máquina (não achei em disco). Precisa de você fornecer; tem que estar sem token. |
| F2-t1, t2, t3, t4, t5 | Testes no iPhone/site publicado/SQL admin e decisão sobre o token: só você. |
| T6c | Depende do F2-t4. |
| S1a | SQL a ser rodado por você, depois da S1b instalada nos admins e do backup. |
| T-B5b | Candidata, não criada; mexe na fila offline/partida parcial no servidor (exige decisão e modo avião). |
| TL1 | Fatiar `match_screen`/`player_detail` (4.300 linhas cada): refactor grande, C1 e S1b já estão na main; falta só testá-las no aparelho antes de começar. |
| T8 a T15 (Fase 3) | Banco local (drift) não está no `pubspec.yaml`; não adiciono pacote sem estar na tarefa, e é um bloco grande que merece prompt/revisão próprios. |
| T7b | Por último, só com o site novo em uso e teste de modo avião. |
| Tarefas soltas do Obsidian (Sanitizar credenciais, testes reais, publicar na Play Store) | Dependem de você (credenciais/chaves, uso real, conta da loja). |

## 9. Ordem sugerida
1. Testes manuais de C1 + D1 (modo avião), depois S1b e D2/D3/D4/D5.
2. Se tudo estiver bem, rodar `flutter test` e `flutter analyze` e registrar os números em `docs/TASKS.md`.
3. Depois: C5, F2-t*, S1a.
