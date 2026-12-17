-- IRX · Industrial Resource Exchange
-- Migration 1 of 3: core schema (tables, constraints, indexes, timestamps).
-- Safe to run on an empty Supabase project. Creates objects only in schema public.

create extension if not exists pgcrypto with schema extensions;
create extension if not exists unaccent with schema extensions;

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- Normalises a technical reference for discovery only ("6205 2rs" ~ "6205-2RS").
-- Never used to claim compatibility between different references.
create or replace function public.normalize_reference(value text)
returns text
language sql
immutable
parallel safe
set search_path = ''
as $$
  select regexp_replace(lower(coalesce(value, '')), '[^a-z0-9]', '', 'g');
$$;

-- ---------------------------------------------------------------------------
-- Users: one application profile per Supabase Auth identity
-- ---------------------------------------------------------------------------

create table public.users (
  id            uuid primary key references auth.users (id) on delete cascade,
  email         text not null,
  first_name    text not null default '' check (char_length(first_name) <= 80),
  last_name     text not null default '' check (char_length(last_name) <= 80),
  phone         text check (phone is null or char_length(phone) <= 32),
  job_title     text check (job_title is null or char_length(job_title) <= 120),
  company_name  text check (company_name is null or char_length(company_name) <= 160),
  company_city  text check (company_city is null or char_length(company_city) <= 120),
  company_tax_id text check (company_tax_id is null or char_length(company_tax_id) <= 20),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create unique index users_email_key on public.users (lower(email));

create trigger users_set_updated_at
before update on public.users
for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Suppliers: optional 1:1 extension of a user. Existence = supplier privileges.
-- ---------------------------------------------------------------------------

create table public.suppliers (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null unique references public.users (id) on delete restrict,
  business_name  text not null check (char_length(business_name) between 2 and 160),
  description    text check (description is null or char_length(description) <= 2000),
  city           text not null,
  address        text,
  public_phone   text,
  public_email   text,
  website        text,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create trigger suppliers_set_updated_at
before update on public.suppliers
for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Categories
-- ---------------------------------------------------------------------------

create table public.categories (
  id         smallint generated always as identity primary key,
  slug       text not null unique check (slug ~ '^[a-z0-9-]+$'),
  name       text not null,
  icon       text not null default 'part',
  sort_order smallint not null default 0
);

-- ---------------------------------------------------------------------------
-- Parts (listings)
-- quantity_total    = physical units the supplier reports
-- quantity_reserved = units held by accepted, not yet completed requests
-- available         = total - reserved (never negative, enforced by checks)
-- ---------------------------------------------------------------------------

create table public.parts (
  id                 uuid primary key default gen_random_uuid(),
  supplier_id        uuid not null references public.suppliers (id) on delete restrict,
  category_id        smallint not null references public.categories (id),
  name               text not null check (char_length(name) between 2 and 160),
  brand              text not null check (char_length(brand) between 1 and 80),
  reference          text not null check (char_length(reference) between 1 and 80),
  reference_norm     text generated always as (public.normalize_reference(reference)) stored,
  description        text not null default '' check (char_length(description) <= 4000),
  specs              jsonb not null default '{}'::jsonb check (jsonb_typeof(specs) = 'object'),
  condition          text not null check (condition in ('new', 'unused_surplus', 'used', 'refurbished')),
  quantity_total     integer not null default 0 check (quantity_total >= 0 and quantity_total <= 1000000),
  quantity_reserved  integer not null default 0 check (quantity_reserved >= 0),
  quantity_available integer generated always as (quantity_total - quantity_reserved) stored,
  unit_price         numeric(12, 2) not null check (unit_price >= 0 and unit_price <= 1000000),
  currency           char(3) not null default 'EUR' check (currency = 'EUR'),
  pickup_city        text not null,
  pickup_address     text,
  distance_km        numeric(6, 1) check (distance_km is null or distance_km >= 0),
  status             text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  illustration       text,
  search_text        text,
  published_at       timestamptz,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  constraint parts_reserved_within_total check (quantity_reserved <= quantity_total)
);

comment on column public.parts.distance_km is
  'Road-distance estimate from central Barcelona (Pl. Catalunya); used for the distance filter.';
comment on column public.parts.illustration is
  'Key of a locally generated illustration rendered by the app when no photo is uploaded.';

create index parts_supplier_idx on public.parts (supplier_id);
create index parts_category_idx on public.parts (category_id);
create index parts_status_created_idx on public.parts (status, created_at desc);
create index parts_price_idx on public.parts (unit_price);
create index parts_available_idx on public.parts (quantity_available);
create index parts_distance_idx on public.parts (distance_km);
create index parts_reference_norm_idx on public.parts (reference_norm);

-- Keep a lowercase, accent-free search column for name/brand/reference/city search.
create or replace function public.parts_before_write()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.search_text := lower(extensions.unaccent(
    concat_ws(' ', new.name, new.brand, new.reference, new.pickup_city)
  )) || ' ' || public.normalize_reference(new.reference);
  if new.status = 'published' and (tg_op = 'INSERT' or old.status <> 'published') then
    new.published_at := now();
  end if;
  return new;
end;
$$;

create trigger parts_before_write
before insert or update on public.parts
for each row execute function public.parts_before_write();

create trigger parts_set_updated_at
before update on public.parts
for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Part images (uploaded photos in Supabase Storage bucket "part-images")
-- ---------------------------------------------------------------------------

create table public.part_images (
  id            uuid primary key default gen_random_uuid(),
  part_id       uuid not null references public.parts (id) on delete cascade,
  storage_path  text not null unique,
  alt_text      text,
  sort_order    smallint not null default 0,
  created_at    timestamptz not null default now()
);

create index part_images_part_idx on public.part_images (part_id, sort_order);

-- ---------------------------------------------------------------------------
-- Availability requests
-- Snapshots preserve what the buyer saw even if the listing changes later.
-- ---------------------------------------------------------------------------

create table public.availability_requests (
  id                     uuid primary key default gen_random_uuid(),
  request_number         bigint generated always as identity unique,
  buyer_id               uuid not null references public.users (id) on delete restrict,
  part_id                uuid not null references public.parts (id) on delete restrict,
  supplier_id            uuid not null references public.suppliers (id) on delete restrict,
  quantity               integer not null check (quantity > 0),
  pickup_date            date not null,
  status                 text not null default 'pending'
                         check (status in ('pending', 'accepted', 'declined', 'withdrawn', 'completed')),
  part_name_snapshot     text not null,
  reference_snapshot     text not null,
  brand_snapshot         text not null,
  condition_snapshot     text not null,
  unit_price_snapshot    numeric(12, 2) not null,
  subtotal               numeric(14, 2) generated always as (round(unit_price_snapshot * quantity, 2)) stored,
  pickup_city_snapshot   text not null,
  buyer_note             text check (buyer_note is null or char_length(buyer_note) <= 1000),
  supplier_note          text check (supplier_note is null or char_length(supplier_note) <= 1000),
  reference_confirmed_at timestamptz not null,
  responded_at           timestamptz,
  buyer_confirmed_at     timestamptz,
  supplier_confirmed_at  timestamptz,
  completed_at           timestamptz,
  withdrawn_at           timestamptz,
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now(),
  constraint requests_completed_needs_both check (
    status <> 'completed'
    or (buyer_confirmed_at is not null and supplier_confirmed_at is not null and completed_at is not null)
  ),
  constraint requests_confirm_only_after_accept check (
    (buyer_confirmed_at is null and supplier_confirmed_at is null) or status in ('accepted', 'completed')
  )
);

-- One open (pending or accepted) request per buyer and listing.
create unique index requests_one_open_per_buyer_part
  on public.availability_requests (buyer_id, part_id)
  where status in ('pending', 'accepted');

create index requests_buyer_idx on public.availability_requests (buyer_id, created_at desc);
create index requests_supplier_idx on public.availability_requests (supplier_id, status, created_at desc);
create index requests_part_idx on public.availability_requests (part_id);

create trigger requests_set_updated_at
before update on public.availability_requests
for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Request status history (append-only audit trail)
-- ---------------------------------------------------------------------------

create table public.request_events (
  id          bigint generated always as identity primary key,
  request_id  uuid not null references public.availability_requests (id) on delete cascade,
  actor_id    uuid references public.users (id) on delete set null,
  actor_role  text not null check (actor_role in ('buyer', 'supplier', 'system')),
  event       text not null check (event in (
                'created', 'accepted', 'declined', 'withdrawn',
                'buyer_confirmed', 'supplier_confirmed', 'completed')),
  from_status text,
  to_status   text not null,
  note        text,
  created_at  timestamptz not null default now()
);

create index request_events_request_idx on public.request_events (request_id, created_at);
