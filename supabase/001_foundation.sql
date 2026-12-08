-- Draft schema; apply only to a disposable development project pending security review.
create table public.organisations(id uuid primary key default gen_random_uuid(), name text not null);
create table public.memberships(org_id uuid references public.organisations(id), user_id uuid references auth.users(id), role text not null check(role in ('admin','clinician','observer')), primary key(org_id,user_id));
create table public.profiles(id uuid primary key default gen_random_uuid(), org_id uuid not null references public.organisations(id), pseudonym text not null, communication text, accessibility text, channels text[], unique(org_id,id));
create table public.observations(id uuid primary key default gen_random_uuid(), org_id uuid not null, profile_id uuid not null, observed_at timestamptz not null, recorded_at timestamptz not null default now(), recorded_by uuid not null default auth.uid() references auth.users(id), antecedent text, behaviour text not null, consequence text, source text not null, duration_seconds numeric check(duration_seconds>=0), foreign key(org_id,profile_id) references public.profiles(org_id,id));
alter table public.organisations enable row level security;
alter table public.memberships enable row level security;
alter table public.profiles enable row level security;
alter table public.observations enable row level security;
create policy own_membership on public.memberships for select to authenticated using(user_id=auth.uid());
create policy org_read on public.organisations for select to authenticated using(exists(select 1 from public.memberships m where m.org_id=id and m.user_id=auth.uid()));
create policy profile_read on public.profiles for select to authenticated using(exists(select 1 from public.memberships m where m.org_id=profiles.org_id and m.user_id=auth.uid()));
create policy observation_read on public.observations for select to authenticated using(exists(select 1 from public.memberships m where m.org_id=observations.org_id and m.user_id=auth.uid()));
create policy profile_insert on public.profiles for insert to authenticated with check(exists(select 1 from public.memberships m where m.org_id=profiles.org_id and m.user_id=auth.uid() and m.role in ('admin','clinician')));
create policy observation_insert on public.observations for insert to authenticated with check(recorded_by=auth.uid() and exists(select 1 from public.memberships m where m.org_id=observations.org_id and m.user_id=auth.uid()));
-- No client update/delete or membership administration policies yet. Participant-level access, consent, audit and amendment workflows remain required.
