-- v2.27.0: hjärta på recept. Delas av hushållet, precis som "planned".
alter table public.recipes
  add column if not exists is_favourite boolean not null default false;

-- Recept som redan räknas som favoriter (snitt 2,5+) får hjärta.
update public.recipes r
set is_favourite = true
where (select avg(rating) from public.recipe_ratings x where x.recipe_id = r.id) >= 2.5;
