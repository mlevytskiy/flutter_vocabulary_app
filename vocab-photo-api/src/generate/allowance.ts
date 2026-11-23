import type { Env } from "../env";
import { hashAddress, windowStart } from "../subtitles/allowance.ts";

/**
 * The AI word-list allowance (words-from-ai, spec §1, migration 0012): a copy of the PDF import
 * allowance (src/pdf/allowance.ts) on its own tables, so generating words never uses up PDF
 * imports. Every Generate takes one unit from its address's fixed 10-minute window and one from
 * the UTC day's total across all addresses, or neither, before the AI call; a unit is not given
 * back when the AI call fails or the learner cancels (AC-05). The address is stored only as its
 * SHA-256.
 */
export const GENERATE_WINDOW_LIMIT = 10;
export const GENERATE_DAY_LIMIT = 20;

export type GenerateTake = { outcome: "taken" } | { outcome: "refused"; reason: "window" | "day" };

/**
 * Takes one import from both counters, or neither, in one D1 batch (one transaction), as
 * `takePdfImport` does: the day total is raised only while it and the address window are
 * below their limits, and the window only if that raise happened (`changes()` is the row count
 * of the batch's previous statement).
 */
export async function takeGenerateImport(env: Pick<Env, "DB">, address: string, now = new Date()): Promise<GenerateTake> {
  const ipHash = await hashAddress(address);
  const window = windowStart(now);
  // A window never spans two days, so its first ten characters are its UTC day.
  const day = window.slice(0, 10);
  const [, , , taken, counts] = await env.DB.batch([
    env.DB.prepare(`INSERT OR IGNORE INTO all_ai_word_imports (utc_day, used) VALUES (?1, 0)`).bind(day),
    env.DB.prepare(`INSERT OR IGNORE INTO ai_word_imports (ip_hash, window_start, used) VALUES (?1, ?2, 0)`).bind(ipHash, window),
    env.DB.prepare(
      `UPDATE all_ai_word_imports SET used = used + 1
       WHERE utc_day = ?3 AND used < ${GENERATE_DAY_LIMIT}
         AND (SELECT used FROM ai_word_imports WHERE ip_hash = ?1 AND window_start = ?2) < ${GENERATE_WINDOW_LIMIT}`
    ).bind(ipHash, window, day),
    env.DB.prepare(`UPDATE ai_word_imports SET used = used + 1 WHERE ip_hash = ?1 AND window_start = ?2 AND changes() = 1`).bind(
      ipHash,
      window
    ),
    env.DB.prepare(`SELECT used FROM ai_word_imports WHERE ip_hash = ?1 AND window_start = ?2`).bind(ipHash, window),
  ]);
  if (taken.meta.changes === 1) return { outcome: "taken" };
  const windowUsed = (counts.results as { used: number }[])[0].used;
  return { outcome: "refused", reason: windowUsed >= GENERATE_WINDOW_LIMIT ? "window" : "day" };
}

/**
 * The daily clean-up's AI word-list part: deletes every address window that started before the current
 * one, so a hashed address never lives a day. The day totals hold no address and stay.
 */
export async function deleteOldGenerateWindows(env: Pick<Env, "DB">, now = new Date()): Promise<number> {
  const result = await env.DB.prepare(`DELETE FROM ai_word_imports WHERE window_start < ?1`).bind(windowStart(now)).run();
  return result.meta.changes;
}
