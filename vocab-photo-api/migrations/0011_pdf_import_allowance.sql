-- words-from-pdf: the PDF import allowance (ADR-0006, sad §8, AC-16).
-- Promoted from docs/features/words-from-pdf/migrations/01_create_pdf_imports.up.sql;
-- revert with vocab-photo-api/migrations/down/0011_pdf_import_allowance.sql.
--
-- A copy of 0002_subtitle_imports for PDF imports, counted apart from subtitles (spec AC-16):
-- both counters are taken together in one D1 batch before the AI call; the day total is raised
-- only while it is below 20 and the address window below 10, and the address window only if
-- the day total was raised (`changes() = 1`). Every Get words that reaches this step counts,
-- cancelled and failed ones too (clarify C8). Limits are constants in src/pdf/allowance.ts.
-- Times are ISO-8601 UTC strings, as in 0001_sessions.

-- One address's PDF imports in one fixed 10-minute window (spec §6: <= 10 per 10 minutes).
-- `ip_hash` is the lowercase hex SHA-256 of `cf-connecting-ip`, never the address (spec §6.1).
-- The daily clean-up deletes every window that started before the current one.
CREATE TABLE IF NOT EXISTS pdf_imports (
  ip_hash         TEXT    NOT NULL CHECK (length(ip_hash) = 64),
  window_start    TEXT    NOT NULL,
  used            INTEGER NOT NULL DEFAULT 0 CHECK (used >= 0),
  PRIMARY KEY (ip_hash, window_start)
);

CREATE INDEX IF NOT EXISTS pdf_imports_window_start_idx ON pdf_imports (window_start);

-- All PDF imports of one UTC day, from any address (spec §6: <= 20 per UTC day).
-- `utc_day` is 'YYYY-MM-DD'. Holds no address, so it is not cleaned up.
CREATE TABLE IF NOT EXISTS all_pdf_imports (
  utc_day         TEXT    PRIMARY KEY,
  used            INTEGER NOT NULL DEFAULT 0 CHECK (used >= 0)
);
