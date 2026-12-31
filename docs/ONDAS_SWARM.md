# Ondas do swarm: fechar tudo de uma vez

Para: Antigravity (AGY). Vale para o app pessoal e o Peladex.
Ponto de partida: branch feat/sh1-temas (commit dffb465). Branch de trabalho: feat/pacote-final.

## Regras de todas as ondas
- Não alterar fórmulas dos calculators, nomes de tabelas e colunas existentes, RLS e RPCs existentes, nem chaves de SharedPreferences existentes. Chave nova pode. Mudança de banco só a que estiver no script da onda da nuvem, aprovado pelo Enzo.
- Não rodar SQL no banco. Quem roda é o Enzo.
- O script 002_trocas_coringas_fila.sql JÁ FOI RODADO pelo Enzo em produção e conferido (31/12/2026, 12h11). Não pedir para rodar de novo.
- Sem pacote novo. Só lib/data/supabase/ e lib/bootstrap_personal.dart importam supabase_flutter.
- Sem push, sem merge na main, sem mudar versão, identificador ou assinatura.
- Não usar skills do Superpowers. Usar executar-tarefa e validar-projeto.
- Cada agente que edita usa cópia própria (git worktree). Dois agentes nunca editam o mesmo arquivo na mesma onda.
- Dúvida: registrar em docs/DUVIDAS.md e seguir com o resto. Não inventar regra.
- Fim de cada onda: flutter analyze e flutter test verdes, commit, atualizar docs/ONDAS_STATUS.md (feito, falta, próxima onda) e PARAR.

## Onda 1A: funções (@partida, dono de match_screen.dart)
1. "Entra:" com coringa: mostrar também os coringas que entram ou continuam, por time. A prévia e a confirmação usam o mesmo plano (inclui descanso, coringa pendente, desativar a fila e a caixa "descansam"). Quando o lado ainda não puder ser conhecido ("misturar" ou dividir após empate), listar os coringas sem indicar time.
2. Registro da troca: chaves locais NOVAS (partida em andamento e por matchId), com quem saiu, quem entrou, time, se é goleiro e o minuto. Toda leitura e gravação passa por uma única classe nova (lib/services/troca_store.dart), porque a onda da nuvem vai se ligar nela. Gravar em "Substituir", "Trocar coringa" e "Trocar goleiro" (este continua sem mudar estatísticas), só com a partida já iniciada. "Desfazer" apaga o registro. Fechar e abrir o app mantém. Não criar tipo de evento, não pôr a troca em matchEvents nem na fila de envio.
3. Eventos do jogo, súmula e eventos do histórico: mostrar "A → B" com o minuto, só para leitura (não entra no placar nem na edição de lances).
4. Escalação no histórico: uma linha só, "A (ícone de seta) B": A começou, B terminou. Trocas em sequência: A → B → C. Vale para goleiro, inclusive quando B não está na escalação gravada. Manter gols e cartões dos dois. É só exibição. Sem registro (partidas antigas): como hoje. Depois de editar a partida, se um deles saiu da escalação ou mudou de time, não juntar.
5. Regra do cronômetro (confirmada pelo Enzo): só ganha o jogo quem estava em campo quando o cronômetro começou ou entrou depois. Troca antes de iniciar não conta jogo para quem saiu. A escalação gravada só muda neste caso.
Testes para cada item.

## Onda 1C: script do banco (só guardar)
Copiar docs/nuvem/002_trocas_coringas_fila.sql para supabase/migrations/, sem mudar o conteúdo. NÃO executar, não usar `supabase db push` nem ferramenta que escreva no banco.

