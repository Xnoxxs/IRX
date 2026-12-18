-- HW3 change (2026-12-18): new request lifecycle with a simulated payment.
--
--   pending ──supplier accepts (reserves units)──▶ accepted   ("approved")
--   accepted ──buyer pays (DEMO, no real money)──▶ confirmed  ("officially confirmed")
--   confirmed ──supplier confirms handover──────▶ completed  (stock deducted)
--
-- Withdraw (buyer) and decline (supplier) remain possible while pending or
-- accepted, i.e. before payment. The buyer no longer confirms the handover.
-- Payment is a fake demo step: no provider, no card data, nothing charged.

-- 1. Columns and constraints ---------------------------------------------------
alter table public.availability_requests
  add column paid_at timestamptz,
  add column payment_reference text check (payment_reference is null or char_length(payment_reference) <= 40);

comment on column public.availability_requests.paid_at is
  'When the buyer completed the simulated (demo) payment; the request is then officially confirmed.';
comment on column public.availability_requests.payment_reference is
  'Fake demo payment reference (DEMO-...). No real payment is processed in the MVP.';

alter table public.availability_requests drop constraint availability_requests_status_check;
alter table public.availability_requests add constraint availability_requests_status_check
  check (status in ('pending', 'accepted', 'confirmed', 'declined', 'withdrawn', 'completed'));

-- Completed requests need the supplier's handover confirmation plus either the
-- new payment step or (legacy rows from the first lifecycle) the buyer's confirmation.
alter table public.availability_requests drop constraint requests_completed_needs_both;
alter table public.availability_requests add constraint requests_completed_needs_handover check (
  status <> 'completed'
  or (supplier_confirmed_at is not null and completed_at is not null
      and (paid_at is not null or buyer_confirmed_at is not null))
);

alter table public.availability_requests drop constraint requests_confirm_only_after_accept;
alter table public.availability_requests add constraint requests_paid_only_after_accept check (
  paid_at is null or status in ('confirmed', 'completed')
);

-- One open (pending, accepted or paid) request per buyer and listing.
drop index public.requests_one_open_per_buyer_part;
create unique index requests_one_open_per_buyer_part
  on public.availability_requests (buyer_id, part_id)
  where status in ('pending', 'accepted', 'confirmed');

alter table public.request_events drop constraint request_events_event_check;
alter table public.request_events add constraint request_events_event_check check (event in (
  'created', 'accepted', 'declined', 'withdrawn', 'paid',
  'buyer_confirmed', 'supplier_confirmed', 'completed'));

-- 2. Buyer: simulated payment ---------------------------------------------------
create or replace function public.pay_for_request(p_request_id uuid)
returns public.availability_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.availability_requests;
begin
  select * into v_req from public.availability_requests where id = p_request_id for update;
  if not found or v_req.buyer_id is distinct from v_uid then
    raise exception 'IRX_NOT_FOUND: Request not found.';
  end if;
  if v_req.status <> 'accepted' then
    raise exception 'IRX_INVALID_TRANSITION: Only requests approved by the supplier can be paid.';
  end if;

  update public.availability_requests
     set status = 'confirmed', paid_at = now(),
         payment_reference = 'DEMO-' || lpad(v_req.request_number::text, 5, '0') || '-' || to_char(now(), 'YYMMDDHH24MISS')
   where id = v_req.id
  returning * into v_req;

  insert into public.request_events (request_id, actor_id, actor_role, event, from_status, to_status, note)
  values (v_req.id, v_uid, 'buyer', 'paid', 'accepted', 'confirmed', 'Demo payment ' || v_req.payment_reference);
  return v_req;
end;
$$;

-- 3. Supplier only: confirm the physical handover --------------------------------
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
begin
  select * into v_req from public.availability_requests where id = p_request_id for update;
  if not found then
    raise exception 'IRX_NOT_FOUND: Request not found.';
  end if;
  if v_supplier is null or v_req.supplier_id <> v_supplier then
    if v_req.buyer_id = v_uid then
      raise exception 'IRX_FORBIDDEN: Only the supplier confirms the handover.';
    end if;
    raise exception 'IRX_NOT_FOUND: Request not found.';
  end if;
  if v_req.status <> 'confirmed' then
    raise exception 'IRX_INVALID_TRANSITION: The handover can be confirmed only after the buyer has paid.';
  end if;

  perform 1 from public.parts where id = v_req.part_id for update;
  update public.parts
     set quantity_total = quantity_total - v_req.quantity,
         quantity_reserved = quantity_reserved - v_req.quantity
   where id = v_req.part_id;

  update public.availability_requests
     set status = 'completed', supplier_confirmed_at = now(), completed_at = now()
   where id = v_req.id
  returning * into v_req;

  insert into public.request_events (request_id, actor_id, actor_role, event, from_status, to_status)
  values (v_req.id, v_uid, 'supplier', 'supplier_confirmed', 'confirmed', 'completed'),
         (v_req.id, null, 'system', 'completed', 'confirmed', 'completed');
  return v_req;
end;
$$;

-- 4. Dashboard metrics: split accepted (awaiting payment) and confirmed (paid) ----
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
    'confirmed_requests',  (select count(*) from public.availability_requests where supplier_id = v_supplier and status = 'confirmed'),
    'completed_exchanges', (select count(*) from public.availability_requests where supplier_id = v_supplier and status = 'completed'),
    'completed_this_month',(select count(*) from public.availability_requests where supplier_id = v_supplier and status = 'completed'
                              and completed_at >= date_trunc('month', now() at time zone 'Europe/Madrid') at time zone 'Europe/Madrid'),
    'inventory_value',     (select coalesce(sum(unit_price * (quantity_total - quantity_reserved)), 0)
                              from public.parts where supplier_id = v_supplier and status = 'published')
  );
end;
$$;

revoke all on function public.pay_for_request(uuid) from public, anon;
grant execute on function public.pay_for_request(uuid) to authenticated;
