-- SYNCRO social and cloud-world schema
-- Designed for the Supabase Free plan. Apply only to a dedicated SYNCRO project.

create table if not exists public.syncro_profiles (
    id uuid primary key references auth.users(id) on delete cascade,
    username text not null,
    display_name text not null default '',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint syncro_profiles_username_length check (char_length(username) between 3 and 24)
);

create unique index if not exists syncro_profiles_username_lower_uidx
    on public.syncro_profiles (lower(username));

create schema if not exists private;

create or replace function private.handle_new_syncro_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $
declare
    requested_username text;
    safe_username text;
    requested_display_name text;
begin
    requested_username := coalesce(nullif(new.raw_user_meta_data ->> 'username', ''), '');
    requested_display_name := coalesce(nullif(new.raw_user_meta_data ->> 'display_name', ''), '');

    if requested_username !~ '^[A-Za-z0-9_]{3,24}alter table public.syncro_profiles enable row level security;

create policy "Authenticated users can search public SYNCRO profiles"
    on public.syncro_profiles for select to authenticated
    using (true);

create policy "Users can create their own SYNCRO profile"
    on public.syncro_profiles for insert to authenticated
    with check ((select auth.uid()) = id);

create policy "Users can update their own SYNCRO profile"
    on public.syncro_profiles for update to authenticated
    using ((select auth.uid()) = id)
    with check ((select auth.uid()) = id);

create table if not exists public.syncro_friend_requests (
    id uuid primary key default gen_random_uuid(),
    sender_id uuid not null references public.syncro_profiles(id) on delete cascade,
    receiver_id uuid not null references public.syncro_profiles(id) on delete cascade,
    pair_low uuid generated always as (least(sender_id, receiver_id)) stored,
    pair_high uuid generated always as (greatest(sender_id, receiver_id)) stored,
    status text not null default 'pending'
        check (status in ('pending', 'accepted', 'declined')),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint syncro_friend_requests_no_self check (sender_id <> receiver_id)
);

create unique index if not exists syncro_friend_requests_active_pair_uidx
    on public.syncro_friend_requests (pair_low, pair_high)
    where status in ('pending', 'accepted');

create index if not exists syncro_friend_requests_receiver_status_idx
    on public.syncro_friend_requests (receiver_id, status, created_at desc);
create index if not exists syncro_friend_requests_sender_status_idx
    on public.syncro_friend_requests (sender_id, status, created_at desc);

alter table public.syncro_friend_requests enable row level security;

create policy "Users can read their own friend requests"
    on public.syncro_friend_requests for select to authenticated
    using ((select auth.uid()) = sender_id or (select auth.uid()) = receiver_id);

create policy "Users can send friend requests as themselves"
    on public.syncro_friend_requests for insert to authenticated
    with check (
        (select auth.uid()) = sender_id
        and sender_id <> receiver_id
        and status = 'pending'
    );

create policy "Receivers can accept or decline pending requests"
    on public.syncro_friend_requests for update to authenticated
    using ((select auth.uid()) = receiver_id and status = 'pending')
    with check ((select auth.uid()) = receiver_id and status in ('accepted', 'declined'));

create policy "Senders can cancel their pending requests"
    on public.syncro_friend_requests for delete to authenticated
    using ((select auth.uid()) = sender_id and status = 'pending');

create table if not exists public.syncro_world_saves (
    id uuid primary key default gen_random_uuid(),
    owner_id uuid not null references auth.users(id) on delete cascade,
    slug text not null,
    world_name text not null,
    world_data jsonb not null default '{}'::jsonb,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint syncro_world_saves_slug_length check (char_length(slug) between 1 and 64)
);

create unique index if not exists syncro_world_saves_owner_slug_uidx
    on public.syncro_world_saves (owner_id, slug);
create index if not exists syncro_world_saves_owner_updated_idx
    on public.syncro_world_saves (owner_id, updated_at desc);

alter table public.syncro_world_saves enable row level security;

create policy "Users can read their own saved worlds"
    on public.syncro_world_saves for select to authenticated
    using ((select auth.uid()) = owner_id);

create policy "Users can create their own saved worlds"
    on public.syncro_world_saves for insert to authenticated
    with check ((select auth.uid()) = owner_id);

create policy "Users can update their own saved worlds"
    on public.syncro_world_saves for update to authenticated
    using ((select auth.uid()) = owner_id)
    with check ((select auth.uid()) = owner_id);

create policy "Users can delete their own saved worlds"
    on public.syncro_world_saves for delete to authenticated
    using ((select auth.uid()) = owner_id);

