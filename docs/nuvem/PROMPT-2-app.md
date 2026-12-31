# Onda 2: trocas, coringas e fila na nuvem (depende da onda 1)

Base: o registro local de trocas criado na onda 1 (chaves locais novas, por partida em andamento e por matchId). Reutilize; não crie outro.
Banco: `supabase/migrations/002_trocas_coringas_fila.sql`. Você NÃO roda o script.

## Regras
- Não mudar calculators, placar, nomes de tabelas/colunas, RLS, RPCs existentes, chaves de SharedPreferences existentes nem pacotes.
- Não mudar a lógica da fila de envio (outbox). Não criar tipo de evento.
- Não mexer em settings_screen.dart, session_form_sheet.dart nem lib/theme/.
- Só lib/data/supabase/ importa supabase_flutter.
- O app precisa funcionar igual SEM o script rodado: nenhuma partida, gol ou fila pode se perder ou travar.

## 1. Partida finalizada (matches.extras)
- Ao finalizar, montar `{"v":1,"subs":[{"out":id,"in":id,"team":"red|white","gk":bool,"min":"mm:ss"}],"coringas":[ids]}`.
  `coringas` = quem esteve em campo COMO coringa nessa partida (inclui o trocado), lido ANTES de aplicar as regras de fim de partida (coringa pendente não conta).
- Colocar em `job['match']['extras']`, no mesmo envio (um único upsert com o id da partida; reenvio não duplica). Sem troca e sem coringa, não enviar a chave.
- Em SupabaseMatchesRepository.savePendingMatch: se o erro for PostgrestException `PGRST204` citando `extras`, reenviar na hora sem `extras`. A partida sobe; o registro local continua no celular.
- MatchModel lê `extras` (opcional). Histórico e súmula usam o registro local e, se não houver, `match.extras` (assim aparece em outros celulares e no site). Mostrar quem foi coringa na escalação.
- Depois de editar a partida: não juntar "A → B" se um deles saiu da escalação ou mudou de time.
- Conta o jogo só quem estava em campo quando o cronômetro começou, ou entrou depois.

## 2. Pelada em andamento (sessions.live_extras)
- Formato: `{"v":1,"coringa_enabled":bool,"max_per_team":n,"coringas":[],"resting":[],"pending":[],"gk_red":id,"gk_white":id}`.
- Novo método separado no SessionsRepository (`updateLiveExtras`), chamado em `_syncToCloud` depois do que já existe, com try/catch próprio. NÃO juntar ao updateRuntimeState nem ao select de getRuntimeState (se a coluna não existir, eles não podem falhar).
- Toda mudança de coringa (ligar, desligar, descanso, configuração) deve agendar o envio.
- Na recuperação em outro celular (`_loadMatchState` sem estado local): ler live_extras em consulta separada com try/catch e restaurar marcas de coringa, descanso, pendente, goleiros e a configuração (CoringaConfigStore). Ignorar ids que não estejam nas chegadas.

## 3. "Fila de agora" (somente leitura, app pessoal e site)
- Botão na lista de peladas, só quando houver o serviço (interface nova e opcional em AppServices; null no Peladex).
- App: lê session_arrivals e sessions.live_extras da pelada do grupo com chegada atualizada nas últimas 12 h. Site: chama só a função `get_group_live` (não baixar o snapshot de novo).
- Mostra: times (com goleiros), fila normal na ordem, fila de coringas, quem descansa, e "atualizado às HH:MM". Fila = não desistiu, sem time e não é goleiro em campo.
- Atualiza ao abrir e ao puxar para baixo. Sem atualização automática, sem Realtime.
- Sem o script rodado, sem internet ou sem pelada: mensagem amigável, sem erro na tela.

## 4. Peladex (sem nuvem)
- Coluna local nova `extras` (texto JSON) na tabela matches do drift, schemaVersion 2 com migração, para entrar no backup .db. Trocas e coringas aparecem no histórico igual ao pessoal.
- Importar um backup antigo (versão 1) precisa continuar funcionando. Testar a migração e a importação.
- live_extras e "Fila de agora" não se aplicam.

## Testes e entrega
- Testes: montagem do extras; envio com e sem a coluna (fake que devolve PGRST204); reenvio não duplica; partida antiga sem extras; recuperação com e sem live_extras; fila calculada; migração drift 1 → 2 e importação de backup v1.
- flutter analyze, flutter test, flutter clean, flutter pub get, APKs personal e public com --split-per-abi, e build do site. Sem push nem merge.
- Depois, rode a skill security-audit SOMENTE sobre o diff desta onda (atenção à função get_group_live, que responde a quem tem o link) e traga o relatório.
