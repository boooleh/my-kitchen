-- ============================================================
-- Flera inköpslistor per hushåll (t.ex. "Julmat")
-- Kör hela filen i Supabase SQL Editor. Säker att köra flera gånger.
-- ============================================================

-- 0. STÄDNING (kördes 2026-12-04 innan steg 2 gick att skapa)
--    Gamla racebuggen hade gett ett hushåll 22 listor. Tomma dubbletter av
--    "Inköpslista" togs bort (hushållets äldsta lista behålls alltid) och en
--    lista utan namn fick namnet "Inköpslista". Inga varor försvann.
DELETE FROM grocery_lists gl
WHERE gl.name = 'Inköpslista'
  AND NOT EXISTS (SELECT 1 FROM grocery_items gi WHERE gi.grocery_list_id = gl.id)
  AND gl.id <> (
    SELECT g2.id FROM grocery_lists g2
    WHERE g2.household_id = gl.household_id
    ORDER BY g2.created_at ASC
    LIMIT 1
  );
UPDATE grocery_lists SET name = 'Inköpslista' WHERE name IS NULL;

-- 1. Ta bort spärren "en lista per hushåll".
--    (Den lades till i supabase-fix-duplicate-lists.sql när två telefoner
--    råkade skapa varsin lista.)
DROP INDEX IF EXISTS grocery_lists_one_per_household;

-- 2. Ny spärr: två listor i samma hushåll får inte heta samma sak
--    (versaler/gemener spelar ingen roll). Den skyddar också mot att två
--    telefoner skapar den första listan samtidigt.
CREATE UNIQUE INDEX IF NOT EXISTS grocery_lists_unique_name_per_household
  ON grocery_lists (household_id, lower(name));

-- 3. Gör så att nya, omdöpta och borttagna listor syns direkt hos båda.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND tablename = 'grocery_lists'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE grocery_lists;
  END IF;
END $$;

-- 4. KONTROLL
-- 4a. Varje hushåll ska ha minst en lista, och inga dubbletter av namn.
SELECT h.name AS hushall, COUNT(gl.id) AS antal_listor
FROM households h
LEFT JOIN grocery_lists gl ON gl.household_id = h.id
GROUP BY h.id, h.name
ORDER BY antal_listor DESC;

-- 4b. grocery_lists ska ha regler för SELECT, INSERT, UPDATE och DELETE
--     (finns i supabase-rls-policies.sql).
SELECT policyname, cmd FROM pg_policies WHERE tablename = 'grocery_lists' ORDER BY cmd;
