-- نفّذ هذا الملف في Supabase > SQL Editor
create extension if not exists pgcrypto;
create table if not exists public.library_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
create table if not exists public.library_books (
  id uuid primary key,
  title text not null,
  category text not null default 'أخرى',
  author text not null default '',
  description text not null default '',
  pages integer not null default 0 check (pages >= 0),
  chapters jsonb not null default '[]'::jsonb,
  scope text not null check (scope in ('public','private')),
  owner_id uuid not null references auth.users(id) on delete cascade,
  storage_path text not null unique,
  created_at timestamptz not null default now(),
  constraint library_book_path_scope check (
    (scope='public' and storage_path like 'public/%') or
    (scope='private' and storage_path like ('private/' || owner_id::text || '/%'))
  )
);
create index if not exists library_books_scope_created_idx on public.library_books(scope,created_at desc);
create index if not exists library_books_owner_idx on public.library_books(owner_id);
alter table public.library_admins enable row level security;
alter table public.library_books enable row level security;
create or replace function public.is_library_admin() returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.library_admins a where a.user_id=auth.uid());
$$;
revoke all on function public.is_library_admin() from public;
grant execute on function public.is_library_admin() to authenticated;
drop policy if exists "admins read own admin row" on public.library_admins;
create policy "admins read own admin row" on public.library_admins for select to authenticated using (user_id=auth.uid());
drop policy if exists "members read public and own private books" on public.library_books;
create policy "members read public and own private books" on public.library_books for select to authenticated using (scope='public' or owner_id=auth.uid());
drop policy if exists "admins add public and members add private books" on public.library_books;
create policy "admins add public and members add private books" on public.library_books for insert to authenticated with check ((scope='public' and public.is_library_admin() and owner_id=auth.uid()) or (scope='private' and owner_id=auth.uid()));
drop policy if exists "admins edit public and owners edit private books" on public.library_books;
create policy "admins edit public and owners edit private books" on public.library_books for update to authenticated using ((scope='public' and public.is_library_admin()) or (scope='private' and owner_id=auth.uid())) with check ((scope='public' and public.is_library_admin()) or (scope='private' and owner_id=auth.uid()));
drop policy if exists "admins delete public and owners delete private books" on public.library_books;
create policy "admins delete public and owners delete private books" on public.library_books for delete to authenticated using ((scope='public' and public.is_library_admin()) or (scope='private' and owner_id=auth.uid()));
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('library-pdfs','library-pdfs',false,52428800,array['application/pdf'])
on conflict(id) do update set public=false,file_size_limit=52428800,allowed_mime_types=array['application/pdf'];
drop policy if exists "members read public and own private pdfs" on storage.objects;
create policy "members read public and own private pdfs" on storage.objects for select to authenticated using (bucket_id='library-pdfs' and ((storage.foldername(name))[1]='public' or ((storage.foldername(name))[1]='private' and (storage.foldername(name))[2]=auth.uid()::text)));
drop policy if exists "admin uploads public and members upload private pdfs" on storage.objects;
create policy "admin uploads public and members upload private pdfs" on storage.objects for insert to authenticated with check (bucket_id='library-pdfs' and (((storage.foldername(name))[1]='public' and public.is_library_admin()) or ((storage.foldername(name))[1]='private' and (storage.foldername(name))[2]=auth.uid()::text)));
drop policy if exists "admin updates public and owners update private pdfs" on storage.objects;
create policy "admin updates public and owners update private pdfs" on storage.objects for update to authenticated using (bucket_id='library-pdfs' and (((storage.foldername(name))[1]='public' and public.is_library_admin()) or ((storage.foldername(name))[1]='private' and (storage.foldername(name))[2]=auth.uid()::text)));
drop policy if exists "admin deletes public and owners delete private pdfs" on storage.objects;
create policy "admin deletes public and owners delete private pdfs" on storage.objects for delete to authenticated using (bucket_id='library-pdfs' and (((storage.foldername(name))[1]='public' and public.is_library_admin()) or ((storage.foldername(name))[1]='private' and (storage.foldername(name))[2]=auth.uid()::text)));
-- بعد إنشاء حسابك وتأكيده، استبدل YOUR-USER-UUID بمعرّف حسابك من Authentication > Users:
-- insert into public.library_admins(user_id) values ('YOUR-USER-UUID');