## Onda 1B: fontes e avaliação (@design, não edita telas)
1. Fontes em assets/fonts, com licença, registradas no pubspec.yaml e ligadas em lib/theme/: Estádio usa Barlow Condensed; Suave usa Plus Jakarta Sans; Várzea usa Archivo Black e Space Grotesk. Súmula não muda. O app não baixa fonte da internet.
2. Criar PRODUCT.md e DESIGN.md com o Impeccable (init e document), se ainda não existirem. Plataforma android (Flutter). Perguntas de gosto: não parar, anotar a suposição e listar no relatório.
3. tool/telas/gerar_telas_test.dart (flutter_test + matchesGoldenFile, só dados inventados, sem Supabase e sem backup real, FontLoader para fontes e ícones, 390x844, pixel ratio 2) salvando em docs/design/telas/antes/. Sem commit das imagens. Não mudar lib/ para gerar imagem: anotar o que não saiu.
4. "critique" do Impeccable em lotes, um relatório por lote em docs/design/avaliacao/:
   - lote 1: início, sessões, painel da pelada, jogadores, três abas da partida
   - lote 2: estatísticas, estatísticas de times, ranking, perfil, comparação
   - lote 3: histórico, editar partida, janelas da partida
   - lote 4: configurações, backup, administração, entrar no grupo, compartilhar, site
   - estilos: partida, ranking e perfil nos 4 estilos, claro e escuro; partida nas 3 cores
   Por tela: nota de 0 a 40, no máximo 5 problemas (P0 a P3), cada um com código (ex.: T1-02), proposta e tamanho (pequena, média, grande), e o que deve ficar. Juntar os problemas repetidos numa lista de itens compartilhados. Fora: draft e depuração do admin.
5. docs/design/avaliacao/RESUMO.md em português simples: os códigos, por ordem de gravidade, incluindo as propostas C1 a C6 abaixo, para o Enzo marcar.

## Configurações (PROPOSTA, só aplicar o que o Enzo aprovar)
- C1: Configurações em 4 grupos: Partida, Aparência, Grupo, Segurança e dados.
- C2: no grupo Partida ficam goleiro obrigatório, fila equilibrada, timer de proteção, campo horizontal, formato do campo, uniformes e formações táticas.
- C3: "Máximo de coringas por time" com botões − e + no lugar de digitar.
- C4: tela de criar e editar pelada em blocos: Básico, Partida, Coringa.
- C5: trocar o título "Comportamentos Padrão da Partida" por "Regras da partida", avisando que valem para todas as peladas deste celular.
- C6: com o coringa ligado, uma frase curta explicando como funciona.
Nenhuma opção muda de chave salva nem de comportamento.

## Onda 2: nuvem (um agente, sem swarm)
Seguir docs/nuvem/PROMPT-2-app.md. A security-audit descrita no fim dele fica para a onda 4, que cobre essa mudança.

## Onda 3: aplicar o que o Enzo aprovou
Só os códigos aprovados, nada além. Não mudar textos (salvo os aprovados), cálculos, ordem das informações (salvo C1, C2 e C4) nem o que cada tela faz. Cores com significado continuam fixas.
Primeiro @base, sozinho: lib/widgets/shared/ e lib/theme/. Depois, em paralelo:
- @w1: match_screen.dart, lib/screens/match/, lib/widgets/match/
- @w2: ranking, estatísticas, comparação, histórico, player_detail e seus widgets
- @w3: todo o resto, incluindo settings_screen.dart e session_form_sheet.dart
No fim: gerar docs/design/telas/depois/ e docs/design/telas/comparar.html (antes e depois lado a lado).

## Onda 4: revisão final (um agente, sem swarm)
1. security-audit só na mudança (git diff main...HEAD). Listar achados por gravidade; corrigir os graves com teste; atenção à função get_group_live, que responde a quem tem o link; não mexer em RLS ou RPC já em produção sem avisar.
2. validar-projeto completo e teste de isolamento do Supabase.
3. flutter clean, flutter pub get, APKs personal e public com --split-per-abi.
4. Relatório em português simples: o que mudou, testes, achados, o que ficou de fora, roteiro de teste. Sem push nem merge.
