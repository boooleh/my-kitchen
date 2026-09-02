-- Quantity on grocery items (v2.16.0)
-- Adds an integer quantity to every row in the shopping list.
-- Existing rows all become 1, so nothing in the list changes on migration.
alter table public.grocery_items
  add column if not exists qty integer not null default 1;

-- Guard against zero/negative quantities coming from a future bug.
alter table public.grocery_items
  drop constraint if exists grocery_items_qty_check;
alter table public.grocery_items
  add constraint grocery_items_qty_check check (qty >= 1 and qty <= 99);
