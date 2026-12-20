-- 20 Dec 2026 (SHAR): website stock = on hand minus 2 held for warranty (in al-shopify-stock),
-- with an optional per-part cap. Chargers show at most 1 on the website.
alter table public.al_parts add column if not exists web_max int check (web_max >= 0);
comment on column public.al_parts.web_max is 'Most units shown on the website (Shopify available). Null = no cap. Website qty = least(on_hand - 2 warranty hold, web_max), min 0.';
update public.al_parts set web_max = 1 where id in (195,196,197); -- 10Ah AL-XX-029, 15Ah AL-XX-033, 20Ah AL-XX-001 chargers

create or replace view public.al_part_stock with (security_invoker = true) as
select p.id, p.sku, p.name, p.series, p.rrp_aud, p.dealer_price_aud, p.landed_cost_aud, p.reorder_level,
  coalesce((select sum(m.qty) from public.al_stock_movements m where m.part_id = p.id), 0)::int as on_hand,
  coalesce((select sum(l.qty - l.qty_received) from public.al_shipment_lines l
            join public.al_shipments s on s.id = l.shipment_id
            where l.part_id = p.id and s.status not in ('received','cancelled')), 0)::int as on_order,
  coalesce((select sum(w.qty) from public.al_warranty_parts w
            join public.al_warranty_claims c on c.id = w.claim_id
            where w.part_id = p.id and w.status in ('needed','requested') and c.status not in ('closed','rejected')), 0)::int as warranty_pending,
  p.web_max
from public.al_parts p;
revoke all on public.al_part_stock from anon;

-- Per-part warranty hold (null = 2). XF Rear Fender AL-XF-040 and XF Seat AL-XF-045 hold 1 (SHAR).
alter table public.al_parts add column if not exists warranty_hold int check (warranty_hold >= 0);
update public.al_parts set warranty_hold = 1 where id in (173,178);
-- al_part_stock view re-created with p.web_max, p.warranty_hold appended (see live definition).
