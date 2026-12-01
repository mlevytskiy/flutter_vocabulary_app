// account-login (owner, 2026-11-30): app accounts — register, sign in, Google sign-in
// and connecting Google to an existing account, the role. Google is test/google-stub.mjs.
import assert from "node:assert/strict";
import { test } from "node:test";
import { appHeaders, baseUrl, d1 } from "./helpers.mjs";

const unique = () => `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;
const post = (path, body, token, headers = appHeaders({ "content-type": "application/json" })) =>
  fetch(`${baseUrl}${path}`, {
    method: "POST",
    headers: token ? { ...headers, authorization: `Bearer ${token}` } : headers,
    body: typeof body === "string" ? body : JSON.stringify(body ?? {}),
  });
const me = (token) => fetch(`${baseUrl}/auth/me`, { headers: { ...appHeaders(), authorization: `Bearer ${token}` } });

async function register(extra = {}) {
  const email = `p${unique()}@example.com`;
  const username = `u${unique()}`;
  const res = await post("/auth/register", { username, email, password: "secret123", role: "teacher", ...extra });
  assert.equal(res.status, 200);
  return { email, username, ...(await res.json()) };
}

test("every auth route needs the app secret", async () => {
  const res = await post("/auth/login", { email: "a@b.co", password: "x" }, null, { "content-type": "application/json" });
  assert.equal(res.status, 401);
});

test("register, then sign in with the same email in another case", async () => {
  const { email, username, token, user } = await register();
  assert.match(token, /^[0-9a-f]{64}$/);
  assert.deepEqual(
    { ...user, id: undefined },
    {
      id: undefined, username, email, name: username, role: "teacher", hasPassword: true,
      google: { connected: false, email: null },
    },
  );
  const stored = await d1(`SELECT password_hash FROM users WHERE id = '${user.id}'`);
  assert.match(stored[0].password_hash, /^pbkdf2\$100000\$/);
  const login = await post("/auth/login", { email: ` ${email.toUpperCase()} `, password: "secret123" });
  assert.equal(login.status, 200);
  assert.equal((await login.json()).user.id, user.id);
});

test("register refuses bad fields and a taken email", async () => {
  const email = `p${unique()}@example.com`;
  const base = { username: `u${unique()}`, email, password: "secret123", role: "student" };
  const code = async (body) => (await (await post("/auth/register", body)).json()).code;
  assert.equal(await code({ ...base, email: "nope" }), "bad_email");
  assert.equal(await code({ ...base, password: "" }), "weak_password");
  // Any password for now (owner, 2026-12-01): one character is enough.
  assert.equal((await post("/auth/register", { ...base, username: `u${unique()}`, email: undefined, password: "1" })).status, 200);
  assert.equal(await code({ ...base, username: "ab" }), "bad_username");
  assert.equal(await code({ ...base, username: "has space" }), "bad_username");
  assert.equal(await code({ ...base, username: "_lead" }), "bad_username");
  assert.equal(await code({ ...base, role: "admin" }), "bad_role");
  assert.equal((await post("/auth/register", "not json")).status, 400);
  assert.equal((await post("/auth/register", base)).status, 200);
  const again = await post("/auth/register", { ...base, username: `u${unique()}` });
  assert.equal(again.status, 409);
  assert.equal((await again.json()).code, "email_in_use");
});

test("a wrong password or unknown email or username is bad_credentials", async () => {
  const { email } = await register();
  for (const body of [
    { email, password: "wrong-one" },
    { email: `x${unique()}@example.com`, password: "secret123" },
    { login: `nobody${unique()}`, password: "secret123" },
  ]) {
    const res = await post("/auth/login", body);
    assert.equal(res.status, 401);
    assert.equal((await res.json()).code, "bad_credentials");
  }
});

test("me, change role, log out", async () => {
  const { token } = await register();
  assert.equal((await (await me(token)).json()).user.role, "teacher");
  const role = await post("/auth/role", { role: "student" }, token);
  assert.equal((await role.json()).user.role, "student");
  assert.equal((await (await me(token)).json()).user.role, "student");
  assert.equal((await post("/auth/role", { role: "boss" }, token)).status, 400);
  assert.equal((await post("/auth/logout", {}, token)).status, 200);
  const after = await me(token);
  assert.equal(after.status, 401);
  assert.equal((await after.json()).code, "not_signed_in");
});

test("Google: a new person picks a role, then gets an account; next time signs straight in", async () => {
  const sub = unique();
  const email = `g${sub}@gmail.com`;
  const idToken = `STUB:${sub}:${email}:Taras`;
  const first = await post("/auth/google", { idToken });
  assert.equal(first.status, 200);
  assert.deepEqual(await first.json(), { needsRole: true, email, name: "Taras" });
  const created = await (await post("/auth/google", { idToken, role: "student" })).json();
  assert.equal(created.user.role, "student");
  assert.equal(created.user.hasPassword, false);
  assert.deepEqual(created.user.google, { connected: true, email });
  const again = await (await post("/auth/google", { idToken })).json();
  assert.equal(again.user.id, created.user.id);
  // A Google-only account cannot use the password form.
  const pw = await post("/auth/login", { email, password: "whatever1" });
  assert.equal((await pw.json()).code, "use_google");
  // Nor drop its only way in.
  assert.equal((await (await post("/auth/google/unlink", {}, created.token)).json()).code, "no_password");
});

test("Google refuses a bad token, another app's token and an unverified email", async () => {
  for (const idToken of ["garbage", `STUB-AUD:${unique()}:a@gmail.com`, `STUB-UNVERIFIED:${unique()}:b@gmail.com`]) {
    const res = await post("/auth/google", { idToken, role: "student" });
    assert.equal(res.status, 401, idToken);
    assert.equal((await res.json()).code, "bad_google_token");
  }
});

test("Google with the email of a password account asks to connect, it never merges silently", async () => {
  const { email } = await register();
  const res = await post("/auth/google", { idToken: `STUB:${unique()}:${email}:Olena`, role: "student" });
  assert.equal(res.status, 409);
  assert.equal((await res.json()).code, "email_in_use");
});

test("connect Google to a password account, sign in with it, disconnect", async () => {
  const { email, token, user } = await register();
  const sub = unique();
  const idToken = `STUB:${sub}:${email}:Olena`;
  assert.equal((await post("/auth/google/link", { idToken })).status, 401);
  const linked = await (await post("/auth/google/link", { idToken }, token)).json();
  assert.deepEqual(linked.user.google, { connected: true, email });
  const viaGoogle = await (await post("/auth/google", { idToken })).json();
  assert.equal(viaGoogle.user.id, user.id);
  const unlinked = await (await post("/auth/google/unlink", {}, token)).json();
  assert.deepEqual(unlinked.user.google, { connected: false, email: null });
});

test("a Google account already used by someone else cannot be connected", async () => {
  const sub = unique();
  const idToken = `STUB:${sub}:g${sub}@gmail.com:Ann`;
  await post("/auth/google", { idToken, role: "student" });
  const { token } = await register();
  const res = await post("/auth/google/link", { idToken }, token);
  assert.equal(res.status, 409);
  assert.equal((await res.json()).code, "google_in_use");
});

test("delete account: the account and its sign-ins on every phone are gone, the email is free again", async () => {
  const { email, token, user } = await register();
  const second = await (await post("/auth/login", { email, password: "secret123" })).json();
  assert.equal((await post("/auth/delete", {})).status, 401);
  const res = await post("/auth/delete", {}, token);
  assert.equal(res.status, 200);
  assert.deepEqual(await res.json(), { ok: true });
  assert.equal((await me(second.token)).status, 401);
  assert.deepEqual(await d1(`SELECT id FROM users WHERE id = '${user.id}'`), []);
  assert.deepEqual(await d1(`SELECT token_hash FROM auth_sessions WHERE user_id = '${user.id}'`), []);
  assert.equal((await post("/auth/login", { email, password: "secret123" })).status, 401);
  assert.equal((await post("/auth/register", { email, password: "secret123", name: "New", role: "student" })).status, 200);
});

test("email is optional: register with a username only, sign in with it in any case", async () => {
  const username = `Olena_${unique()}`;
  const res = await post("/auth/register", { username, password: "secret123", role: "student" });
  assert.equal(res.status, 200);
  const { user } = await res.json();
  assert.equal(user.email, null);
  assert.equal(user.username, username);
  const login = await post("/auth/login", { login: username.toUpperCase(), password: "secret123" });
  assert.equal(login.status, 200);
  assert.equal((await login.json()).user.id, user.id);
  // Several accounts may have no email.
  assert.equal((await post("/auth/register", { username: `x${unique()}`, password: "secret123", role: "student" })).status, 200);
});

test("sign in with the email or the username of the same account", async () => {
  const { email, username, user } = await register();
  for (const login of [email, username]) {
    const res = await post("/auth/login", { login, password: "secret123" });
    assert.equal((await res.json()).user.id, user.id, login);
  }
});

test("a taken username, in any case, answers 409 with free suggestions made of the name plus numbers", async () => {
  const name = `olena${unique().replace(/\d/g, "")}`;
  assert.equal((await post("/auth/register", { username: name, password: "secret123", role: "student" })).status, 200);
  await post("/auth/register", { username: `${name}1`, password: "secret123", role: "student" });
  const res = await post("/auth/register", { username: name.toUpperCase(), password: "secret123", role: "student" });
  assert.equal(res.status, 409);
  const body = await res.json();
  assert.equal(body.code, "username_taken");
  assert.equal(body.suggestions.length, 3);
  for (const s of body.suggestions) {
    assert.match(s, new RegExp(`^${name}\\d+$`, "i"));
    assert.notEqual(s.toLowerCase(), `${name}1`, "a taken one is never suggested");
  }
  const free = await post("/auth/register", { username: body.suggestions[0], password: "secret123", role: "student" });
  assert.equal(free.status, 200);
});

test("POST /auth/username says whether a name is free and suggests others when not", async () => {
  const name = `maks${unique().replace(/\d/g, "")}`;
  assert.deepEqual(await (await post("/auth/username", { username: name })).json(), { available: true, suggestions: [] });
  await post("/auth/register", { username: name, password: "secret123", role: "teacher" });
  const taken = await (await post("/auth/username", { username: name })).json();
  assert.equal(taken.available, false);
  assert.equal(taken.suggestions.length, 3);
  assert.equal((await post("/auth/username", { username: "a b" })).status, 400);
});

test("an app from before usernames (name + email) still registers and signs in", async () => {
  const email = `old${unique()}@example.com`;
  const res = await post("/auth/register", { email, password: "secret123", name: "Old App", role: "student" });
  assert.equal(res.status, 200);
  const { user } = await res.json();
  assert.equal(user.name, "Old App");
  assert.match(user.username, /^old[a-z0-9]+$/);
  assert.equal((await post("/auth/login", { email, password: "secret123" })).status, 200);
});

test("a Google sign-up gets a username from the email, with numbers when taken", async () => {
  const local = `gname${unique().replace(/\d/g, "")}`;
  await post("/auth/register", { username: local, password: "secret123", role: "student" });
  const sub = unique();
  const res = await post("/auth/google", { idToken: `STUB:${sub}:${local}@gmail.com:G`, role: "student" });
  const { user } = await res.json();
  assert.match(user.username, new RegExp(`^${local}\\d+$`));
});
