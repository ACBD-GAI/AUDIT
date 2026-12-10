-- ============================================================
-- DOCFLOW - SEPARATE EMPLOYEE DOCUMENT APPROVAL SYSTEM
-- Run in Supabase project: zjuivpsvhuzceltszjut
-- Does NOT use or modify Supabase Auth users or VillFam tables.
-- ============================================================

create extension if not exists pgcrypto;

create table if not exists public.docflow_users (
  id uuid primary key default gen_random_uuid(),
  email text not null,
  full_name text not null,
  status text not null default 'active'
    check (status in ('active', 'disabled')),
  created_at timestamptz not null default now(),
  last_login_at timestamptz
);
create unique index if not exists docflow_users_email_lower_uidx
  on public.docflow_users (lower(email));

create table if not exists public.docflow_otp_challenges (
  id uuid primary key default gen_random_uuid(),
  email text not null,
  full_name text,
  purpose text not null check (purpose in ('register', 'login')),
  code_hash text not null,
  attempts integer not null default 0 check (attempts >= 0),
  expires_at timestamptz not null,
  consumed_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists docflow_otp_email_created_idx
  on public.docflow_otp_challenges (lower(email), purpose, created_at desc);
create index if not exists docflow_otp_created_idx
  on public.docflow_otp_challenges (created_at desc);

create table if not exists public.docflow_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.docflow_users(id) on delete cascade,
  token_hash text not null unique,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists docflow_sessions_user_idx
  on public.docflow_sessions (user_id, expires_at desc);

create table if not exists public.docflow_documents (
  id uuid primary key default gen_random_uuid(),
  file_name text not null,
  mime_type text,
  file_size_bytes bigint not null
    check (file_size_bytes > 0 and file_size_bytes <= 52428800),
  storage_path text not null unique,
  uploaded_by uuid not null references public.docflow_users(id),
  uploader_email text not null,
  uploader_name text not null,
  reviewer_id uuid not null references public.docflow_users(id),
  reviewer_email text not null,
  reviewer_name text not null,
  status text not null default 'uploading'
    check (status in ('uploading', 'pending', 'approved', 'rejected')),
  uploader_note text,
  reviewer_comment text,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  updated_at timestamptz not null default now(),
  constraint docflow_no_self_review check (uploaded_by <> reviewer_id)
);
create index if not exists docflow_documents_uploader_idx
  on public.docflow_documents (uploaded_by, created_at desc);
create index if not exists docflow_documents_reviewer_idx
  on public.docflow_documents (reviewer_id, status, created_at desc);

create or replace function public.docflow_touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists docflow_documents_touch_updated_at
  on public.docflow_documents;
create trigger docflow_documents_touch_updated_at
before update on public.docflow_documents
for each row execute function public.docflow_touch_updated_at();

-- These tables are only accessed by the Edge Function with its service role.
alter table public.docflow_users enable row level security;
alter table public.docflow_otp_challenges enable row level security;
alter table public.docflow_sessions enable row level security;
alter table public.docflow_documents enable row level security;

revoke all on table public.docflow_users from anon, authenticated;
revoke all on table public.docflow_otp_challenges from anon, authenticated;
revoke all on table public.docflow_sessions from anon, authenticated;
revoke all on table public.docflow_documents from anon, authenticated;

grant all on table public.docflow_users to service_role;
grant all on table public.docflow_otp_challenges to service_role;
grant all on table public.docflow_sessions to service_role;
grant all on table public.docflow_documents to service_role;

-- Private bucket. Documents are only accessed through short-lived signed URLs
-- issued by the Edge Function after it checks the DOCFLOW account and status.
insert into storage.buckets (id, name, public, file_size_limit)
values ('docflow-private-files', 'docflow-private-files', false, 52428800)
on conflict (id) do update
set public = false, file_size_limit = 52428800;

-- No anon/authenticated storage policies are created.

select 'docflow_users' as object_name, count(*) as rows from public.docflow_users
union all
select 'docflow_otp_challenges', count(*) from public.docflow_otp_challenges
union all
select 'docflow_sessions', count(*) from public.docflow_sessions
union all
select 'docflow_documents', count(*) from public.docflow_documents;
