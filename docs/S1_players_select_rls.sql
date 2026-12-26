-- =====================================================================
-- S1_players_select_rls.sql  ·  Segurança S1a  ·  v3 (14/12/2026)
-- =====================================================================
-- HISTÓRICO
--   v1: função por linha (descartada: lenta).
--   v2: visible_player_ids() + nova players_select. APLICADA em produção em
--       14/12/2026 e DESFEITA no mesmo dia: toda escrita em `players` (criar,
--       renomear, ícone...) dava "infinite recursion detected in policy for
--       relation players" (42P17).
--   v3 (este arquivo): corrige a causa. Testado num Postgres local (imagem do
--       Supabase, estrutura restaurada do backup de 14/12/2026) antes de ir à produção.
--
-- CAUSA DO ERRO DA v2
--   O Postgres, ao montar uma policy de `players` que contém uma subconsulta
--   (sublink), marca `players` como "em expansão". A nova players_select tem uma
--   subconsulta (id IN (SELECT visible_player_ids())). Aí, as policies de INSERT,
--   UPDATE e DELETE que já existiam em `players` (e que leem `players` em
--   subconsultas) passaram a "se referir a si mesmas" e o Postgres aborta com
--   42P17, mesmo sem recursão real. Leituras (SELECT) não eram afetadas.
--
-- CORREÇÃO (v3)
--   Mantém a players_select da v2 (rápida: 1 execução por consulta) e troca, nas
--   4 policies de escrita de `players` que liam `players` em subconsulta, essa
--   subconsulta por funções SECURITY DEFINER com EXATAMENTE a mesma regra:
--     players_insert                    -> current_user_is_group_admin_anywhere()
--     players_update, players_delete    -> is_group_admin_for_player(id)  (já existe)
--     members_can_update_icon_and_sound -> is_group_admin_or_owner_for_player(id) (nova)
--   As regras de quem pode escrever NÃO mudam; só o jeito de calcular.
--
-- Regra da S1 (leitura): cada usuário só lê jogadores que
--   (a) ele mesmo criou (creator_id = auth.uid()), OU
--   (b) são membros de um grupo do qual ele é membro, OU
--   (c) aparecem em escalações, eventos (autor/assistência) ou presenças de
--       partidas/peladas de um grupo do qual ele é membro.
-- "Ele é membro" = mesma regra de is_group_member().
--
-- Tipos conferidos em 14/12/2026: ids TEXT; players.creator_id UUID.
--
-- EXCEÇÃO à regra de ouro 5 (ARCHITECTURE): SUBSTITUI players_select, ALTERA 4
-- policies de escrita de `players` (mesma regra, outra forma) e cria 3 funções.
-- Nenhum dado, tabela ou coluna é alterado. Reversível (bloco DESFAZER no fim).
-- =====================================================================

begin;

-- 1) Funções auxiliares SECURITY DEFINER (leem as tabelas sem passar pelo RLS)

-- Regra antiga do players_insert: o usuário é admin de algum grupo.
create or replace function public.current_user_is_group_admin_anywhere()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.group_members gm
    join public.players p on p.id = gm.player_id
    where p.creator_id = auth.uid()
      and gm.role = 'admin'
  );
$$;

-- Regra antiga de members_can_update_icon_and_sound: admin OU owner de um grupo do jogador.
create or replace function public.is_group_admin_or_owner_for_player(p_player_id text)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.group_members gm_target
    join public.group_members gm_admin on gm_admin.group_id = gm_target.group_id
    join public.players admin_player on admin_player.id = gm_admin.player_id
    where gm_target.player_id = p_player_id
      and admin_player.creator_id = auth.uid()
      and gm_admin.role = any (array['admin', 'owner'])
  );
$$;

-- Jogadores que o usuário atual pode ler (ver "Regra da S1" acima).
create or replace function public.visible_player_ids()
returns setof text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  with my_groups as (
    select gm.group_id
    from public.group_members gm
    join public.players p on p.id = gm.player_id
    where p.creator_id = auth.uid()
  )
  select gm.player_id
  from public.group_members gm
  where gm.group_id in (select group_id from my_groups)
    and gm.player_id is not null
  union
  select l.player_id
  from public.match_lineups l
  join public.matches m on m.id = l.match_id
  where m.group_id in (select group_id from my_groups)
    and l.player_id is not null
  union
  select e.player_id
  from public.match_events e
  join public.matches m on m.id = e.match_id
  where m.group_id in (select group_id from my_groups)
    and e.player_id is not null
  union
  select e.assist_player_id
  from public.match_events e
  join public.matches m on m.id = e.match_id
  where m.group_id in (select group_id from my_groups)
    and e.assist_player_id is not null
  union
  select a.player_id
  from public.session_arrivals a
  join public.sessions s on s.id = a.session_id
  where s.group_id in (select group_id from my_groups)
    and a.player_id is not null;
