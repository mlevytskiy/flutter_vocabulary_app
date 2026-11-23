-- Reverts 0012_ai_word_allowance (words-from-ai). Kept out of the top-level migrations folder so
-- `wrangler d1 migrations apply` never runs it. Apply with:
--   npx wrangler d1 execute DB --local --file migrations/down/0012_ai_word_allowance.sql
-- The last statement forgets the migration so `migrations apply` can re-run it.

DROP TABLE IF EXISTS all_ai_word_imports;
DROP INDEX IF EXISTS ai_word_imports_window_start_idx;
DROP TABLE IF EXISTS ai_word_imports;

DELETE FROM d1_migrations WHERE name = '0012_ai_word_allowance.sql';
