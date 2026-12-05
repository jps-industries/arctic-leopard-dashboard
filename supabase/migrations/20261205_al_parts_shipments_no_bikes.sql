-- Applied 5 Dec 2026. Stops a parts shipment ever creating or holding bikes
-- (a "XE Pro S / XF Rear Wheel Spacers" line was auto-linked to the XE Pro S model and made 10 phantom bikes).
alter table public.al_shipment_lines add constraint al_shipment_lines_model_or_part check (model_id is null or part_id is null);

create or replace function public.al_guard_line_kind() returns trigger language plpgsql set search_path to '' as $$
begin
  if new.model_id is not null and exists (select 1 from public.al_shipments s where s.id = new.shipment_id and s.kind = 'parts') then
    raise exception 'This is a parts shipment, so a line can only be linked to a part, not a bike model (%).', new.description;
  end if;
  return new;
end $$;
create or replace trigger al_shipment_lines_kind_guard before insert or update of model_id, shipment_id on public.al_shipment_lines
  for each row execute function public.al_guard_line_kind();

create or replace function public.al_guard_bike_shipment() returns trigger language plpgsql set search_path to '' as $$
begin
  if new.shipment_id is not null and exists (select 1 from public.al_shipments s where s.id = new.shipment_id and s.kind = 'parts') then
    raise exception 'That shipment is a parts shipment, so bikes can''t be added to it.';
  end if;
  return new;
end $$;
create or replace trigger al_bikes_shipment_guard before insert or update of shipment_id on public.al_bikes
  for each row execute function public.al_guard_bike_shipment();

create or replace function public.al_guard_shipment_kind() returns trigger language plpgsql set search_path to '' as $$
begin
  if new.kind = 'parts' and (exists (select 1 from public.al_shipment_lines where shipment_id = new.id and model_id is not null)
                           or exists (select 1 from public.al_bikes where shipment_id = new.id)) then
    raise exception 'This shipment has bike lines or bike records, so it can''t be set to Parts. Remove them or set it to Mixed.';
  end if;
  return new;
end $$;
create or replace trigger al_shipments_kind_guard before update of kind on public.al_shipments
  for each row execute function public.al_guard_shipment_kind();

-- al_receive_shipment: now reads the shipment kind and only moves bikes to stock when kind <> 'parts'
-- (full body as applied: see pg_get_functiondef('public.al_receive_shipment(bigint,date)'::regprocedure)).
