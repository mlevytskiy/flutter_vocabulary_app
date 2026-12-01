// App accounts (account-login, owner 2026-11-30). Every route is behind the app secret:
// accounts are made and used from the mobile app only; the shared page has no login.
//
//   POST /auth/username       {username}                          -> {available, suggestions}
//   POST /auth/register       {username, email?, password, role}  -> {token, user}
//                             (no username: an app from before usernames; one is made from name/email)
//   POST /auth/login          {login | email, password}           -> {token, user}  login: email or username
//   POST /auth/google         {idToken, role?}                    -> {token, user} | {needsRole, email, name}
//   POST /auth/google/link    {idToken}            (signed in)    -> {user}
//   POST /auth/google/unlink  {}                   (signed in)    -> {user}
//   GET  /auth/me                                  (signed in)    -> {user}
//   POST /auth/role           {role}               (signed in)    -> {user}
//   POST /auth/logout                              (signed in)    -> {ok}
//   POST /auth/delete                              (signed in)    -> {ok}  the account and every sign-in, for good
//
// "Signed in" is `Authorization: Bearer <token>`. Errors are {error, code}; the app
// shows its own text per code.

import type { Env } from "../env";
import { jsonResponse } from "../http";
import { logEvent } from "../log";
import type { RouteContext, RouteDefinition } from "../routing";
import { verifyGoogleIdToken } from "./google";
import { hashPassword, newToken, sha256Hex, verifyPassword } from "./password";
import { USERNAME, freeUsernameFrom, isTaken, suggestUsernames } from "./usernames";

type Role = "student" | "teacher";

interface UserRow {
  id: string;
  username: string;
  /** Null when the person gave none (owner, 2026-11-30: the email is optional). */
  email: string | null;
  name: string;
  role: Role;
  password_hash: string | null;
  google_sub: string | null;
  google_email: string | null;
}

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const isRole = (v: unknown): v is Role => v === "student" || v === "teacher";
const fail = (status: number, code: string, error: string) => jsonResponse({ error, code }, status);

function publicUser(u: UserRow) {
  return {
    id: u.id,
    username: u.username,
    email: u.email,
    name: u.name,
    role: u.role,
    hasPassword: u.password_hash !== null,
    google: u.google_sub ? { connected: true, email: u.google_email } : { connected: false, email: null },
  };
}

async function readJson(request: Request): Promise<Record<string, unknown> | null> {
  try {
    const body = await request.json();
    return body && typeof body === "object" && !Array.isArray(body) ? (body as Record<string, unknown>) : null;
  } catch {
    return null;
  }
}

async function startSession(env: Env, user: UserRow): Promise<Response> {
  const token = newToken();
  const now = Date.now();
  await env.DB.prepare("INSERT INTO auth_sessions (token_hash, user_id, created_at, last_used_at) VALUES (?, ?, ?, ?)")
    .bind(await sha256Hex(token), user.id, now, now)
    .run();
  return jsonResponse({ token, user: publicUser(user) });
}

const userBy = (env: Env, column: "id" | "email" | "username" | "google_sub", value: string) =>
  env.DB.prepare(`SELECT * FROM users WHERE ${column} = ?`).bind(value).first<UserRow>();

/** The signed-in user and their token hash, or null. */
async function signedIn(env: Env, request: Request): Promise<{ user: UserRow; tokenHash: string } | null> {
  const header = request.headers.get("authorization") ?? "";
  const token = header.startsWith("Bearer ") ? header.slice(7).trim() : "";
  if (!token) return null;
  const tokenHash = await sha256Hex(token);
  const user = await env.DB.prepare(
    "SELECT users.* FROM auth_sessions JOIN users ON users.id = auth_sessions.user_id WHERE auth_sessions.token_hash = ?",
  ).bind(tokenHash).first<UserRow>();
  if (!user) return null;
  await env.DB.prepare("UPDATE auth_sessions SET last_used_at = ? WHERE token_hash = ?").bind(Date.now(), tokenHash).run();
  return { user, tokenHash };
}

const notSignedIn = () => fail(401, "not_signed_in", "Sign in again");
const badBody = (error = "Body must be JSON") => fail(400, "bad_request", error);

/** Is a username free? When not, close free ones. Lets the app check while the person types. */
async function handleUsername({ request, env }: RouteContext): Promise<Response> {
  const body = await readJson(request);
  const username = typeof body?.username === "string" ? body.username.trim() : "";
  if (!USERNAME.test(username)) return fail(400, "bad_username", "Use 3-30 letters, digits, dots or underscores");
  if (!(await isTaken(env, username))) return jsonResponse({ available: true, suggestions: [] });
  return jsonResponse({ available: false, suggestions: await suggestUsernames(env, username) });
}