grant select, insert on public.syncro_profiles to authenticated;
grant update (username, display_name, updated_at) on public.syncro_profiles to authenticated;
grant select, insert, delete on public.syncro_friend_requests to authenticated;
grant update (status, updated_at) on public.syncro_friend_requests to authenticated;
grant select, insert, delete on public.syncro_world_saves to authenticated;
grant update (slug, world_name, world_data, updated_at) on public.syncro_world_saves to authenticated;
 then
        requested_username := 'user_' || left(new.id::text, 8);
    end if;

    safe_username := requested_username;
    if exists (
        select 1
        from public.syncro_profiles p
        where lower(p.username) = lower(safe_username)
    ) then
        safe_username := 'user_' || left(new.id::text, 8);
    end if;

    insert into public.syncro_profiles (id, username, display_name)
    values (
        new.id,
        safe_username,
        coalesce(nullif(requested_display_name, ''), safe_username)
    )
    on conflict (id) do nothing;

    return new;
end;
$;

revoke all on function private.handle_new_syncro_user() from public, anon, authenticated;

drop trigger if exists on_syncro_auth_user_created on auth.users;
create trigger on_syncro_auth_user_created
    after insert on auth.users
    for each row execute function private.handle_new_syncro_user();

alter table public.syncro_profiles enable row level security;

create policy "Authenticated users can search public SYNCRO profiles"
    on public.syncro_profiles for select to authenticated
    using (true);

create policy "Users can create their own SYNCRO profile"
    on public.syncro_profiles for insert to authenticated
    with check ((select auth.uid()) = id);

create policy "Users can update their own SYNCRO profile"
    on public.syncro_profiles for update to authenticated
    using ((select auth.uid()) = id)
    with check ((select auth.uid()) = id);

create table if not exists public.syncro_friend_requests (
    id uuid primary key default gen_random_uuid(),
    sender_id uuid not null references public.syncro_profiles(id) on delete cascade,
    receiver_id uuid not null references public.syncro_profiles(id) on delete cascade,
    pair_low uuid generated always as (least(sender_id, receiver_id)) stored,
    pair_high uuid generated always as (greatest(sender_id, receiver_id)) stored,
    status text not null default 'pending'
        check (status in ('pending', 'accepted', 'declined')),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint syncro_friend_requests_no_self check (sender_id <> receiver_id)
);

create unique index if not exists syncro_friend_requests_active_pair_uidx
    on public.syncro_friend_requests (pair_low, pair_high)
    where status in ('pending', 'accepted');

create index if not exists syncro_friend_requests_receiver_status_idx
    on public.syncro_friend_requests (receiver_id, status, created_at desc);
create index if not exists syncro_friend_requests_sender_status_idx
    on public.syncro_friend_requests (sender_id, status, created_at desc);

alter table public.syncro_friend_requests enable row level security;

create policy "Users can read their own friend requests"
    on public.syncro_friend_requests for select to authenticated
    using ((select auth.uid()) = sender_id or (select auth.uid()) = receiver_id);

create policy "Users can send friend requests as themselves"
    on public.syncro_friend_requests for insert to authenticated
    with check (
        (select auth.uid()) = sender_id
        and sender_id <> receiver_id
        and status = 'pending'
    );

create policy "Receivers can accept or decline pending requests"
    on public.syncro_friend_requests for update to authenticated
    using ((select auth.uid()) = receiver_id and status = 'pending')
    with check ((select auth.uid()) = receiver_id and status in ('accepted', 'declined'));

create policy "Senders can cancel their pending requests"
    on public.syncro_friend_requests for delete to authenticated
    using ((select auth.uid()) = sender_id and status = 'pending');

create table if not exists public.syncro_world_saves (
    id uuid primary key default gen_random_uuid(),
    owner_id uuid not null references auth.users(id) on delete cascade,
    slug text not null,
    world_name text not null,
    world_data jsonb not null default '{}'::jsonb,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint syncro_world_saves_slug_length check (char_length(slug) between 1 and 64)
);

create unique index if not exists syncro_world_saves_owner_slug_uidx
    on public.syncro_world_saves (owner_id, slug);
create index if not exists syncro_world_saves_owner_updated_idx
    on public.syncro_world_saves (owner_id, updated_at desc);

alter table public.syncro_world_saves enable row level security;

create policy "Users can read their own saved worlds"
    on public.syncro_world_saves for select to authenticated
    using ((select auth.uid()) = owner_id);

create policy "Users can create their own saved worlds"
    on public.syncro_world_saves for insert to authenticated
    with check ((select auth.uid()) = owner_id);

create policy "Users can update their own saved worlds"
    on public.syncro_world_saves for update to authenticated
    using ((select auth.uid()) = owner_id)
    with check ((select auth.uid()) = owner_id);

create policy "Users can delete their own saved worlds"
    on public.syncro_world_saves for delete to authenticated
    using ((select auth.uid()) = owner_id);

grant select, insert on public.syncro_profiles to authenticated;
grant update (username, display_name, updated_at) on public.syncro_profiles to authenticated;
grant select, insert, delete on public.syncro_friend_requests to authenticated;
grant update (status, updated_at) on public.syncro_friend_requests to authenticated;
grant select, insert, delete on public.syncro_world_saves to authenticated;
grant update (slug, world_name, world_data, updated_at) on public.syncro_world_saves to authenticated;
