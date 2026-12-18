-- HW3 change (2026-12-18): the exact-reference re-check on availability
-- requests becomes optional. The request always targets the selected listing
-- (its reference is snapshotted). If the buyer does type a reference, it must
-- still match exactly; reference_confirmed_at is set only in that case.

alter table public.availability_requests
  alter column reference_confirmed_at drop not null;

comment on column public.availability_requests.reference_confirmed_at is
  'When the buyer optionally re-typed and matched the listing reference; null if they skipped the check.';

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
  v_checked boolean;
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
  -- Optional double check: only validated when the buyer typed something.
  v_checked := public.normalize_reference(coalesce(p_reference_confirmation, '')) <> '';
  if v_checked and public.normalize_reference(p_reference_confirmation) <> v_part.reference_norm then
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
      v_part.unit_price, v_part.pickup_city, nullif(trim(p_buyer_note), ''),
      case when v_checked then now() end)
    returning * into v_req;
  exception when unique_violation then
    raise exception 'IRX_DUPLICATE_OPEN_REQUEST: You already have an open request for this listing.';
  end;

  insert into public.request_events (request_id, actor_id, actor_role, event, from_status, to_status)
  values (v_req.id, v_uid, 'buyer', 'created', null, 'pending');

  return v_req;
end;
$$;
