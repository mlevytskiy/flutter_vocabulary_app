-- Reverts 0014_accounts (account-login). Kept out of the top-level migrations folder so
-- `wrangler d1 migrations apply` never runs it. Apply with:
--   npx wrangler d1 execute DB --local --file migrations/down/0014_accounts.sql
-- Every account and sign-in is lost; nothing else reads these tables.

DROP INDEX IF EXISTS auth_sessions_user;
DROP TABLE IF EXISTS auth_sessions;
DROP TABLE IF EXISTS users;

DELETE FROM d1_migrations WHERE name = '0014_accounts.sql';
