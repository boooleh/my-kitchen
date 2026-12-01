-- ══════════════════════════════════════════════════════════════
-- My Kitchen — Frysen ("freezer_items")
-- Paste into Supabase → SQL Editor → Run
--
-- What this adds:
--   A shared list of what is in the freezer, with a "håller till" date.
--   Home shows the items sorted by expiry, with a green / orange / red
--   status, and a banner when something is about to go bad.
--
-- Safe to run more than once: nothing here deletes or overwrites data.
-- ══════════════════════════════════════════════════════════════


-- ── 1. TABLE ──────────────────────────────────────────────────
-- frozen_at / expires_at are plain dates (no time of day), so there is no
-- timezone to get wrong. kind is the type the user picked (mince, meat,
-- bread, meal, veg, other) and only decides the icon and the suggested date.

CREATE TABLE IF NOT EXISTS freezer_items (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  name         text NOT NULL,
  kind         text,
  qty          integer NOT NULL DEFAULT 1 CHECK (qty >= 1),
  frozen_at    date NOT NULL DEFAULT current_date,
  expires_at   date NOT NULL,
  created_by   uuid REFERENCES auth.users(id),
  created_at   timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS freezer_items_household_idx ON freezer_items (household_id);


-- ── 2. ROW LEVEL SECURITY ─────────────────────────────────────
-- Same pattern as cooked_log: any member of the household can view, add,
-- edit and remove items. Nobody outside the household can see them.

ALTER TABLE freezer_items ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Members can view their freezer" ON freezer_items;
CREATE POLICY "Members can view their freezer"
ON freezer_items FOR SELECT
USING (
  household_id IN (
    SELECT household_id FROM household_members
    WHERE user_id = auth.uid()
  )
);

DROP POLICY IF EXISTS "Members can add to their freezer" ON freezer_items;
CREATE POLICY "Members can add to their freezer"
ON freezer_items FOR INSERT
WITH CHECK (
  household_id IN (
    SELECT household_id FROM household_members
    WHERE user_id = auth.uid()
  )
);

DROP POLICY IF EXISTS "Members can edit their freezer" ON freezer_items;
CREATE POLICY "Members can edit their freezer"
ON freezer_items FOR UPDATE
USING (
  household_id IN (
    SELECT household_id FROM household_members
    WHERE user_id = auth.uid()
  )
)
WITH CHECK (
  household_id IN (
    SELECT household_id FROM household_members
    WHERE user_id = auth.uid()
  )
);

DROP POLICY IF EXISTS "Members can remove from their freezer" ON freezer_items;
CREATE POLICY "Members can remove from their freezer"
ON freezer_items FOR DELETE
USING (
  household_id IN (
    SELECT household_id FROM household_members
    WHERE user_id = auth.uid()
  )
);


-- ── 3. REALTIME ───────────────────────────────────────────────
-- Without this the table works, but changes don't show up live on the
-- other phone.

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND tablename = 'freezer_items'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE freezer_items;
  END IF;
END $$;


-- ── 4. VERIFY ─────────────────────────────────────────────────
-- Expect: freezer_table = 1, freezer_policies = 4, realtime_on = 1

SELECT
  (SELECT COUNT(*) FROM information_schema.tables
     WHERE table_schema = 'public' AND table_name = 'freezer_items')  AS freezer_table,
  (SELECT COUNT(*) FROM pg_policies
     WHERE tablename = 'freezer_items')                                AS freezer_policies,
  (SELECT COUNT(*) FROM pg_publication_tables
     WHERE pubname = 'supabase_realtime' AND tablename = 'freezer_items') AS realtime_on;
