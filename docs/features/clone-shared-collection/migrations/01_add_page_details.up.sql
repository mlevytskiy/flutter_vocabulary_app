-- clone-shared-collection: what a publish now carries beyond words, translations and
-- definitions (spec US-09, AC-13, AC-25; sad §5, §6 F8; ADR-0003).
-- Promote to vocab-photo-api/migrations/0013_page_details.sql (implement assigns the
-- real number); revert with vocab-photo-api/migrations/down/0013_page_details.sql.
-- Every column is nullable and NULL means "not sent": every page published before this
-- feature, and any publish from an older app, shows none of them (AC-25) and still shows
-- the QR code (AC-03). Only a create, a republish or an append (POST /sessions,
-- POST /sessions/:id/dialogues) writes them; partners never edit them, so they carry no
-- *_rev column -- a republish raises replaced_rev and clones take them through the full
-- read (ADR-0003). Text limits are checked in code (handlers.ts), as 0001 does; the page
-- renders every value through escapeHtml.

-- The collection's description, shown under the title.
ALTER TABLE sessions ADD COLUMN description TEXT;
-- The collection's typed tags as JSON: {"origin": ["..."], "topic": ["..."]}.
ALTER TABLE sessions ADD COLUMN tags_json TEXT;

-- The row's example sentence (WordContext.text), the word as the sentence writes it
-- (WordContext.form) and the publisher's own sentence translation (WordContext.translation).
ALTER TABLE rows ADD COLUMN context TEXT;
ALTER TABLE rows ADD COLUMN context_form TEXT;
ALTER TABLE rows ADD COLUMN context_translation TEXT;
-- A film word's origin as JSON: {"film": "...", "season": 1, "episode": 2, "time": "00:12:34"};
-- NULL for any row that is not from a film.
ALTER TABLE rows ADD COLUMN origin_json TEXT;
