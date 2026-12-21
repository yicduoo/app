-- ORBIT Migration 0002
-- Voraussetzung: 0001_init.sql (frueher schema.sql) wurde bereits ausgefuehrt.
--
-- 1) Explizite Grants: Seit Supabase die Data-API-Rechte fuer neue Tabellen nicht mehr
--    automatisch vergibt, braucht jede Tabelle ausdrueckliche GRANTs. Ohne sie meldet die
--    API "permission denied" (Fehlercode 42501).
--    Grants erlauben eine Operation grundsaetzlich, Row Level Security (RLS) bestimmt,
--    auf welche Zeilen sie wirkt. Beides zusammen schuetzt die Daten.
-- 2) Trigger, der bei jeder Registrierung automatisch ein Profil anlegt.
-- 3) RLS fuer den (oeffentlich lesbaren) Item-Katalog.

-- ===== RLS fuer den Item-Katalog =====
alter table public.avatar_items enable row level security;
create policy avatar_items_read on public.avatar_items for select using (true);

-- ===== Grants fuer eingeloggte Nutzer (Rolle "authenticated") =====
-- Bewusst KEINE Grants fuer "anon": ORBIT ist nur mit Login nutzbar.
grant select on public.profiles     to authenticated;
-- profiles: update nur auf harmlose Spalten (bereits in 0001 per Spaltenrecht gesetzt)

grant select, insert on public.posts to authenticated;
grant update (deleted_at) on public.posts to authenticated;  -- "Loeschen" = soft delete

grant select, insert         on public.comments  to authenticated;
grant select, insert, delete on public.reactions to authenticated;
grant select, insert, delete on public.follows   to authenticated;
grant select, insert, delete on public.blocks    to authenticated;
grant insert                 on public.reports   to authenticated;

grant select on public.xp_daily     to authenticated;
grant select on public.user_items   to authenticated;
grant select on public.avatar_items to authenticated;
-- nova_usage: absichtlich kein Grant, nur der Server (service_role) darf darauf zugreifen

-- ===== Grants fuer den Server (Rolle "service_role", fuer Edge Functions) =====
grant select, insert, update, delete on all tables in schema public to service_role;

-- ===== Profil automatisch bei Registrierung anlegen =====
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, username)
  values (new.id, 'user_' || substr(replace(new.id::text, '-', ''), 1, 8));
  return new;
end;
$$;

-- Die Funktion darf nur vom Trigger aufgerufen werden, nicht ueber die API
revoke execute on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ===== Blockieren korrekt durchsetzen =====
-- Problem: Die Posts-Regel muss in "blocks" nachsehen, ob der Autor den Betrachter blockiert hat.
-- Der Betrachter darf diese Zeile wegen RLS aber nicht lesen (und soll nicht erfahren, dass er
-- blockiert wurde). Loesung: eine Hilfsfunktion, die mit erhoehten Rechten (security definer)
-- nur ein Ja/Nein zurueckgibt.
create or replace function public.is_blocked_by(author uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.blocks b
    where b.blocker_id = author and b.blocked_id = auth.uid()
  );
$$;

revoke execute on function public.is_blocked_by(uuid) from public, anon;
grant execute on function public.is_blocked_by(uuid) to authenticated;

drop policy posts_read on public.posts;
create policy posts_read on public.posts for select using (
  deleted_at is null and not public.is_blocked_by(author_id)
);