async function handleRegister({ request, env }: RouteContext): Promise<Response> {
  const body = await readJson(request);
  if (!body) return badBody();
  const email = typeof body.email === "string" && body.email.trim() ? body.email.trim().toLowerCase() : null;
  const password = typeof body.password === "string" ? body.password : "";
  const legacyName = typeof body.name === "string" ? body.name.trim() : "";
  const sent = typeof body.username === "string" ? body.username.trim() : null;
  if (sent !== null && !USERNAME.test(sent)) {
    return fail(400, "bad_username", "Use 3-30 letters, digits, dots or underscores");
  }
  if (email !== null && (!EMAIL.test(email) || email.length > 254)) return fail(400, "bad_email", "Enter a valid email");
  // Any password for now (owner, 2026-12-01); only empty or absurdly long ones are refused.
  if (password.length === 0 || password.length > 1000) return fail(400, "weak_password", "Enter a password");
  if (sent === null && !legacyName) return fail(400, "bad_username", "Choose a username");
  if (!isRole(body.role)) return fail(400, "bad_role", "Choose student or teacher");
  if (email !== null && (await userBy(env, "email", email))) {
    return fail(409, "email_in_use", "This email already has an account");
  }
  if (sent !== null && (await isTaken(env, sent))) {
    return jsonResponse(
      { error: "This username is taken", code: "username_taken", suggestions: await suggestUsernames(env, sent) },
      409,
    );
  }
  // An app from before usernames sends a name and an email and gets a username made for it.
  const username = sent ?? (await freeUsernameFrom(env, email ? email.split("@")[0] : legacyName));
  const user: UserRow = {
    id: crypto.randomUUID(),
    username,
    email,
    name: legacyName && [...legacyName].length <= 60 ? legacyName : username,
    role: body.role,
    password_hash: await hashPassword(password),
    google_sub: null,
    google_email: null,
  };
  try {
    await env.DB.prepare(
      "INSERT INTO users (id, username, email, name, role, password_hash, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)",
    ).bind(user.id, user.username, user.email, user.name, user.role, user.password_hash, Date.now()).run();
  } catch (err) {
    // Two people taking the same name at once: the UNIQUE index decides.
    if (String(err).includes("UNIQUE")) {
      return jsonResponse(
        { error: "This username is taken", code: "username_taken", suggestions: await suggestUsernames(env, username) },
        409,
      );
    }
    throw err;
  }
  logEvent("account created", { via: "password", role: user.role, email: email !== null });
  return startSession(env, user);
}

async function handleLogin({ request, env }: RouteContext): Promise<Response> {
  const body = await readJson(request);
  if (!body) return badBody();
  // `login` is an email or a username; `email` is what apps from before usernames send.
  const raw = typeof body.login === "string" ? body.login : typeof body.email === "string" ? body.email : "";
  const login = raw.trim();
  const password = typeof body.password === "string" ? body.password : "";
  const user = !login
    ? null
    : login.includes("@")
      ? await userBy(env, "email", login.toLowerCase())
      : await userBy(env, "username", login);
  if (!user || !user.password_hash || !(await verifyPassword(password, user.password_hash))) {
    // A Google-only account says so, so the person knows to use the Google button.
    if (user && !user.password_hash) return fail(401, "use_google", "This account signs in with Google");
    return fail(401, "bad_credentials", "Wrong email, username or password");
  }
  return startSession(env, user);
}

async function handleGoogle({ request, env }: RouteContext): Promise<Response> {
  const body = await readJson(request);
  if (!body || typeof body.idToken !== "string") return badBody("idToken is required");
  const identity = await verifyGoogleIdToken(env, body.idToken);
  if (!identity) return fail(401, "bad_google_token", "Google sign-in failed");
  const linked = await userBy(env, "google_sub", identity.sub);
  if (linked) return startSession(env, linked);
  // An email + password account with this email: connecting Google is the owner's step,
  // from the Account screen after a password sign-in, never done silently here.
  if (await userBy(env, "email", identity.email)) {
    return fail(409, "email_in_use", "This email already has an account");
  }
  if (!isRole(body.role)) return jsonResponse({ needsRole: true, email: identity.email, name: identity.name });
  const user: UserRow = {
    id: crypto.randomUUID(),
    username: await freeUsernameFrom(env, identity.email.split("@")[0]),
    email: identity.email,
    name: identity.name,
    role: body.role,
    password_hash: null,
    google_sub: identity.sub,
    google_email: identity.email,
  };
  await env.DB.prepare(
    "INSERT INTO users (id, username, email, name, role, google_sub, google_email, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
  ).bind(user.id, user.username, user.email, user.name, user.role, user.google_sub, user.google_email, Date.now()).run();
  logEvent("account created", { via: "google", role: user.role });
  return startSession(env, user);
}

