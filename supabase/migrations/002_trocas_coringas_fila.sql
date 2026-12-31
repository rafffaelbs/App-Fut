-- 002: trocas, coringas e fila na nuvem (app pessoal + site)
-- Só ACRESCENTA: 2 colunas e 1 função. Não altera tabela, coluna, regra (RLS) ou função existente.
-- Rodar no SQL Editor do Supabase SOMENTE depois de o Enzo ler e aprovar.
-- As colunas novas usam as mesmas regras de acesso (RLS) das tabelas:
--   membro do grupo lê; só admin grava.

begin;

-- Uma por partida finalizada: {"v":1,"subs":[{"out","in","team","gk","min"}],"coringas":[ids]}
alter table public.matches  add column if not exists extras jsonb;

-- Estado da pelada em andamento:
-- {"v":1,"coringa_enabled","max_per_team","coringas":[],"resting":[],"pending":[],"gk_red","gk_white"}
alter table public.sessions add column if not exists live_extras jsonb;

-- Site: busca só a fila de agora (poucos KB), sem baixar o histórico inteiro de novo.
create or replace function public.get_group_live(p_token text)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public', 'pg_temp'
as $$
declare
  v_group_id   text;
  v_session_id text;
  v_updated    timestamptz;
begin
  if p_token is null or length(p_token) < 40 then
    raise exception 'invalid_link';
  end if;

  select t.group_id into v_group_id
  from public.group_share_tokens t
  where t.token = p_token;

  if v_group_id is null then
    raise exception 'invalid_link';
  end if;

  select a.session_id, max(a.updated_at) into v_session_id, v_updated
  from public.session_arrivals a
  join public.sessions s on s.id = a.session_id
  where s.group_id = v_group_id
    and a.updated_at > now() - interval '12 hours'
  group by a.session_id
  order by max(a.updated_at) desc
  limit 1;

  if v_session_id is null then
    return jsonb_build_object('session', null);
  end if;

  return jsonb_build_object(
    'session', (
      select jsonb_build_object('id', s.id, 'title', s.title, 'live_extras', s.live_extras)
      from public.sessions s where s.id = v_session_id
    ),
    'updated_at', v_updated,
    'arrivals', coalesce((
      select jsonb_agg(jsonb_build_object(
               'player_id', a.player_id, 'name', p.name, 'icon', p.icon,
               'arrival_order', a.arrival_order, 'desistiu', a.desistiu,
               'team', a.team, 'is_goalkeeper', a.is_goalkeeper)
             order by a.arrival_order)
      from public.session_arrivals a
      join public.players p on p.id = a.player_id
      where a.session_id = v_session_id
    ), '[]'::jsonb)
  );
end;
$$;

revoke all on function public.get_group_live(text) from public;
grant execute on function public.get_group_live(text) to anon, authenticated;

notify pgrst, 'reload schema';

commit;

-- CONFERIR (só leitura; deve listar 3 linhas):
-- select table_name, column_name from information_schema.columns
--  where table_schema='public' and column_name in ('extras','live_extras')
-- union all select 'function', proname from pg_proc where proname='get_group_live';

-- DESFAZER (atenção: apaga as trocas e coringas já guardados nessas colunas):
-- begin;
-- drop function if exists public.get_group_live(text);
-- alter table public.matches  drop column if exists extras;
-- alter table public.sessions drop column if exists live_extras;
-- notify pgrst, 'reload schema';
-- commit;
