-- account-login (owner, 2026-11-30): the email becomes optional and every account gets a
-- username, unique ignoring case, to sign in with. SQLite cannot drop NOT NULL in place, so
-- `users` is rebuilt; every account and sign-in is kept.
-- Order matters: `auth_sessions` references `users` with ON DELETE CASCADE, so its rows are
-- copied aside and the table dropped before the old `users` goes, then put back.
-- Revert with migrations/down/0015_account_username.sql.

CREATE TABLE users_new (
  id TEXT PRIMARY KEY,
  -- 3-30 of a-z, A-Z, 0-9, '.', '_' (checked in code); compared ignoring case.
  username TEXT NOT NULL UNIQUE COLLATE NOCASE,
  -- Lowercased; NULL when the person gave none. Several NULLs are allowed by UNIQUE.
  email TEXT UNIQUE,
  name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('student', 'teacher')),
  password_hash TEXT,
  google_sub TEXT UNIQUE,
  google_email TEXT,
  created_at INTEGER NOT NULL
);

-- Accounts from before get the email's first part plus the start of their id as username
-- (unique because the id is), e.g. "olena_3f9a2c".
INSERT INTO users_new (id, username, email, name, role, password_hash, google_sub, google_email, created_at)
SELECT id,
       substr(lower(replace(replace(substr(email, 1, instr(email, '@') - 1), '-', '_'), '+', '_')), 1, 20)
         || '_' || substr(replace(id, '-', ''), 1, 6),
       email, name, role, password_hash, google_sub, google_email, created_at
FROM users;

CREATE TABLE auth_sessions_copy AS SELECT * FROM auth_sessions;
DROP INDEX IF EXISTS auth_sessions_user;
DROP TABLE auth_sessions;
DROP TABLE users;
ALTER TABLE users_new RENAME TO users;

CREATE TABLE auth_sessions (
  token_hash TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at INTEGER NOT NULL,
  last_used_at INTEGER NOT NULL
);
INSERT INTO auth_sessions (token_hash, user_id, created_at, last_used_at)
SELECT token_hash, user_id, created_at, last_used_at FROM auth_sessions_copy;
DROP TABLE auth_sessions_copy;
CREATE INDEX auth_sessions_user ON auth_sessions(user_id);
