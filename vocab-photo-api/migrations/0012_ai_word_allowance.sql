-- words-from-ai: the AI word-list allowance (docs/features/words-from-ai/spec.md §1, AC-05).
-- Revert with vocab-photo-api/migrations/down/0012_ai_word_allowance.sql.
--
-- A copy of 0011_pdf_import_allowance for "Generate words with AI", counted apart from PDF
-- imports (owner, 2026-11-23): both counters are taken together in one D1 batch before the AI
-- call; the day total is raised only while it is below 20 and the address window below 10, and
-- the address window only if the day total was raised (`changes() = 1`). Limits are constants in
-- src/generate/allowance.ts. Times are ISO-8601 UTC strings, as in 0001_sessions.

-- One address's generations in one fixed 10-minute window (<= 10 per 10 minutes).
-- `ip_hash` is the lowercase hex SHA-256 of `cf-connecting-ip`, never the address.
-- The daily clean-up deletes every window that started before the current one.
CREATE TABLE IF NOT EXISTS ai_word_imports (
  ip_hash         TEXT    NOT NULL CHECK (length(ip_hash) = 64),
  window_start    TEXT    NOT NULL,
  used            INTEGER NOT NULL DEFAULT 0 CHECK (used >= 0),
  PRIMARY KEY (ip_hash, window_start)
);

CREATE INDEX IF NOT EXISTS ai_word_imports_window_start_idx ON ai_word_imports (window_start);

-- All generations of one UTC day, from any address (<= 20 per UTC day).
-- `utc_day` is 'YYYY-MM-DD'. Holds no address, so it is not cleaned up.
CREATE TABLE IF NOT EXISTS all_ai_word_imports (
  utc_day         TEXT    PRIMARY KEY,
  used            INTEGER NOT NULL DEFAULT 0 CHECK (used >= 0)
);
