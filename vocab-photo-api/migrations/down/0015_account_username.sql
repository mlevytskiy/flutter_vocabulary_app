-- Reverts 0015_account_username (account-login). Kept out of the top-level migrations folder.
-- Apply with:
--   npx wrangler d1 execute DB --local --file migrations/down/0015_account_username.sql
-- Accounts without an email cannot go back to the NOT NULL email column: they are deleted
-- (with their sign-ins). Every other account and sign-in is kept; usernames are lost.

CREATE TABLE users_old (
  id TEXT PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('student', 'teacher')),
  password_hash TEXT,
  google_sub TEXT UNIQUE,
  google_email TEXT,
  created_at INTEGER NOT NULL
);
INSERT INTO users_old (id, email, name, role, password_hash, google_sub, google_email, created_at)
SELECT id, email, name, role, password_hash, google_sub, google_email, created_at
FROM users WHERE email IS NOT NULL;

CREATE TABLE auth_sessions_copy AS
  SELECT * FROM auth_sessions WHERE user_id IN (SELECT id FROM users_old);
DROP INDEX IF EXISTS auth_sessions_user;
DROP TABLE auth_sessions;
DROP TABLE users;
ALTER TABLE users_old RENAME TO users;

CREATE TABLE auth_sessions (
  token_hash TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at INTEGER NOT NULL,
  last_used_at INTEGER NOT NULL
);
INSERT INTO auth_sessions SELECT token_hash, user_id, created_at, last_used_at FROM auth_sessions_copy;
DROP TABLE auth_sessions_copy;
CREATE INDEX auth_sessions_user ON auth_sessions(user_id);

DELETE FROM d1_migrations WHERE name = '0015_account_username.sql';
