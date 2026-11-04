-- ══════════════════════════════════════════════════════════════
-- My Kitchen — recipe sides ("Passar till")
-- Paste into Supabase → SQL Editor → Run
--
-- A side is just another recipe (e.g. Yoghurtsås, Ris, Sallad). This table
-- links a main recipe to the recipes that go well with it, so the same side
-- can be reused by many dishes.
-- ══════════════════════════════════════════════════════════════


-- ── 1. TABLE ──────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS recipe_sides (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipe_id       uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  side_recipe_id  uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  sort_order      integer NOT NULL DEFAULT 0,
  created_at      timestamptz NOT NULL DEFAULT now(),

  -- A recipe can't be its own side, and the same pair can't be linked twice.
  CHECK (recipe_id <> side_recipe_id),
  UNIQUE (recipe_id, side_recipe_id)
);

-- ON DELETE CASCADE on both columns: deleting either recipe removes the link,
-- so the app's existing delete flow needs no extra step.

CREATE INDEX IF NOT EXISTS recipe_sides_recipe_idx ON recipe_sides (recipe_id);


-- ── 2. ROW LEVEL SECURITY ─────────────────────────────────────
-- Read: any recipe your household can see (or a public one).
-- Write: only between two recipes that both belong to your household.

ALTER TABLE recipe_sides ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Members can view sides in their household" ON recipe_sides;
CREATE POLICY "Members can view sides in their household"
ON recipe_sides FOR SELECT
USING (
  recipe_id IN (
    SELECT id FROM recipes
    WHERE household_id IN (
      SELECT household_id FROM household_members
      WHERE user_id = auth.uid()
    )
    OR is_public = true
  )
);

DROP POLICY IF EXISTS "Members can add sides in their household" ON recipe_sides;
CREATE POLICY "Members can add sides in their household"
ON recipe_sides FOR INSERT
WITH CHECK (
  recipe_id IN (
    SELECT id FROM recipes
    WHERE household_id IN (
      SELECT household_id FROM household_members
      WHERE user_id = auth.uid()
    )
  )
  AND side_recipe_id IN (
    SELECT id FROM recipes
    WHERE household_id IN (
      SELECT household_id FROM household_members
      WHERE user_id = auth.uid()
    )
  )
);

DROP POLICY IF EXISTS "Members can remove sides in their household" ON recipe_sides;
CREATE POLICY "Members can remove sides in their household"
ON recipe_sides FOR DELETE
USING (
  recipe_id IN (
    SELECT id FROM recipes
    WHERE household_id IN (
      SELECT household_id FROM household_members
      WHERE user_id = auth.uid()
    )
  )
);


-- ── 3. VERIFY ─────────────────────────────────────────────────

SELECT COUNT(*) AS policies
FROM pg_policies
WHERE tablename = 'recipe_sides';
-- Expect: policies = 3
