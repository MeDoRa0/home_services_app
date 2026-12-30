-- Agreed terms no longer keep a request open: an arrival is always inside the window, so after the
-- window nobody can confirm them. A request still waits when the customer can choose a new window.
create or replace function private.expire_requests() returns void
language plpgsql set search_path = '' as $$
declare
  v_request public.service_requests;
  v_type    text;
begin
  for v_request in
    select r.*
    from public.service_requests r
    where r.status = 'open'
      and r.window_end <= now()
      and (r.renewal_deadline is null or r.renewal_deadline <= now())
    for update of r skip locked
  loop
    v_type := case
      when v_request.renewal_deadline > v_request.window_end then 'request_expired_no_new_time'
      when exists (
        select from public.offers o where o.request_id = v_request.id and o.status = 'active'
      ) then 'request_expired_no_agreement'
      else 'request_expired_no_offers'
    end;
    update public.service_requests set status = 'expired' where id = v_request.id;
    perform private.close_offers(v_request.id);
    insert into public.notifications (user_id, audience, type, data)
    values (
      v_request.customer_id, 'customer', v_type, jsonb_build_object('request_id', v_request.id)
    );
  end loop;
end;
$$;
