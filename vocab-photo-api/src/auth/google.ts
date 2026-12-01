// Checks a Google ID token from the app (account-login) with Google's tokeninfo
// endpoint: Google checks the signature and expiry; the audience (GOOGLE_CLIENT_IDS),
// issuer and verified email are checked here. The tests point GOOGLE_TOKENINFO_URL at a stub.

import type { Env } from "../env";

export interface GoogleIdentity {
  sub: string;
  email: string;
  name: string;
}

const ISSUERS = new Set(["accounts.google.com", "https://accounts.google.com"]);

/** The identity, or null when the token is not a valid Google ID token for this app. */
export async function verifyGoogleIdToken(env: Env, idToken: string): Promise<GoogleIdentity | null> {
  const audiences = (env.GOOGLE_CLIENT_IDS ?? "").split(",").map((s) => s.trim()).filter(Boolean);
  if (audiences.length === 0) return null;
  const base = env.GOOGLE_TOKENINFO_URL ?? "https://oauth2.googleapis.com/tokeninfo";
  let info: Record<string, unknown>;
  try {
    const res = await fetch(`${base}?id_token=${encodeURIComponent(idToken)}`, { signal: AbortSignal.timeout(10_000) });
    if (!res.ok) return null;
    info = (await res.json()) as Record<string, unknown>;
  } catch {
    return null;
  }
  const { aud, iss, sub, email, exp } = info;
  const verified = info.email_verified === true || info.email_verified === "true";
  if (typeof aud !== "string" || !audiences.includes(aud)) return null;
  if (typeof iss !== "string" || !ISSUERS.has(iss)) return null;
  if (Number(exp) * 1000 < Date.now()) return null;
  if (typeof sub !== "string" || !sub || typeof email !== "string" || !email || !verified) return null;
  const name = typeof info.name === "string" && info.name.trim() ? info.name.trim() : email.split("@")[0];
  return { sub, email: email.toLowerCase(), name: [...name].slice(0, 60).join("") };
}
