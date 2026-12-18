-- Lifecycle and authorization tests. Run as superuser after migrations + seeds.
\set ON_ERROR_STOP 1
create temp table ids as
  select (select id from public.users where email like 'marta%') sup_uid,
         (select id from public.users where email like 'jordi%') buy_uid,
         (select id from public.parts where reference = '6205-2RS') part_id;
grant select on ids to authenticated, anon;
-- A third ordinary user
insert into auth.users (id, email, raw_user_meta_data) values (gen_random_uuid(), 'eve@demo-irx.test', '{"first_name":"Eve"}');

create function pg_temp.as_user(e text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', (select id::text from public.users where email = e), false); end $$;

-- Anonymous visitor
set role anon;
select 'anon published parts' t, count(*) from public.parts;
do $$ begin perform * from public.users; raise exception 'FAIL anon read users'; exception when insufficient_privilege then raise notice 'ok anon cannot read users'; end $$;
do $$ begin perform public.create_availability_request((select part_id from ids), 1, current_date+2, '6205-2RS'); raise exception 'FAIL'; exception when insufficient_privilege then raise notice 'ok anon cannot request'; end $$;
reset role;

-- Buyer
select pg_temp.as_user('jordi.ferrer@demo-irx.test');
set role authenticated;
select 'buyer sees users' t, count(*) from public.users;
select 'buyer sees parts' t, count(*) from public.parts;
select 'buyer is supplier?' t, public.current_supplier_id();
do $$ begin insert into public.suppliers (user_id, business_name, city) values (auth.uid(), 'Fake', 'X'); raise exception 'FAIL self-supplier'; exception when insufficient_privilege then raise notice 'ok buyer cannot create supplier'; end $$;
do $$ begin update public.parts set unit_price = 0.01 where reference = '6205-2RS'; if found then raise exception 'FAIL buyer edited part'; end if; raise notice 'ok buyer update affects 0 rows'; end $$;
do $$ begin perform public.create_availability_request((select part_id from ids), 99, current_date+2, '6205-2RS'); raise exception 'FAIL'; exception when raise_exception then raise notice 'ok %', sqlerrm; end $$;
do $$ begin perform public.create_availability_request((select part_id from ids), 3, current_date+2, '6205-ZZ'); raise exception 'FAIL'; exception when raise_exception then raise notice 'ok %', sqlerrm; end $$;
do $$ begin perform public.create_availability_request((select part_id from ids), 3, current_date, '6205-2RS'); raise exception 'FAIL'; exception when raise_exception then raise notice 'ok %', sqlerrm; end $$;
select 'created' t, status, subtotal from public.create_availability_request((select part_id from ids), 3, public.madrid_today()+1, '6205 2rs');
do $$ begin perform public.create_availability_request((select part_id from ids), 1, public.madrid_today()+1, '6205-2RS'); raise exception 'FAIL'; exception when raise_exception then raise notice 'ok %', sqlerrm; end $$;
do $$ begin insert into public.availability_requests (buyer_id) values (auth.uid()); raise exception 'FAIL'; exception when insufficient_privilege then raise notice 'ok no direct insert'; end $$;
reset role;

-- Eve (second buyer) requests 6 of the remaining units, so 3+6 > 8 total
select pg_temp.as_user('eve@demo-irx.test');
set role authenticated;
select 'eve sees jordi requests' t, count(*) from public.availability_requests;
select 'eve created' t, status from public.create_availability_request((select part_id from ids), 6, public.madrid_today()+3, '6205-2RS');
do $$ begin perform public.respond_to_availability_request((select id from public.availability_requests limit 1), true); raise exception 'FAIL'; exception when raise_exception then raise notice 'ok %', sqlerrm; end $$;
reset role;

-- Supplier accepts Jordi (3), then Eve's 6 must fail (only 5 left)
select pg_temp.as_user('marta.puig@demo-irx.test');
set role authenticated;
select 'supplier sees requests' t, count(*) from public.availability_requests;
select 'supplier sees buyer profiles' t, count(*) from public.users;
select 'accept jordi' t, status from public.respond_to_availability_request(
  (select r.id from public.availability_requests r join public.users u on u.id = r.buyer_id where u.email like 'jordi%'), true, 'Ready at dock 2');
do $$ begin perform public.respond_to_availability_request(
  (select r.id from public.availability_requests r join public.users u on u.id = r.buyer_id where u.email like 'eve%'), true);
  raise exception 'FAIL overallocation'; exception when raise_exception then raise notice 'ok %', sqlerrm; end $$;
select 'reserved' t, quantity_total, quantity_reserved from public.parts where reference = '6205-2RS';
do $$ begin update public.parts set quantity_reserved = 0 where reference = '6205-2RS'; raise exception 'FAIL'; exception when insufficient_privilege then raise notice 'ok reserved not writable'; end $$;
do $$ begin update public.parts set quantity_total = 2 where reference = '6205-2RS'; raise exception 'FAIL'; exception when check_violation then raise notice 'ok total cannot drop below reserved'; end $$;
select 'decline eve' t, status from public.respond_to_availability_request(
  (select r.id from public.availability_requests r join public.users u on u.id = r.buyer_id where u.email like 'eve%'), false, 'Insufficient stock');
do $$ begin perform public.confirm_exchange((select r.id from public.availability_requests r where r.status='accepted')); raise exception 'FAIL'; exception when others then if sqlerrm like 'IRX_INVALID_TRANSITION%' then raise notice 'ok handover blocked before payment'; else raise; end if; end $$;
select 'stats' t, public.supplier_dashboard_stats();
with x as (insert into public.parts (supplier_id, category_id, name, brand, reference, condition, quantity_total, unit_price, pickup_city, status)
  values (public.current_supplier_id(), 1, 'Test bearing', 'SKF', 'TEST-1', 'new', 2, 5, 'Sabadell', 'draft') returning status) select 'new listing' t, status from x;
do $$ begin perform 1 from public.parts; delete from public.parts where reference = 'TEST-1'; if found then raise exception 'FAIL delete'; end if; exception when insufficient_privilege then raise notice 'ok cannot delete parts'; end $$;
reset role;

-- Buyer pays (demo) -> confirmed; buyer cannot confirm handover; supplier confirms -> completed
select pg_temp.as_user('jordi.ferrer@demo-irx.test');
set role authenticated;
select 'buyer pays (demo)' t, status, payment_reference like 'DEMO-%' from public.pay_for_request((select id from public.availability_requests where status='accepted'));
do $$ begin perform public.confirm_exchange((select id from public.availability_requests where status='confirmed')); raise exception 'FAIL'; exception when others then if sqlerrm like 'IRX_FORBIDDEN%' then raise notice 'ok buyer cannot confirm handover'; else raise; end if; end $$;
reset role;
select pg_temp.as_user('marta.puig@demo-irx.test');
set role authenticated;
select 'supplier confirms handover' t, status, completed_at is not null from public.confirm_exchange((select id from public.availability_requests where status='confirmed'));
reset role;
select pg_temp.as_user('jordi.ferrer@demo-irx.test');
set role authenticated;
select 'after completion' t, quantity_total, quantity_reserved from public.parts where reference = '6205-2RS';
select 'buyer cannot see draft' t, count(*) from public.parts where status = 'draft';
select 'events' t, string_agg(event, ',' order by id) from public.request_events;
-- withdraw flow
select 'req2' t, status from public.create_availability_request((select id from public.parts where reference='A42'), 2, public.madrid_today()+5, 'A42');
select 'withdrawn' t, status from public.withdraw_availability_request((select id from public.availability_requests where status='pending'));
reset role;
