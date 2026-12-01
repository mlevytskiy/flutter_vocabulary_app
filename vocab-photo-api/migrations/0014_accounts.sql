-- account-login (owner, 2026-11-30): app accounts, before shared folders.
-- A user signs in from the app only (the shared page has no login). One row per person:
-- an email + password, a Google account, or both. `role` is what the person said they
-- are: 'student' or 'teacher'; they can change it on the Account screen.
-- Revert with migrations/down/0014_accounts.sql.

CREATE TABLE users (
  id TEXT PRIMARY KEY,
  -- Lowercased, trimmed. A Google-only account keeps the Google email here.
  email TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('student', 'teacher')),
  -- "pbkdf2$<iterations>$<salt b64>$<hash b64>"; NULL for a Google-only account.
  password_hash TEXT,
  -- Google's stable account id (the ID token's `sub`) and its email; NULL until connected.
  google_sub TEXT UNIQUE,
  google_email TEXT,
  created_at INTEGER NOT NULL
);

-- One row per signed-in app. Only the SHA-256 of the token is kept, so a database
-- read cannot sign anyone in.
CREATE TABLE auth_sessions (
  token_hash TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at INTEGER NOT NULL,
  last_used_at INTEGER NOT NULL
);
CREATE INDEX auth_sessions_user ON auth_sessions(user_id);
