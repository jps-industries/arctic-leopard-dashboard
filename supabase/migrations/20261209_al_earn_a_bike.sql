-- Earn-a-Bike and Ambassador deals (9 Dec 2026): bike goes out on loan, rider owes a buyout price,
-- each bike sold with their code comes off what they owe. Ambassadors earn cash once it's paid off.
alter table public.al_bike_loans
  add column if not exists earn_mode text check (earn_mode in ('credit','credit_then_cash')),
  add column if not exists buyout_aud numeric(10,2),
  add column if not exists deposit_aud numeric(10,2);
comment on column public.al_bike_loans.earn_mode is 'credit = code sales come off the buyout only (Earn-a-Bike); credit_then_cash = then cash per sale once paid off (Ambassador)';
comment on column public.al_bike_loans.buyout_aud is 'Agreed price they owe for the bike (inc GST), before deposit and code credits';
comment on column public.al_bike_loans.deposit_aud is 'Deposit paid upfront, comes off the buyout';
-- Ambassador cash rate once the bike is paid off (A$200 per sale; credit while paying off is A$300).
alter table public.al_bike_loans add column if not exists cash_flat_aud numeric(10,2);
comment on column public.al_bike_loans.cash_flat_aud is 'Ambassador: cash $ per bike sold with their code once the bike is paid off';
-- Reel credits for earn-down deals (e.g. Samuel Wride: $400 per reel reaching 10k views).
alter table public.al_bike_loans
  add column if not exists reel_credit_aud numeric(10,2),
  add column if not exists reels_credited integer not null default 0;
