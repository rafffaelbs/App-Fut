# Trocas, coringas e fila na nuvem: vale a pena?

Sim, e o custo é pequeno. O script só acrescenta 2 colunas e 1 função.

## Tamanho (conferido em 31/12/2026, plano grátis)
- Banco hoje: 16 MB de 500 MB. 636 partidas em 36 peladas (média de 18 por pelada).
- Novo por pelada: cerca de 4 a 11 KB (estimativa). Por ano: menos de 1 MB.
- Tráfego (limite de 5 GB por mês): carregar o histórico hoje é da ordem de 2 MB sem compressão (estimativa); o novo soma menos de 10% disso no pior caso.
- "Fila de agora": poucos KB por consulta. Sem a função nova, o site teria de baixar o histórico inteiro a cada atualização.
- Limites: https://supabase.com/docs/guides/platform/billing-on-supabase

## Recomendação
- Trocas: subir junto com a partida (mesmo envio, uma vez só).
- Coringa: subir quem foi coringa em cada partida e o estado da pelada em andamento. Hoje, abrir a pelada em outro celular perde as marcas de coringa.
- Fila: a ordem de chegada e os times JÁ sobem (tabela session_arrivals, cerca de 5 s após cada mudança). Falta só mostrar: tela "Fila de agora", atualizada ao puxar. Não recomendo tempo real agora.

## Cuidados já previstos
- Script não rodado: a partida sobe mesmo assim, sem as trocas na nuvem (ficam no celular; não sobem depois). Por isso, rode o script antes de instalar a versão nova.
- Sem internet: nada muda, vai pela fila de envio atual.
- Versões antigas instaladas: continuam funcionando e não apagam os dados novos. Partidas anotadas por elas ficam sem trocas e coringas.
- Desfazer: bloco no fim do .sql (apaga o que foi guardado nas colunas novas).

## Fica para a SH6 (dois admins ao mesmo tempo)
- Vale a última gravação, tanto na fila quanto no estado dos coringas.
- A fila é apagada e regravada (se cair no meio, fica vazia até o próximo envio).
- O segundo celular não se atualiza sozinho, e a recuperação não traz os lances nem as trocas da partida em andamento.

## Achado de segurança que já existe (não mexi)
A regra da tabela session_arrivals deixa qualquer membro com login gravar a fila, não só admin. Vale corrigir em um script separado, ligado à SH6.

## Peladex
Sem nuvem: trocas e coringas ficam no banco do celular e entram no backup. Não há "Fila de agora".