$$;

-- anon também precisa de EXECUTE, senão uma policy "to public" dá erro em vez de
-- negar. Para ele auth.uid() é nulo e as funções devolvem false/zero linhas.
revoke all on function public.current_user_is_group_admin_anywhere() from public;
revoke all on function public.is_group_admin_or_owner_for_player(text) from public;
revoke all on function public.visible_player_ids() from public;
grant execute on function public.current_user_is_group_admin_anywhere() to anon, authenticated;
grant execute on function public.is_group_admin_or_owner_for_player(text) to anon, authenticated;
grant execute on function public.visible_player_ids() to anon, authenticated;

-- 2) Policies de escrita de players: mesma regra, sem subconsulta em `players`

alter policy players_insert on public.players
  with check (
    creator_id = auth.uid()
    or public.current_user_is_group_admin_anywhere()
  );

alter policy players_update on public.players
  using (
    creator_id = auth.uid()
    or public.is_group_admin_for_player(id)
  );

alter policy players_delete on public.players
  using (public.is_group_admin_for_player(id));

alter policy members_can_update_icon_and_sound on public.players
  using (
    creator_id = auth.uid()
    or public.is_group_admin_or_owner_for_player(id)
  )
  with check (
    creator_id = auth.uid()
    or public.is_group_admin_or_owner_for_player(id)
  );

-- 3) A policy de leitura (o objetivo da S1)

drop policy if exists players_select on public.players;

create policy players_select on public.players
  for select
  to public
  using (
    creator_id = (select auth.uid())
    or id in (select public.visible_player_ids())
  );

commit;

-- =====================================================================
-- DESFAZER (volta exatamente ao estado anterior; textos conferidos contra o
-- pg_policies de 14/12/2026). Rodar o bloco inteiro:
--
--   begin;
--
--   drop policy if exists players_select on public.players;
--   create policy players_select on public.players
--     for select to public using (auth.uid() is not null);
--
--   alter policy players_insert on public.players
--     with check (
--       (creator_id = auth.uid()) or (exists (
--         select 1 from group_members gm join players p on p.id = gm.player_id
--         where p.creator_id = auth.uid() and gm.role = 'admin'
--       ))
--     );
--
--   alter policy players_update on public.players
--     using (
--       (creator_id = auth.uid()) or (exists (
--         select 1
--         from group_members gm_target
--         join group_members gm_admin on gm_admin.group_id = gm_target.group_id
--         join players p_admin on p_admin.id = gm_admin.player_id
--         where gm_target.player_id = players.id
--           and p_admin.creator_id = auth.uid()
--           and gm_admin.role = 'admin'
--       ))
--     );
--
--   alter policy players_delete on public.players
--     using (
--       exists (
--         select 1
--         from group_members gm_target
--         join group_members gm_admin on gm_admin.group_id = gm_target.group_id
--         join players p_admin on p_admin.id = gm_admin.player_id
--         where gm_target.player_id = players.id
--           and p_admin.creator_id = auth.uid()
--           and gm_admin.role = 'admin'
--       )
--     );
--
--   alter policy members_can_update_icon_and_sound on public.players
--     using (
--       (creator_id = auth.uid()) or (exists (
--         select 1
--         from group_members gm_target
--         join group_members gm_admin on gm_target.group_id = gm_admin.group_id
--         join players admin_player on admin_player.id = gm_admin.player_id
--         where gm_target.player_id = players.id
--           and admin_player.creator_id = auth.uid()
--           and gm_admin.role = any (array['admin', 'owner'])
--       ))
--     )
--     with check (
--       (creator_id = auth.uid()) or (exists (
--         select 1
--         from group_members gm_target
--         join group_members gm_admin on gm_target.group_id = gm_admin.group_id
--         join players admin_player on admin_player.id = gm_admin.player_id
--         where gm_target.player_id = players.id
--           and admin_player.creator_id = auth.uid()
--           and gm_admin.role = any (array['admin', 'owner'])
--       ))
--     );
--
--   drop function if exists public.visible_player_ids();
--   drop function if exists public.is_group_admin_or_owner_for_player(text);
--   drop function if exists public.current_user_is_group_admin_anywhere();
--
--   commit;
-- =====================================================================
