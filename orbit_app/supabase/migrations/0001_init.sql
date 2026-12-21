-- ORBIT Datenbankschema v0 (PostgreSQL / Supabase)
-- Status: Entwurf. Noch nicht in einer echten Supabase-Instanz getestet.
-- Wichtig: XP, Level und Freischaltungen duerfen NUR der Server schreiben.

create extension if not exists pgcrypto;

-- ===== Profile =====
create table profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  username      text unique not null check (username ~ '^[a-z0-9_]{3,20}$'),
  display_name  text check (char_length(display_name) <= 40),
  bio           text check (char_length(bio) <= 160),
  avatar_config jsonb not null default '{}'::jsonb,
  age_confirmed boolean not null default false,  -- Mindestalter bestaetigt (kein Geburtsdatum)
  xp_total      numeric not null default 0,      -- nur Server
  level         int not null default 1,          -- nur Server
  created_at    timestamptz not null default now()
);

-- ===== Inhalte =====
create table posts (
  id           uuid primary key default gen_random_uuid(),
  author_id    uuid not null references profiles(id) on delete cascade,
  body         text check (char_length(body) <= 1000),
  image_path   text,
  content_hash text,            -- fuer Duplikat-Erkennung (Spam)
  category     text,
  created_at   timestamptz not null default now(),
  deleted_at   timestamptz
);
create index posts_author_created on posts (author_id, created_at desc);
create index posts_created on posts (created_at desc);

create table comments (
  id         uuid primary key default gen_random_uuid(),
  post_id    uuid not null references posts(id) on delete cascade,
  author_id  uuid not null references profiles(id) on delete cascade,
  body       text not null check (char_length(body) <= 500),
  created_at timestamptz not null default now()
);

create table reactions (
  post_id    uuid not null references posts(id) on delete cascade,
  user_id    uuid not null references profiles(id) on delete cascade,
  kind       text not null default 'like',
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table follows (
  follower_id uuid not null references profiles(id) on delete cascade,
  followee_id uuid not null references profiles(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (follower_id, followee_id),
  check (follower_id <> followee_id)
);

-- ===== Sicherheit und Moderation =====
create table blocks (
  blocker_id uuid not null references profiles(id) on delete cascade,
  blocked_id uuid not null references profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id)
);

create table reports (
  id          uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references profiles(id) on delete cascade,
  post_id     uuid references posts(id) on delete set null,
  user_id     uuid references profiles(id) on delete set null,
  reason      text not null,
  status      text not null default 'open',
  created_at  timestamptz not null default now()
);

-- ===== Progression =====
create table xp_daily (
  user_id      uuid not null references profiles(id) on delete cascade,
  day          date not null,
  post_xp      numeric not null default 0,
  resonance_xp numeric not null default 0,
  follow_xp    numeric not null default 0,
  primary key (user_id, day)
);

create table avatar_items (
  id             text primary key,
  name           text not null,
  slot           text not null,            -- z.B. hair, top, accessory
  required_level int not null default 1,
  premium        boolean not null default false
);

create table user_items (
  user_id     uuid not null references profiles(id) on delete cascade,
  item_id     text not null references avatar_items(id),
  source      text not null default 'level',  -- level | purchase
  unlocked_at timestamptz not null default now(),
  primary key (user_id, item_id)
);

-- ===== NOVA =====
create table nova_usage (
  user_id  uuid not null references profiles(id) on delete cascade,
  day      date not null default current_date,
  requests int not null default 0,
  primary key (user_id, day)
);

-- ===== Row Level Security =====
alter table profiles     enable row level security;
alter table posts        enable row level security;
alter table comments     enable row level security;
alter table reactions    enable row level security;
alter table follows      enable row level security;
alter table blocks       enable row level security;
alter table reports      enable row level security;
alter table xp_daily     enable row level security;
alter table user_items   enable row level security;
alter table nova_usage   enable row level security;

-- Profile: lesbar fuer alle, aendern darf nur man selbst, und nur harmlose Spalten
create policy profiles_read on profiles for select using (true);
create policy profiles_insert_own on profiles for insert with check (auth.uid() = id);
create policy profiles_update_own on profiles for update
  using (auth.uid() = id) with check (auth.uid() = id);
revoke update on profiles from authenticated;
grant update (display_name, bio, avatar_config) on profiles to authenticated;
-- xp_total, level, username bleiben fuer Clients gesperrt (Server nutzt service_role)

-- Posts: sichtbar, wenn nicht geloescht und Autor mich nicht blockiert hat
create policy posts_read on posts for select using (
  deleted_at is null
  and not exists (
    select 1 from blocks b where b.blocker_id = posts.author_id and b.blocked_id = auth.uid()
  )
);
create policy posts_insert_own on posts for insert with check (auth.uid() = author_id);
create policy posts_update_own on posts for update
  using (auth.uid() = author_id) with check (auth.uid() = author_id);

create policy comments_read on comments for select using (true);
create policy comments_insert_own on comments for insert with check (auth.uid() = author_id);

create policy reactions_read on reactions for select using (true);
create policy reactions_insert_own on reactions for insert with check (auth.uid() = user_id);
create policy reactions_delete_own on reactions for delete using (auth.uid() = user_id);

create policy follows_read on follows for select using (true);
create policy follows_insert_own on follows for insert with check (auth.uid() = follower_id);
create policy follows_delete_own on follows for delete using (auth.uid() = follower_id);

create policy blocks_own on blocks for all
  using (auth.uid() = blocker_id) with check (auth.uid() = blocker_id);

create policy reports_insert_own on reports for insert with check (auth.uid() = reporter_id);
-- reports lesen: nur Moderation (service_role), keine Policy fuer normale Nutzer

create policy xp_daily_read_own on xp_daily for select using (auth.uid() = user_id);
create policy user_items_read_own on user_items for select using (auth.uid() = user_id);
-- nova_usage: keine Client-Policy, nur Server
