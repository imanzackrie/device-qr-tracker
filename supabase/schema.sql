-- the company Device QR Tracker - database schema
-- TESTING MODE policies: anyone with the anon key can read/edit. Tighten before real use.

-- One table per branch (named after the Excel sheets) + a combined read-only view for the app.
create or replace function public.touch_updated_at() returns trigger language plpgsql set search_path = '' as $$ begin new.updated_at = now(); return new; end $$;
create table if not exists public.branches (table_name text primary key, display_name text not null, excel_sheet text not null, sort int not null);
alter table public.branches enable row level security;
create policy "test read branches" on public.branches for select to anon, authenticated using (true);
insert into public.branches values ('mkg_hq','MKG HQ (Sg. Buloh)','MKG HQ',0) on conflict (table_name) do update set display_name=excluded.display_name;
create table if not exists public.mkg_hq (
  id              text primary key,
  type            text not null default 'PC' check (type in ('PC','Laptop','Printer')),
  assigned_user   text,
  department      text,
  license_status  text not null default 'NOT STARTED' check (license_status in ('LICENSED','UNLICENSED','IN PROGRESS','NOT STARTED','N/A')),
  license_score   int,
  last_audit      date,
  audited_by      text,
  notes           text,
  software        jsonb not null default '[]'::jsonb,
  is_sample       boolean not null default false,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
comment on table public.mkg_hq is 'Devices at branch: MKG HQ (Sg. Buloh) (Excel sheet "MKG HQ")';
create trigger mkg_hq_touch before update on public.mkg_hq for each row execute function public.touch_updated_at();
alter table public.mkg_hq enable row level security;
create policy "test read" on public.mkg_hq for select to anon, authenticated using (true);
create policy "test write" on public.mkg_hq for all to anon, authenticated using (true) with check (true);
insert into public.branches values ('mfg','MFG (Subang / Shah Alam)','MFG',1) on conflict (table_name) do update set display_name=excluded.display_name;
create table if not exists public.mfg (
  id              text primary key,
  type            text not null default 'PC' check (type in ('PC','Laptop','Printer')),
  assigned_user   text,
  department      text,
  license_status  text not null default 'NOT STARTED' check (license_status in ('LICENSED','UNLICENSED','IN PROGRESS','NOT STARTED','N/A')),
  license_score   int,
  last_audit      date,
  audited_by      text,
  notes           text,
  software        jsonb not null default '[]'::jsonb,
  is_sample       boolean not null default false,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
comment on table public.mfg is 'Devices at branch: MFG (Subang / Shah Alam) (Excel sheet "MFG")';
create trigger mfg_touch before update on public.mfg for each row execute function public.touch_updated_at();
alter table public.mfg enable row level security;
create policy "test read" on public.mfg for select to anon, authenticated using (true);
create policy "test write" on public.mfg for all to anon, authenticated using (true) with check (true);
insert into public.branches values ('nilam_makmur','Nilam Makmur','Nilam Makmur',2) on conflict (table_name) do update set display_name=excluded.display_name;
create table if not exists public.nilam_makmur (
  id              text primary key,
  type            text not null default 'PC' check (type in ('PC','Laptop','Printer')),
  assigned_user   text,
  department      text,
  license_status  text not null default 'NOT STARTED' check (license_status in ('LICENSED','UNLICENSED','IN PROGRESS','NOT STARTED','N/A')),
  license_score   int,
  last_audit      date,
  audited_by      text,
  notes           text,
  software        jsonb not null default '[]'::jsonb,
  is_sample       boolean not null default false,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
comment on table public.nilam_makmur is 'Devices at branch: Nilam Makmur (Excel sheet "Nilam Makmur")';
create trigger nilam_makmur_touch before update on public.nilam_makmur for each row execute function public.touch_updated_at();
alter table public.nilam_makmur enable row level security;
create policy "test read" on public.nilam_makmur for select to anon, authenticated using (true);
create policy "test write" on public.nilam_makmur for all to anon, authenticated using (true) with check (true);
insert into public.branches values ('aristone','Aristone (Sg. Buloh)','Aristone',3) on conflict (table_name) do update set display_name=excluded.display_name;
create table if not exists public.aristone (
  id              text primary key,
  type            text not null default 'PC' check (type in ('PC','Laptop','Printer')),
  assigned_user   text,
  department      text,
  license_status  text not null default 'NOT STARTED' check (license_status in ('LICENSED','UNLICENSED','IN PROGRESS','NOT STARTED','N/A')),
  license_score   int,
  last_audit      date,
  audited_by      text,
  notes           text,
  software        jsonb not null default '[]'::jsonb,
  is_sample       boolean not null default false,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
comment on table public.aristone is 'Devices at branch: Aristone (Sg. Buloh) (Excel sheet "Aristone")';
create trigger aristone_touch before update on public.aristone for each row execute function public.touch_updated_at();
alter table public.aristone enable row level security;
create policy "test read" on public.aristone for select to anon, authenticated using (true);
create policy "test write" on public.aristone for all to anon, authenticated using (true) with check (true);
insert into public.branches values ('rawang','Rawang','Rawang',4) on conflict (table_name) do update set display_name=excluded.display_name;
create table if not exists public.rawang (
  id              text primary key,
  type            text not null default 'PC' check (type in ('PC','Laptop','Printer')),
  assigned_user   text,
  department      text,
  license_status  text not null default 'NOT STARTED' check (license_status in ('LICENSED','UNLICENSED','IN PROGRESS','NOT STARTED','N/A')),
  license_score   int,
  last_audit      date,
  audited_by      text,
  notes           text,
  software        jsonb not null default '[]'::jsonb,
  is_sample       boolean not null default false,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
comment on table public.rawang is 'Devices at branch: Rawang (Excel sheet "Rawang")';
create trigger rawang_touch before update on public.rawang for each row execute function public.touch_updated_at();
alter table public.rawang enable row level security;
create policy "test read" on public.rawang for select to anon, authenticated using (true);
create policy "test write" on public.rawang for all to anon, authenticated using (true) with check (true);
insert into public.branches values ('customize_klang','Customize (Klang)','Cuztomize - klang',5) on conflict (table_name) do update set display_name=excluded.display_name;
create table if not exists public.customize_klang (
  id              text primary key,
  type            text not null default 'PC' check (type in ('PC','Laptop','Printer')),
  assigned_user   text,
  department      text,
  license_status  text not null default 'NOT STARTED' check (license_status in ('LICENSED','UNLICENSED','IN PROGRESS','NOT STARTED','N/A')),
  license_score   int,
  last_audit      date,
  audited_by      text,
  notes           text,
  software        jsonb not null default '[]'::jsonb,
  is_sample       boolean not null default false,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
comment on table public.customize_klang is 'Devices at branch: Customize (Klang) (Excel sheet "Cuztomize - klang")';
create trigger customize_klang_touch before update on public.customize_klang for each row execute function public.touch_updated_at();
alter table public.customize_klang enable row level security;
create policy "test read" on public.customize_klang for select to anon, authenticated using (true);
create policy "test write" on public.customize_klang for all to anon, authenticated using (true) with check (true);
insert into public.branches values ('balakong','Balakong','Balakong',6) on conflict (table_name) do update set display_name=excluded.display_name;
create table if not exists public.balakong (
  id              text primary key,
  type            text not null default 'PC' check (type in ('PC','Laptop','Printer')),
  assigned_user   text,
  department      text,
  license_status  text not null default 'NOT STARTED' check (license_status in ('LICENSED','UNLICENSED','IN PROGRESS','NOT STARTED','N/A')),
  license_score   int,
  last_audit      date,
  audited_by      text,
  notes           text,
  software        jsonb not null default '[]'::jsonb,
  is_sample       boolean not null default false,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
comment on table public.balakong is 'Devices at branch: Balakong (Excel sheet "Balakong")';
create trigger balakong_touch before update on public.balakong for each row execute function public.touch_updated_at();
alter table public.balakong enable row level security;
create policy "test read" on public.balakong for select to anon, authenticated using (true);
create policy "test write" on public.balakong for all to anon, authenticated using (true) with check (true);
insert into public.branches values ('ipoh','Ipoh','Ipoh',7) on conflict (table_name) do update set display_name=excluded.display_name;
create table if not exists public.ipoh (
  id              text primary key,
  type            text not null default 'PC' check (type in ('PC','Laptop','Printer')),
  assigned_user   text,
  department      text,
  license_status  text not null default 'NOT STARTED' check (license_status in ('LICENSED','UNLICENSED','IN PROGRESS','NOT STARTED','N/A')),
  license_score   int,
  last_audit      date,
  audited_by      text,
  notes           text,
  software        jsonb not null default '[]'::jsonb,
  is_sample       boolean not null default false,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
comment on table public.ipoh is 'Devices at branch: Ipoh (Excel sheet "Ipoh")';
create trigger ipoh_touch before update on public.ipoh for each row execute function public.touch_updated_at();
alter table public.ipoh enable row level security;
create policy "test read" on public.ipoh for select to anon, authenticated using (true);
create policy "test write" on public.ipoh for all to anon, authenticated using (true) with check (true);
create or replace view public.all_devices with (security_invoker = true) as
  select 'mkg_hq'::text as branch_table, 'MKG HQ (Sg. Buloh)'::text as branch, d.* from public.mkg_hq d
  union all
  select 'mfg'::text as branch_table, 'MFG (Subang / Shah Alam)'::text as branch, d.* from public.mfg d
  union all
  select 'nilam_makmur'::text as branch_table, 'Nilam Makmur'::text as branch, d.* from public.nilam_makmur d
  union all
  select 'aristone'::text as branch_table, 'Aristone (Sg. Buloh)'::text as branch, d.* from public.aristone d
  union all
  select 'rawang'::text as branch_table, 'Rawang'::text as branch, d.* from public.rawang d
  union all
  select 'customize_klang'::text as branch_table, 'Customize (Klang)'::text as branch, d.* from public.customize_klang d
  union all
  select 'balakong'::text as branch_table, 'Balakong'::text as branch, d.* from public.balakong d
  union all
  select 'ipoh'::text as branch_table, 'Ipoh'::text as branch, d.* from public.ipoh d;
grant select on public.all_devices to anon, authenticated;
