-- IRX · Migration 2 of 3: profile provisioning, Row-Level Security, privileges
-- and transactional business logic (request lifecycle, reservations, completion).

-- ---------------------------------------------------------------------------
-- Profile provisioning: every auth identity gets exactly one public.users row.
-- New users are ordinary users; nothing here can create a supplier record.
-- ---------------------------------------------------------------------------

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  insert into public.users (id, email, first_name, last_name, phone, job_title, company_name, company_city)
  values (
    new.id,
    coalesce(new.email, ''),
    left(coalesce(meta ->> 'first_name', ''), 80),
    left(coalesce(meta ->> 'last_name', ''), 80),
    nullif(left(meta ->> 'phone', 32), ''),
    nullif(left(meta ->> 'job_title', 120), ''),
    nullif(left(meta ->> 'company_name', 160), ''),
    nullif(left(meta ->> 'company_city', 120), '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_auth_user();

-- Keep the profile e-mail in step with Supabase Auth after a confirmed change.
create or replace function public.handle_auth_email_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.email is distinct from old.email then
    update public.users set email = coalesce(new.email, '') where id = new.id;
  end if;
  return new;
end;
$$;

create trigger on_auth_user_email_changed
after update of email on auth.users
for each row execute function public.handle_auth_email_change();

-- Backfill identities that existed before this migration.
insert into public.users (id, email)
select id, coalesce(email, '') from auth.users
on conflict (id) do nothing;

-- ---------------------------------------------------------------------------
-- Authorization helpers
-- ---------------------------------------------------------------------------

create or replace function public.current_supplier_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select s.id from public.suppliers s where s.user_id = (select auth.uid());
$$;

-- Supplier privileges can only be granted by a trusted operator
-- (SQL editor / service role). Not executable by anon or authenticated.
create or replace function public.admin_grant_supplier(
  p_user_email text,
  p_business_name text,
  p_city text,
  p_description text default null,
  p_address text default null,
  p_public_phone text default null,
  p_public_email text default null,
  p_website text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_supplier_id uuid;
begin
  select id into v_user_id from public.users where lower(email) = lower(p_user_email);
  if v_user_id is null then
    raise exception 'No IRX user with e-mail %', p_user_email;
  end if;
  insert into public.suppliers (user_id, business_name, city, description, address, public_phone, public_email, website)
  values (v_user_id, p_business_name, p_city, p_description, p_address, p_public_phone, p_public_email, p_website)
  on conflict (user_id) do update set business_name = excluded.business_name
  returning id into v_supplier_id;
  return v_supplier_id;
end;
$$;

revoke all on function public.admin_grant_supplier(text, text, text, text, text, text, text, text) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Table privileges (least privilege; RLS narrows rows further)
-- ---------------------------------------------------------------------------

revoke all on public.users, public.suppliers, public.categories, public.parts,
  public.part_images, public.availability_requests, public.request_events
  from anon, authenticated;

grant select on public.categories to anon, authenticated;
grant select on public.suppliers to anon, authenticated;
grant select on public.parts to anon, authenticated;
grant select on public.part_images to anon, authenticated;

grant select on public.users to authenticated;
grant update (first_name, last_name, phone, job_title, company_name, company_city, company_tax_id)
  on public.users to authenticated;

grant update (business_name, description, city, address, public_phone, public_email, website)
  on public.suppliers to authenticated;

-- quantity_reserved, supplier_id (on update) and timestamps are not writable by clients.
grant insert (supplier_id, category_id, name, brand, reference, description, specs, condition,
              quantity_total, unit_price, pickup_city, pickup_address, distance_km, status, illustration)
  on public.parts to authenticated;
grant update (category_id, name, brand, reference, description, specs, condition,
              quantity_total, unit_price, pickup_city, pickup_address, distance_km, status, illustration)
  on public.parts to authenticated;

grant insert (part_id, storage_path, alt_text, sort_order) on public.part_images to authenticated;
grant update (alt_text, sort_order) on public.part_images to authenticated;
grant delete on public.part_images to authenticated;

-- Requests and events are read-only for clients; all writes go through the
-- security-definer functions below.
grant select on public.availability_requests to authenticated;
grant select on public.request_events to authenticated;

-- ---------------------------------------------------------------------------
-- Row-Level Security
-- ---------------------------------------------------------------------------

alter table public.users enable row level security;
alter table public.suppliers enable row level security;
alter table public.categories enable row level security;
alter table public.parts enable row level security;
alter table public.part_images enable row level security;
alter table public.availability_requests enable row level security;
alter table public.request_events enable row level security;

-- users ---------------------------------------------------------------------
create policy users_select_self on public.users
  for select to authenticated
  using (id = (select auth.uid()));

-- A supplier may see the contact profile of buyers who sent them a request.
create policy users_select_requesting_buyers on public.users
  for select to authenticated
  using (exists (
    select 1 from public.availability_requests r
    where r.buyer_id = users.id
      and r.supplier_id = (select public.current_supplier_id())
  ));

create policy users_update_self on public.users
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- suppliers (public business card only; no private data stored here) --------
create policy suppliers_select_public on public.suppliers
  for select to anon, authenticated
  using (true);

create policy suppliers_update_own on public.suppliers
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
-- No insert/delete policy: users cannot make themselves suppliers.

-- categories -------------------------------------------------------------------
create policy categories_select_all on public.categories
  for select to anon, authenticated
  using (true);

-- parts -----------------------------------------------------------------------
create policy parts_select_published on public.parts
  for select to anon, authenticated
  using (status = 'published');

create policy parts_select_own on public.parts
  for select to authenticated
  using (supplier_id = (select public.current_supplier_id()));

-- Buyers keep seeing listings they requested, even after unpublishing.
create policy parts_select_requested on public.parts
  for select to authenticated
  using (exists (
    select 1 from public.availability_requests r
    where r.part_id = parts.id and r.buyer_id = (select auth.uid())
  ));

create policy parts_insert_own on public.parts
  for insert to authenticated
  with check (supplier_id = (select public.current_supplier_id()));

create policy parts_update_own on public.parts
  for update to authenticated
  using (supplier_id = (select public.current_supplier_id()))
  with check (supplier_id = (select public.current_supplier_id()));
-- No delete policy: listings are archived, never deleted (history is preserved).

-- part_images -----------------------------------------------------------------
create policy part_images_select_visible on public.part_images
  for select to anon, authenticated
  using (exists (select 1 from public.parts p where p.id = part_images.part_id));

create policy part_images_write_own on public.part_images
  for all to authenticated
  using (exists (
    select 1 from public.parts p
    where p.id = part_images.part_id and p.supplier_id = (select public.current_supplier_id())
  ))
  with check (exists (
    select 1 from public.parts p
    where p.id = part_images.part_id and p.supplier_id = (select public.current_supplier_id())
  ));

-- availability_requests ---------------------------------------------------------
create policy requests_select_buyer on public.availability_requests
  for select to authenticated
  using (buyer_id = (select auth.uid()));

create policy requests_select_supplier on public.availability_requests
  for select to authenticated
  using (supplier_id = (select public.current_supplier_id()));

-- request_events ----------------------------------------------------------------
create policy request_events_select_party on public.request_events
  for select to authenticated
  using (exists (
    select 1 from public.availability_requests r
    where r.id = request_events.request_id
      and (r.buyer_id = (select auth.uid()) or r.supplier_id = (select public.current_supplier_id()))
  ));

-- ---------------------------------------------------------------------------
-- Business logic (transactional, server-side validation)
-- Errors use stable codes in the message prefix (IRX_...) that the app maps
-- to readable text.
-- ---------------------------------------------------------------------------

create or replace function public.madrid_today()
returns date
language sql
stable
set search_path = ''
as $$
  select (now() at time zone 'Europe/Madrid')::date;
$$;

create or replace function public.create_availability_request(
  p_part_id uuid,
  p_quantity integer,
  p_pickup_date date,
  p_reference_confirmation text,
  p_buyer_note text default null
)
returns public.availability_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_part public.parts;
  v_req public.availability_requests;
  v_today date := public.madrid_today();
begin
  if v_uid is null then
    raise exception 'IRX_AUTH_REQUIRED: Sign in to request availability.';
  end if;
  if not exists (select 1 from public.users where id = v_uid) then
    raise exception 'IRX_PROFILE_MISSING: Your account profile is not ready.';
  end if;

  select * into v_part from public.parts where id = p_part_id for share;
  if not found or v_part.status <> 'published' then
    raise exception 'IRX_PART_UNAVAILABLE: This listing is not available.';
  end if;
  if v_part.supplier_id = public.current_supplier_id() then
    raise exception 'IRX_OWN_LISTING: You cannot request your own listing.';
  end if;
  if p_quantity is null or p_quantity < 1 then
    raise exception 'IRX_QUANTITY_INVALID: Enter a whole number of at least 1.';
  end if;
  if p_quantity > v_part.quantity_total - v_part.quantity_reserved then
    raise exception 'IRX_QUANTITY_EXCEEDS_STOCK: Only % units are currently available.',
      v_part.quantity_total - v_part.quantity_reserved;
  end if;
  if p_pickup_date is null or p_pickup_date <= v_today or p_pickup_date > v_today + 30 then
    raise exception 'IRX_PICKUP_DATE_INVALID: Choose a pickup date from tomorrow up to 30 days ahead.';
  end if;
  if public.normalize_reference(p_reference_confirmation) <> v_part.reference_norm then
    raise exception 'IRX_REFERENCE_MISMATCH: The reference you entered does not match % exactly.',
      v_part.reference;
  end if;
  if p_buyer_note is not null and char_length(p_buyer_note) > 1000 then
    raise exception 'IRX_NOTE_TOO_LONG: Notes are limited to 1000 characters.';
  end if;

  begin
    insert into public.availability_requests (
      buyer_id, part_id, supplier_id, quantity, pickup_date, status,
      part_name_snapshot, reference_snapshot, brand_snapshot, condition_snapshot,
      unit_price_snapshot, pickup_city_snapshot, buyer_note, reference_confirmed_at)
    values (
      v_uid, v_part.id, v_part.supplier_id, p_quantity, p_pickup_date, 'pending',
      v_part.name, v_part.reference, v_part.brand, v_part.condition,
      v_part.unit_price, v_part.pickup_city, nullif(trim(p_buyer_note), ''), now())
    returning * into v_req;
  exception when unique_violation then
    raise exception 'IRX_DUPLICATE_OPEN_REQUEST: You already have an open request for this listing.';
  end;

  insert into public.request_events (request_id, actor_id, actor_role, event, from_status, to_status)
  values (v_req.id, v_uid, 'buyer', 'created', null, 'pending');

  return v_req;
end;
$$;

create or replace function public.withdraw_availability_request(p_request_id uuid)
returns public.availability_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.availability_requests;
  v_from text;
begin
  select * into v_req from public.availability_requests where id = p_request_id for update;
  if not found or v_req.buyer_id is distinct from v_uid then
    raise exception 'IRX_NOT_FOUND: Request not found.';
  end if;
  if v_req.status not in ('pending', 'accepted') then
    raise exception 'IRX_INVALID_TRANSITION: A % request cannot be withdrawn.', v_req.status;
  end if;
  if v_req.buyer_confirmed_at is not null or v_req.supplier_confirmed_at is not null then
    raise exception 'IRX_INVALID_TRANSITION: The handover has already been confirmed by one party.';
  end if;

  v_from := v_req.status;
  if v_req.status = 'accepted' then
    update public.parts
       set quantity_reserved = quantity_reserved - v_req.quantity
     where id = v_req.part_id;
  end if;

  update public.availability_requests
     set status = 'withdrawn', withdrawn_at = now()
   where id = v_req.id
  returning * into v_req;

  insert into public.request_events (request_id, actor_id, actor_role, event, from_status, to_status)
  values (v_req.id, v_uid, 'buyer', 'withdrawn', v_from, 'withdrawn');
  return v_req;
end;
$$;

-- Supplier accepts (reserving stock atomically) or declines a request.
-- Declining an accepted request releases its reservation.
create or replace function public.respond_to_availability_request(
  p_request_id uuid,
  p_accept boolean,
  p_note text default null
)
returns public.availability_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_supplier uuid := public.current_supplier_id();
  v_req public.availability_requests;
  v_part public.parts;
  v_from text;
begin
  if v_supplier is null then
    raise exception 'IRX_FORBIDDEN: Supplier access required.';
  end if;
  select * into v_req from public.availability_requests where id = p_request_id for update;
  if not found or v_req.supplier_id <> v_supplier then
    raise exception 'IRX_NOT_FOUND: Request not found.';
  end if;
  v_from := v_req.status;

  if p_accept then
    if v_req.status <> 'pending' then
      raise exception 'IRX_INVALID_TRANSITION: Only pending requests can be accepted.';
    end if;
    -- Row lock serialises concurrent acceptances on the same listing.
    select * into v_part from public.parts where id = v_req.part_id for update;
    if v_part.quantity_total - v_part.quantity_reserved < v_req.quantity then
      raise exception 'IRX_INSUFFICIENT_STOCK: Only % units are unreserved; this request needs %.',
        v_part.quantity_total - v_part.quantity_reserved, v_req.quantity;
    end if;
    update public.parts set quantity_reserved = quantity_reserved + v_req.quantity where id = v_part.id;
    update public.availability_requests
       set status = 'accepted', responded_at = now(), supplier_note = nullif(trim(p_note), '')
     where id = v_req.id returning * into v_req;
  else
    if v_req.status not in ('pending', 'accepted') then
      raise exception 'IRX_INVALID_TRANSITION: A % request cannot be declined.', v_req.status;
    end if;
    if v_req.buyer_confirmed_at is not null or v_req.supplier_confirmed_at is not null then
      raise exception 'IRX_INVALID_TRANSITION: The handover has already been confirmed by one party.';
    end if;
    if v_req.status = 'accepted' then
      update public.parts set quantity_reserved = quantity_reserved - v_req.quantity where id = v_req.part_id;
    end if;
    update public.availability_requests
       set status = 'declined', responded_at = now(), supplier_note = nullif(trim(p_note), '')
     where id = v_req.id returning * into v_req;
  end if;

  insert into public.request_events (request_id, actor_id, actor_role, event, from_status, to_status, note)
  values (v_req.id, v_uid, 'supplier', case when p_accept then 'accepted' else 'declined' end,
          v_from, v_req.status, nullif(trim(p_note), ''));
  return v_req;
end;
$$;

-- Either party confirms the physical handover. The second confirmation
-- completes the exchange and removes the reserved units from stock.
create or replace function public.confirm_exchange(p_request_id uuid)
returns public.availability_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_supplier uuid := public.current_supplier_id();
  v_req public.availability_requests;
  v_role text;
begin
  select * into v_req from public.availability_requests where id = p_request_id for update;
  if not found then
    raise exception 'IRX_NOT_FOUND: Request not found.';
  end if;
  if v_req.buyer_id = v_uid then
    v_role := 'buyer';
  elsif v_supplier is not null and v_req.supplier_id = v_supplier then
    v_role := 'supplier';
  else
    raise exception 'IRX_NOT_FOUND: Request not found.';
  end if;
  if v_req.status <> 'accepted' then
    raise exception 'IRX_INVALID_TRANSITION: Only accepted requests can be confirmed as exchanged.';
  end if;

  if v_role = 'buyer' then
    if v_req.buyer_confirmed_at is not null then
      raise exception 'IRX_ALREADY_CONFIRMED: You already confirmed this handover.';
    end if;
    update public.availability_requests set buyer_confirmed_at = now()
     where id = v_req.id returning * into v_req;
  else
    if v_req.supplier_confirmed_at is not null then
      raise exception 'IRX_ALREADY_CONFIRMED: You already confirmed this handover.';
    end if;
    update public.availability_requests set supplier_confirmed_at = now()
     where id = v_req.id returning * into v_req;
  end if;

  insert into public.request_events (request_id, actor_id, actor_role, event, from_status, to_status)
  values (v_req.id, v_uid, v_role, v_role || '_confirmed', 'accepted', 'accepted');

  if v_req.buyer_confirmed_at is not null and v_req.supplier_confirmed_at is not null then
    perform 1 from public.parts where id = v_req.part_id for update;
    update public.parts
       set quantity_total = quantity_total - v_req.quantity,
           quantity_reserved = quantity_reserved - v_req.quantity
     where id = v_req.part_id;
    update public.availability_requests
       set status = 'completed', completed_at = now()
     where id = v_req.id returning * into v_req;
    insert into public.request_events (request_id, actor_id, actor_role, event, from_status, to_status)
    values (v_req.id, null, 'system', 'completed', 'accepted', 'completed');
  end if;

  return v_req;
end;
$$;

-- Dashboard metrics computed from real rows for the calling supplier.
create or replace function public.supplier_dashboard_stats()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_supplier uuid := public.current_supplier_id();
begin
  if v_supplier is null then
    raise exception 'IRX_FORBIDDEN: Supplier access required.';
  end if;
  return jsonb_build_object(
    'total_listings',      (select count(*) from public.parts where supplier_id = v_supplier and status <> 'archived'),
    'published_listings',  (select count(*) from public.parts where supplier_id = v_supplier and status = 'published'),
    'unpublished_listings',(select count(*) from public.parts where supplier_id = v_supplier and status = 'draft'),
    'archived_listings',   (select count(*) from public.parts where supplier_id = v_supplier and status = 'archived'),
    'out_of_stock',        (select count(*) from public.parts where supplier_id = v_supplier and status <> 'archived'
                              and quantity_total - quantity_reserved <= 0),
    'pending_requests',    (select count(*) from public.availability_requests where supplier_id = v_supplier and status = 'pending'),
    'accepted_requests',   (select count(*) from public.availability_requests where supplier_id = v_supplier and status = 'accepted'),
    'completed_exchanges', (select count(*) from public.availability_requests where supplier_id = v_supplier and status = 'completed'),
    'completed_this_month',(select count(*) from public.availability_requests where supplier_id = v_supplier and status = 'completed'
                              and completed_at >= date_trunc('month', now() at time zone 'Europe/Madrid') at time zone 'Europe/Madrid'),
    'inventory_value',     (select coalesce(sum(unit_price * (quantity_total - quantity_reserved)), 0)
                              from public.parts where supplier_id = v_supplier and status = 'published')
  );
end;
$$;

revoke all on function public.create_availability_request(uuid, integer, date, text, text) from public, anon;
revoke all on function public.withdraw_availability_request(uuid) from public, anon;
revoke all on function public.respond_to_availability_request(uuid, boolean, text) from public, anon;
revoke all on function public.confirm_exchange(uuid) from public, anon;
revoke all on function public.supplier_dashboard_stats() from public, anon;
revoke all on function public.handle_new_auth_user() from public, anon, authenticated;
revoke all on function public.handle_auth_email_change() from public, anon, authenticated;

grant execute on function public.create_availability_request(uuid, integer, date, text, text) to authenticated;
grant execute on function public.withdraw_availability_request(uuid) to authenticated;
grant execute on function public.respond_to_availability_request(uuid, boolean, text) to authenticated;
grant execute on function public.confirm_exchange(uuid) to authenticated;
grant execute on function public.supplier_dashboard_stats() to authenticated;
grant execute on function public.current_supplier_id() to anon, authenticated;
