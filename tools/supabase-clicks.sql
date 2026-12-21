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
