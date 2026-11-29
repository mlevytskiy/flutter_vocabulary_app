-- Reverts 01_add_page_details (clone-shared-collection). Promote to
-- vocab-photo-api/migrations/down/0013_page_details.sql -- kept out of the top-level
-- migrations folder so `wrangler d1 migrations apply` never runs it. Apply with:
--   npx wrangler d1 execute DB --local --file migrations/down/0013_page_details.sql
-- Pages lose the description, tags, example sentences and word origins; words,
-- translations, definitions, row ids and the QR code are unaffected. The last statement
-- forgets the migration so `migrations apply` can re-run it.

ALTER TABLE rows DROP COLUMN origin_json;
ALTER TABLE rows DROP COLUMN context_translation;
ALTER TABLE rows DROP COLUMN context_form;
ALTER TABLE rows DROP COLUMN context;
ALTER TABLE sessions DROP COLUMN tags_json;
ALTER TABLE sessions DROP COLUMN description;

DELETE FROM d1_migrations WHERE name = '0013_page_details.sql';