async function handleGoogleLink({ request, env }: RouteContext): Promise<Response> {
  const session = await signedIn(env, request);
  if (!session) return notSignedIn();
  const body = await readJson(request);
  if (!body || typeof body.idToken !== "string") return badBody("idToken is required");
  const identity = await verifyGoogleIdToken(env, body.idToken);
  if (!identity) return fail(401, "bad_google_token", "Google sign-in failed");
  const other = await userBy(env, "google_sub", identity.sub);
  if (other && other.id !== session.user.id) {
    return fail(409, "google_in_use", "This Google account belongs to another account");
  }
  await env.DB.prepare("UPDATE users SET google_sub = ?, google_email = ? WHERE id = ?")
    .bind(identity.sub, identity.email, session.user.id)
    .run();
  return jsonResponse({ user: publicUser({ ...session.user, google_sub: identity.sub, google_email: identity.email }) });
}

async function handleGoogleUnlink({ request, env }: RouteContext): Promise<Response> {
  const session = await signedIn(env, request);
  if (!session) return notSignedIn();
  // Without a password the account would have no way in.
  if (!session.user.password_hash) return fail(409, "no_password", "This account signs in only with Google");
  await env.DB.prepare("UPDATE users SET google_sub = NULL, google_email = NULL WHERE id = ?").bind(session.user.id).run();
  return jsonResponse({ user: publicUser({ ...session.user, google_sub: null, google_email: null }) });
}

async function handleMe({ request, env }: RouteContext): Promise<Response> {
  const session = await signedIn(env, request);
  return session ? jsonResponse({ user: publicUser(session.user) }) : notSignedIn();
}

async function handleRole({ request, env }: RouteContext): Promise<Response> {
  const session = await signedIn(env, request);
  if (!session) return notSignedIn();
  const body = await readJson(request);
  if (!body || !isRole(body.role)) return fail(400, "bad_role", "Choose student or teacher");
  await env.DB.prepare("UPDATE users SET role = ? WHERE id = ?").bind(body.role, session.user.id).run();
  return jsonResponse({ user: publicUser({ ...session.user, role: body.role }) });
}

async function handleLogout({ request, env }: RouteContext): Promise<Response> {
  const session = await signedIn(env, request);
  if (session) await env.DB.prepare("DELETE FROM auth_sessions WHERE token_hash = ?").bind(session.tokenHash).run();
  return jsonResponse({ ok: true });
}

/**
 * Deletes the signed-in account and every sign-in of it, on every phone. Nothing else on
 * the server belongs to an account yet: shared pages are not linked to one.
 */
async function handleDelete({ request, env }: RouteContext): Promise<Response> {
  const session = await signedIn(env, request);
  if (!session) return notSignedIn();
  await env.DB.batch([
    env.DB.prepare("DELETE FROM auth_sessions WHERE user_id = ?").bind(session.user.id),
    env.DB.prepare("DELETE FROM users WHERE id = ?").bind(session.user.id),
  ]);
  logEvent("account deleted", { role: session.user.role });
  return jsonResponse({ ok: true });
}

export const authRoutes: RouteDefinition[] = [
  { method: "POST", pattern: /^\/auth\/username$/, public: false, handler: handleUsername },
  { method: "POST", pattern: /^\/auth\/register$/, public: false, handler: handleRegister },
  { method: "POST", pattern: /^\/auth\/login$/, public: false, handler: handleLogin },
  { method: "POST", pattern: /^\/auth\/google$/, public: false, handler: handleGoogle },
  { method: "POST", pattern: /^\/auth\/google\/link$/, public: false, handler: handleGoogleLink },
  { method: "POST", pattern: /^\/auth\/google\/unlink$/, public: false, handler: handleGoogleUnlink },
  { method: "GET", pattern: /^\/auth\/me$/, public: false, handler: handleMe },
  { method: "POST", pattern: /^\/auth\/role$/, public: false, handler: handleRole },
  { method: "POST", pattern: /^\/auth\/logout$/, public: false, handler: handleLogout },
  { method: "POST", pattern: /^\/auth\/delete$/, public: false, handler: handleDelete },
];
