// Usernames for app accounts (account-login, owner 2026-11-30): 3-30 of a-z, A-Z, 0-9, '.'
// and '_', starting with a letter or digit, unique ignoring case (the column is COLLATE NOCASE).
// A taken name gets free suggestions: the same name with numbers added.

import type { Env } from "../env";

export const USERNAME = /^[A-Za-z0-9][A-Za-z0-9._]{2,29}$/;

export const isTaken = async (env: Env, username: string) =>
  (await env.DB.prepare("SELECT 1 FROM users WHERE username = ?").bind(username).first()) !== null;

/** [base] cut to fit, plus a number, for each candidate. */
function withNumber(base: string, n: number): string {
  const tail = String(n);
  return base.slice(0, 30 - tail.length) + tail;
}

/**
 * Up to [count] free usernames close to [wanted]: the name with small numbers first
 * (olena1..olena9), then with random 2-4 digit numbers. One query checks all candidates.
 */
export async function suggestUsernames(env: Env, wanted: string, count = 3): Promise<string[]> {
  let base = wanted.replace(/[^A-Za-z0-9._]/g, "").replace(/\d+$/, "");
  if (base.length < 2) base = `${base}user`.slice(0, 20);
  const candidates = new Set<string>();
  for (let n = 1; n <= 9; n++) candidates.add(withNumber(base, n));
  while (candidates.size < 30) candidates.add(withNumber(base, 10 + Math.floor(Math.random() * 9990)));
  const list = [...candidates];
  const taken = await env.DB.prepare(
    `SELECT lower(username) AS u FROM users WHERE username IN (${list.map(() => "?").join(",")})`,
  ).bind(...list).all<{ u: string }>();
  const takenSet = new Set(taken.results.map((r) => r.u));
  const free = list.filter((c) => !takenSet.has(c.toLowerCase()));
  // Two short ones and one random-looking one read better than three in a row.
  const small = free.filter((c) => /[^\d]\d$/.test(c));
  const big = free.filter((c) => !/[^\d]\d$/.test(c));
  return [...small.slice(0, count - 1), ...big, ...small.slice(count - 1)].slice(0, count);
}

/**
 * A free username made from [source] (an email's first part or a name), for an account
 * that did not pick one: a Google sign-up, or an app from before usernames.
 */
export async function freeUsernameFrom(env: Env, source: string): Promise<string> {
  let base = source.normalize("NFKD").replace(/[^A-Za-z0-9._]/g, "").replace(/^[._]+/, "").slice(0, 26);
  if (base.length < 3) base = `${base}user`;
  if (!(await isTaken(env, base))) return base;
  return (await suggestUsernames(env, base, 1))[0] ?? withNumber(base, Date.now() % 100000);
}
