create table if not exists public.results (
  id bigint generated always as identity primary key,
  client_id uuid not null unique,
  nick text not null,
  score integer not null,
  lv integer not null default 1,
  src text not null default 'pc',
  played_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists results_rank_idx on public.results (score desc, played_at asc);

alter table public.results enable row level security;

create or replace function public.submit_result(
  p_client_id uuid,
  p_nick text,
  p_score integer,
  p_lv integer,
  p_src text,
  p_played_at timestamptz
) returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  r public.results;
  rk integer;
  tot integer;
begin
  insert into public.results (client_id, nick, score, lv, src, played_at)
  values (
    p_client_id,
    left(coalesce(nullif(btrim(p_nick), ''), '이름 없음'), 20),
    greatest(coalesce(p_score, 0), 0),
    coalesce(p_lv, 1),
    left(coalesce(p_src, 'pc'), 10),
    coalesce(p_played_at, now())
  )
  on conflict (client_id) do nothing;

  select * into r from public.results where client_id = p_client_id;
  select count(*) + 1 into rk from public.results
    where score > r.score or (score = r.score and played_at < r.played_at);
  select count(*) into tot from public.results;

  return json_build_object('no', r.id, 'rank', rk, 'total', tot);
end;
$$;

create or replace function public.get_ranking(p_limit integer default 5)
returns table (nick text, score integer, lv integer, played_at timestamptz, client_id uuid)
language sql
stable
security definer
set search_path = public
as $$
  select nick, score, lv, played_at, client_id
  from public.results
  order by score desc, played_at asc
  limit least(greatest(coalesce(p_limit, 5), 1), 100);
$$;

revoke all on function public.submit_result(uuid, text, integer, integer, text, timestamptz) from public;
revoke all on function public.get_ranking(integer) from public;
grant execute on function public.submit_result(uuid, text, integer, integer, text, timestamptz) to anon, authenticated;
grant execute on function public.get_ranking(integer) to anon, authenticated;

create table if not exists public.link_clicks (
  k text not null,
  src text not null default 'web',
  label text not null default '',
  n bigint not null default 0,
  last_at timestamptz not null default now(),
  primary key (k, src)
);

alter table public.link_clicks enable row level security;

create or replace function public.hit_links(p_items jsonb)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  it jsonb;
  c integer := 0;
begin
  if jsonb_typeof(p_items) <> 'array' then return 0; end if;
  for it in select * from jsonb_array_elements(p_items) limit 200 loop
    insert into public.link_clicks (k, src, label, n, last_at)
    values (
      left(coalesce(it->>'k', ''), 80),
      left(coalesce(nullif(it->>'s', ''), 'web'), 10),
      left(coalesce(it->>'l', ''), 80),
      1,
      now()
    )
    on conflict (k, src) do update
      set n = public.link_clicks.n + 1, label = excluded.label, last_at = now();
    c := c + 1;
  end loop;
  return c;
end;
$$;

create table if not exists public.click_admin (
  id integer primary key default 1 check (id = 1),
  pw_hash text not null
);
alter table public.click_admin enable row level security;
revoke all on table public.click_admin from anon, authenticated;

drop function if exists public.get_link_clicks();
create or replace function public.get_link_clicks(p_pw text)
returns table (k text, src text, label text, n bigint, last_at timestamptz)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not exists (select 1 from public.click_admin a where a.id = 1 and a.pw_hash = encode(sha256(convert_to(coalesce(p_pw, ''), 'UTF8')), 'hex')) then
    raise exception 'bad password' using errcode = '28P01';
  end if;
  return query select c.k, c.src, c.label, c.n, c.last_at from public.link_clicks c order by c.n desc;
end;
$$;

revoke all on function public.hit_links(jsonb) from public;
revoke all on function public.get_link_clicks(text) from public;
grant execute on function public.hit_links(jsonb) to anon, authenticated;
grant execute on function public.get_link_clicks(text) to anon, authenticated;

create table if not exists public.rhythm_logs (
  id bigint generated always as identity primary key,
  client_id uuid not null unique,
  nick text not null default '이름 없음',
  song text not null,
  custom boolean not null default false,
  diff text not null,
  score integer not null,
  cleared boolean not null,
  cause text,
  apple integer not null default 0,
  good integer not null default 0,
  soso integer not null default 0,
  meh integer not null default 0,
  yuck integer not null default 0,
  good_apples integer not null default 0,
  bad_apples integer not null default 0,
  max_combo integer not null default 0,
  lv integer not null default 1,
  src text not null default 'pc',
  played_at timestamptz not null default now()
);
create index if not exists rhythm_logs_at_idx on public.rhythm_logs (played_at desc);
alter table public.rhythm_logs enable row level security;

create table if not exists public.board_logs (
  id bigint generated always as identity primary key,
  client_id uuid not null unique,
  mode text not null,
  players integer not null,
  humans integer not null default 0,
  bots integer not null default 0,
  friends integer not null default 0,
  goal integer not null,
  total integer not null,
  passed boolean not null,
  winners text,
  detail jsonb not null default '[]'::jsonb,
  src text not null default 'pc',
  played_at timestamptz not null default now()
);
create index if not exists board_logs_at_idx on public.board_logs (played_at desc);
alter table public.board_logs enable row level security;

create or replace function public.log_rhythm(p jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.rhythm_logs (client_id, nick, song, custom, diff, score, cleared, cause, apple, good, soso, meh, yuck, good_apples, bad_apples, max_combo, lv, src)
  values (
    (p->>'id')::uuid,
    left(coalesce(nullif(btrim(p->>'nick'), ''), '이름 없음'), 20),
    left(coalesce(nullif(btrim(p->>'song'), ''), '?'), 60),
    coalesce((p->>'custom')::boolean, false),
    left(coalesce(p->>'diff', '?'), 10),
    greatest(least(coalesce((p->>'score')::integer, 0), 100000000), 0),
    coalesce((p->>'cleared')::boolean, false),
    left(p->>'cause', 40),
    greatest(coalesce((p->>'apple')::integer, 0), 0),
    greatest(coalesce((p->>'good')::integer, 0), 0),
    greatest(coalesce((p->>'soso')::integer, 0), 0),
    greatest(coalesce((p->>'meh')::integer, 0), 0),
    greatest(coalesce((p->>'yuck')::integer, 0), 0),
    greatest(coalesce((p->>'goodApples')::integer, 0), 0),
    greatest(coalesce((p->>'badApples')::integer, 0), 0),
    greatest(coalesce((p->>'maxCombo')::integer, 0), 0),
    greatest(coalesce((p->>'lv')::integer, 1), 1),
    left(coalesce(p->>'src', 'pc'), 10)
  )
  on conflict (client_id) do nothing;
end;
$$;

create or replace function public.log_board(p jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.board_logs (client_id, mode, players, humans, bots, friends, goal, total, passed, winners, detail, src)
  values (
    (p->>'id')::uuid,
    left(coalesce(p->>'mode', 'local'), 10),
    least(greatest(coalesce((p->>'players')::integer, 0), 0), 5),
    least(greatest(coalesce((p->>'humans')::integer, 0), 0), 5),
    least(greatest(coalesce((p->>'bots')::integer, 0), 0), 5),
    least(greatest(coalesce((p->>'friends')::integer, 0), 0), 5),
    coalesce((p->>'goal')::integer, 0),
    coalesce((p->>'total')::integer, 0),
    coalesce((p->>'passed')::boolean, false),
    left(p->>'winners', 80),
    case when jsonb_typeof(p->'detail') = 'array' and length((p->'detail')::text) < 4000 then p->'detail' else '[]'::jsonb end,
    left(coalesce(p->>'src', 'pc'), 10)
  )
  on conflict (client_id) do nothing;
end;
$$;

create or replace function public.get_play_logs(p_pw text)
returns json
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not exists (select 1 from public.click_admin a where a.id = 1 and a.pw_hash = encode(sha256(convert_to(coalesce(p_pw, ''), 'UTF8')), 'hex')) then
    raise exception 'bad password' using errcode = '28P01';
  end if;
  return json_build_object(
    'rhythm', coalesce((select json_agg(r) from (select nick, song, custom, diff, score, cleared, cause, apple, good, soso, meh, yuck, good_apples, bad_apples, max_combo, lv, src, played_at from public.rhythm_logs order by played_at desc limit 200) r), '[]'::json),
    'rhythm_n', (select count(*) from public.rhythm_logs),
    'board', coalesce((select json_agg(b) from (select mode, players, humans, bots, friends, goal, total, passed, winners, detail, src, played_at from public.board_logs order by played_at desc limit 200) b), '[]'::json),
    'board_n', (select count(*) from public.board_logs),
    'game', coalesce((select json_agg(g) from (select nick, score, lv, src, played_at from public.results order by played_at desc limit 200) g), '[]'::json),
    'game_n', (select count(*) from public.results)
  );
end;
$$;

revoke all on function public.log_rhythm(jsonb) from public;
revoke all on function public.log_board(jsonb) from public;
revoke all on function public.get_play_logs(text) from public;
grant execute on function public.log_rhythm(jsonb) to anon, authenticated;
grant execute on function public.log_board(jsonb) to anon, authenticated;
grant execute on function public.get_play_logs(text) to anon, authenticated;
