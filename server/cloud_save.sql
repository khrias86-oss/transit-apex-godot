-- Trans Empire 이어 하기 서버. 표는 바깥에서 볼 수 없고, 아래 te_ 함수로만 드나든다.
create extension if not exists pgcrypto with schema extensions;

create table public.te_players (
  id text primary key,
  pw text not null,
  created_at timestamptz not null default now(),
  fails int not null default 0,
  locked_until timestamptz
);
create table public.te_sessions (
  token_hash text primary key,
  player text not null references public.te_players(id) on delete cascade,
  device text not null default '',
  used_at timestamptz not null default now()
);
create index te_sessions_player on public.te_sessions(player);
create table public.te_saves (
  player text not null references public.te_players(id) on delete cascade,
  rev int not null,
  data text not null,
  note jsonb not null default '{}'::jsonb,
  device text not null default '',
  saved_at timestamptz not null default now(),
  primary key (player, rev)
);
alter table public.te_players enable row level security;
alter table public.te_sessions enable row level security;
alter table public.te_saves enable row level security;
revoke all on public.te_players, public.te_sessions, public.te_saves from anon, authenticated;

create function public._te_open(p_player text, p_device text) returns text
language plpgsql security definer set search_path = '' as $$
declare t text := encode(extensions.gen_random_bytes(32), 'hex');
begin
  insert into public.te_sessions(token_hash, player, device) values (encode(extensions.digest(t, 'sha256'), 'hex'), p_player, left(coalesce(p_device, ''), 40));
  delete from public.te_sessions s where s.player = p_player and s.token_hash not in (select x.token_hash from public.te_sessions x where x.player = p_player order by x.used_at desc limit 10);
  return t;
end $$;

create function public._te_who(p_token text) returns text
language plpgsql security definer set search_path = '' as $$
declare who text;
begin
  update public.te_sessions set used_at = now() where token_hash = encode(extensions.digest(coalesce(p_token, ''), 'sha256'), 'hex') and used_at > now() - interval '180 days' returning player into who;
  return who;
end $$;

create function public.te_signup(p_id text, p_pw text, p_device text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare i text := lower(trim(coalesce(p_id, '')));
begin
  if i !~ '^[a-z0-9가-힣_]{2,20}$' then return '{"ok":false,"why":"id"}'; end if;
  if length(coalesce(p_pw, '')) < 8 or octet_length(p_pw) > 72 then return '{"ok":false,"why":"pw"}'; end if;
  if (select count(*) from public.te_players where created_at > now() - interval '1 day') >= 300 then return '{"ok":false,"why":"busy"}'; end if;
  insert into public.te_players(id, pw) values (i, extensions.crypt(p_pw, extensions.gen_salt('bf', 10))) on conflict do nothing;
  if not found then return '{"ok":false,"why":"taken"}'; end if;
  return jsonb_build_object('ok', true, 'id', i, 'token', public._te_open(i, p_device), 'rev', 0);
end $$;

create function public.te_login(p_id text, p_pw text, p_device text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u public.te_players;
begin
  select * into u from public.te_players where id = lower(trim(coalesce(p_id, ''))) for update;
  if u.id is null then return '{"ok":false,"why":"wrong"}'; end if;
  if u.locked_until > now() then return '{"ok":false,"why":"locked"}'; end if;
  if u.pw <> extensions.crypt(left(coalesce(p_pw, ''), 72), u.pw) then
    update public.te_players set fails = case when fails >= 7 then 0 else fails + 1 end, locked_until = case when fails >= 7 then now() + interval '15 minutes' end where id = u.id;
    return '{"ok":false,"why":"wrong"}';
  end if;
  update public.te_players set fails = 0, locked_until = null where id = u.id;
  return jsonb_build_object('ok', true, 'id', u.id, 'token', public._te_open(u.id, p_device), 'rev', coalesce((select max(rev) from public.te_saves where player = u.id), 0));
end $$;

create function public.te_peek(p_token text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare who text := public._te_who(p_token); r public.te_saves;
begin
  if who is null then return '{"ok":false,"why":"token"}'; end if;
  select player, rev, ''::text, note, device, saved_at into r from public.te_saves where player = who order by rev desc limit 1;
  return jsonb_build_object('ok', true, 'rev', coalesce(r.rev, 0), 'note', r.note, 'device', r.device, 'saved_at', extract(epoch from r.saved_at));
end $$;

create function public.te_get(p_token text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare who text := public._te_who(p_token); r public.te_saves;
begin
  if who is null then return '{"ok":false,"why":"token"}'; end if;
  select * into r from public.te_saves where player = who order by rev desc limit 1;
  if r.rev is null then return '{"ok":false,"why":"empty"}'; end if;
  return jsonb_build_object('ok', true, 'rev', r.rev, 'data', r.data);
end $$;

-- p_base: 이 기기가 마지막으로 본 판 번호. 그 사이 다른 기기가 올렸으면 덮어쓰지 않고 알린다
create function public.te_put(p_token text, p_base int, p_data text, p_note jsonb default '{}', p_device text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare who text := public._te_who(p_token); top int;
begin
  if who is null then return '{"ok":false,"why":"token"}'; end if;
  if length(coalesce(p_data, '')) not between 16 and 8000000 or length(coalesce(p_note, '{}')::text) > 1000 then return '{"ok":false,"why":"size"}'; end if;
  perform 1 from public.te_players where id = who for update;
  select coalesce(max(rev), 0) into top from public.te_saves where player = who;
  if p_base is distinct from top then return jsonb_build_object('ok', false, 'why', 'newer', 'rev', top); end if;
  if exists (select 1 from public.te_saves where player = who and rev = top and saved_at > now() - interval '5 seconds') then return '{"ok":false,"why":"fast"}'; end if;
  insert into public.te_saves(player, rev, data, note, device) values (who, top + 1, p_data, coalesce(p_note, '{}'), left(coalesce(p_device, ''), 40));
  delete from public.te_saves where player = who and rev < top - 1;
  return jsonb_build_object('ok', true, 'rev', top + 1);
end $$;

create function public.te_logout(p_token text) returns jsonb
language sql security definer set search_path = '' as $$
  with d as (delete from public.te_sessions where token_hash = encode(extensions.digest(coalesce(p_token, ''), 'sha256'), 'hex') returning 1) select '{"ok":true}'::jsonb from (select count(*) from d) x;
$$;

create function public.te_delete(p_token text, p_pw text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare who text := public._te_who(p_token);
begin
  if who is null then return '{"ok":false,"why":"token"}'; end if;
  delete from public.te_players where id = who and pw = extensions.crypt(left(coalesce(p_pw, ''), 72), pw);
  if not found then return '{"ok":false,"why":"wrong"}'; end if;
  return '{"ok":true}';
end $$;

revoke all on function public._te_open(text, text), public._te_who(text) from public, anon, authenticated;
revoke all on function public.te_signup(text, text, text), public.te_login(text, text, text), public.te_peek(text), public.te_get(text), public.te_put(text, int, text, jsonb, text), public.te_logout(text), public.te_delete(text, text) from public;
grant execute on function public.te_signup(text, text, text), public.te_login(text, text, text), public.te_peek(text), public.te_get(text), public.te_put(text, int, text, jsonb, text), public.te_logout(text), public.te_delete(text, text) to anon, authenticated;
