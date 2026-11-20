-- Reverts 0011_pdf_import_allowance (words-from-pdf). Promoted from
-- docs/features/words-from-pdf/migrations/01_create_pdf_imports.down.sql to
-- vocab-photo-api/migrations/down/0011_pdf_import_allowance.sql — kept out of the top-level
-- migrations folder so `wrangler d1 migrations apply` never runs it. Apply with:
--   npx wrangler d1 execute DB --local --file migrations/down/0011_pdf_import_allowance.sql
-- The last statement forgets the migration so `migrations apply` can re-run it.

DROP TABLE IF EXISTS all_pdf_imports;
DROP INDEX IF EXISTS pdf_imports_window_start_idx;
DROP TABLE IF EXISTS pdf_imports;

DELETE FROM d1_migrations WHERE name = '0011_pdf_import_allowance.sql';
