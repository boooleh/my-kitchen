-- ══════════════════════════════════════════════════════════════
-- COOKED LOG — ALLOW EDITING (v2.17.0)
-- ══════════════════════════════════════════════════════════════
-- Food boxes could be added and removed but never changed, so there was no
-- UPDATE policy on cooked_log. Editing the name or the cooked date needs one.
--
-- Note on why this matters: without a policy, an UPDATE isn't rejected — RLS
-- just filters every row out and the update silently touches nothing. The app
-- now asks for the changed rows back so it can tell the difference, but the
-- real fix is this policy.
--
-- Run once in the Supabase SQL editor. Safe to re-run.

DROP POLICY IF EXISTS "Members can edit their cooked log" ON cooked_log;
CREATE POLICY "Members can edit their cooked log"
ON cooked_log FOR UPDATE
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
