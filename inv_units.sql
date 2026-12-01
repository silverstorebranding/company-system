-- 🏷️ باركود لكل قطعة (المخزن ← 🏷️ الباركود)
-- كل استيكر = قطعة واحدة: رقمه + الصنف بتاعه (المنتج + المقاس) + هي في المخزن ولا خرجت
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيغيّر أي حاجة موجودة.

create table if not exists public.inv_units (
  code        text primary key,                       -- رقم الاستيكر
  item_id     bigint not null references public.inv_items(id) on delete cascade,
  status      text not null default 'in' check (status in ('in', 'out')),
  in_at       timestamptz not null default now(),
  in_by       text,
  out_at      timestamptz,
  out_by      text,
  out_note    text
);
create index if not exists inv_units_item_idx on public.inv_units (item_id, status);

alter table public.inv_units enable row level security;

drop policy if exists "inv_units: read"   on public.inv_units;
drop policy if exists "inv_units: insert" on public.inv_units;
drop policy if exists "inv_units: update" on public.inv_units;
drop policy if exists "inv_units: delete" on public.inv_units;

-- أي حد داخل على السيستم (نفس صلاحيات المخزن)
create policy "inv_units: read"   on public.inv_units for select to authenticated using (true);
create policy "inv_units: insert" on public.inv_units for insert to authenticated with check (true);
create policy "inv_units: update" on public.inv_units for update to authenticated using (true) with check (true);
create policy "inv_units: delete" on public.inv_units for delete to authenticated using (true);
