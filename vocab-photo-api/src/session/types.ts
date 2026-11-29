import type { DialogueView } from "./dialogues";

/**
 * The shape of a published session. Designed source-agnostic
 * (docs/idea-brief.md §7): a word table plus whatever the words came from.
 * A photo is today's source; subtitle text is a plausible next one, added as
 * another `kind` in `SessionSource`, never as a top-level field.
 */

/** One row of the table. Mirrors the app's `WordPair` and `/analyze`'s `VocabularyWord`. */
export interface SessionEntry {
  word: string;
  translation: string;
  /** English explanation (definition-mode, ADR-0004). Absent in documents published before it. */
  definition?: string;
  /** The declared photo this row was recognised from (ADR-0006). Absent for a typed row. */
  sourceId?: string;
}

/** A film word's origin (`rows.origin_json` ← WordOrigin), clone-shared-collection AC-25. */
export interface WordOrigin {
  film: string;
  season: number | null;
  episode: number | null;
  /** `hh:mm:ss`, or "" when the film gave no time. */
  time: string;
}

/**
 * The per-row fields a publish or an append may carry beyond the cells (clone-shared-collection,
 * contracts/openapi.yaml `EntryDetails`). Each is absent when not sent, malformed or over its
 * limit -- never an error, so a long sentence never blocks a publish.
 */
export interface EntryDetails {
  /** The phone's `WordPair.rowId`, kept as the page row id (ADR-0002); absent when bad or repeated. */
  rowId?: string;
  context?: string;
  contextForm?: string;
  contextTranslation?: string;
  origin?: WordOrigin;
}

/** A row as a publish or an append sends it. */
export type PublishEntry = SessionEntry & EntryDetails;

/**
 * A source the app declares in its publish request (ADR-0006). A photo's bytes
 * follow under `id`; a set (import-from-quizlet, ADR-0006) carries its name and
 * plain link and has no bytes. A missing `kind` is a photo (older apps).
 */
export type DeclaredSource =
  | { kind: "photo"; id: string; order: number }
  | { kind: "set"; id: string; order: number; name: string; url: string };

/**
 * What the learner's word detail mode showed when the session was published
 * (ADR-0004). The page and its AnkiDroid file pick their columns from it; a
 * document without it (published before definition-mode) reads as "translation".
 */
export type SessionDetail = "translation" | "definition" | "both";
export const SESSION_DETAILS: readonly SessionDetail[] = ["translation", "definition", "both"];

export function detailOf(doc: { detail?: SessionDetail }): SessionDetail {
  return doc.detail && SESSION_DETAILS.includes(doc.detail) ? doc.detail : "translation";
}

export interface PhotoSource {
  kind: "photo";
  /** Random id; the bytes live in R2 under `sessions/<sessionId>/sources/<id>`. */
  id: string;
  mediaType: string;
  bytes: number;
  addedAt: string;
}

/** A Quizlet set the words were imported from: shown as text and a plain link, no bytes. */
export interface SetSource {
  kind: "set";
  id: string;
  name: string;
  /** The plain link, `https://quizlet.com/<id>/<slug>/` (see `isPlainQuizletSetUrl`). */
  url: string;
}

/** Tagged union -- one member per source kind. */
export type SessionSource = PhotoSource | SetSource;

export interface SessionDocument {
  id: string;
  createdAt: string;
  /** When the session expires (D4: 30 days after creation). Shown on the page. */
  expiresAt: string;
  /** Absent before definition-mode — read it through `detailOf`. */
  detail?: SessionDetail;
  entries: SessionEntry[];
  sources: SessionSource[];
}

/**
 * One row as D1 stores it (good-looking-web, ADR-0004): a stable id, its place
 * in the table, and each cell with the session revision of its last change.
 */
export interface StoredRow {
  id: string;
  position: number;
  /** The photo slot this row was recognised from; null for a typed row. */
  sourceId: string | null;
  word: string;
  wordRev: number;
  translation: string;
  translationRev: number;
  definition: string;
  definitionRev: number;
  /** The example sentence, shown read-only under the word; null when not sent (AC-25). */
  context: string | null;
  /** A film word's origin, shown read-only under the word; null for other rows. */
  origin: WordOrigin | null;
}

/**
 * A source slot (ADR-0006): a photo is declared at publish and "arrived" once
 * its bytes are in R2; a set is arrived from the publish and has no bytes.
 */
export interface StoredSource {
  id: string;
  ord: number;
  kind: "photo" | "set";
  /** A set's name; null for a photo. */
  name: string | null;
  /** A set's plain link; null for a photo. */
  url: string | null;
  mediaType: string | null;
  bytes: number | null;
  status: "pending" | "arrived";
  arrivedRev: number | null;
}

/** A session loaded from D1: its live rows in table order and its photo slots in order. */
export interface StoredSession {
  id: string;
  createdAt: string;
  expiresAt: string;
  /** The session revision: goes up with every write (ADR-0004). */
  rev: number;
  /** The revision of the last republish; 0 when never republished (ADR-0008). */
  replacedRev: number;
  detail: SessionDetail;
  /** The collection's name as the page's title (collections-screen, ADR-0008); null shows "Vocabulary". */
  title: string | null;
  /** The collection's description, shown under the title; null when not sent (AC-25). */
  description: string | null;
  /** The collection's tags, shown read-only (AC-25); null when not sent. */
  tags: { origin: string[]; topic: string[] } | null;
  rows: StoredRow[];
  sources: StoredSource[];
  /** Film dialogues with at least one word still in the table, in phone order (empty without dialogues). */
  dialogues: DialogueView[];
}

/**
 * The document shape the page and the AnkiDroid file are rendered from. Only
 * arrived sources are listed: a pending photo has no bytes to show yet; a set
 * is arrived from the publish.
 */
export function toDocument(session: StoredSession): SessionDocument {
  return {
    id: session.id,
    createdAt: session.createdAt,
    expiresAt: session.expiresAt,
    detail: session.detail,
    entries: session.rows.map((row) => {
      const entry: SessionEntry = { word: row.word, translation: row.translation };
      if (row.definition !== "") entry.definition = row.definition;
      if (row.sourceId !== null) entry.sourceId = row.sourceId;
      return entry;
    }),
    sources: session.sources
      .filter((source) => source.status === "arrived")
      .map((source): SessionSource =>
        source.kind === "set"
          ? { kind: "set", id: source.id, name: source.name ?? "", url: source.url ?? "" }
          : {
              kind: "photo",
              id: source.id,
              mediaType: source.mediaType ?? "application/octet-stream",
              bytes: source.bytes ?? 0,
              addedAt: session.createdAt,
            }
      ),
  };
}

/** D4 -- a published session and its sources live this long, then the store drops them. */
export const SESSION_TTL_SECONDS = 30 * 24 * 60 * 60;

/**
 * Caps on the create payload. A read surface anyone can hit is fed only by a bounded write surface.
 * `MAX_SESSION_JSON_BYTES` is the most cell text a session holds (AC-38); a publish or append body
 * may be larger, up to `MAX_PUBLISH_BODY_BYTES`, so 500 entries with every detail at its limit fit
 * (clone-shared-collection contract, 413).
 */
export const MAX_SESSION_JSON_BYTES = 256 * 1024;
export const MAX_PUBLISH_BODY_BYTES = 1024 * 1024;
export const MAX_ENTRIES = 500;
export const MAX_FIELD_CHARS = 500;

/** Session, row and photo ids: what the routes can address (`/s/<id>/sources/<sourceId>`). */
export const ID_PATTERN = "[A-Za-z0-9-]{1,64}";
const ID_RE = new RegExp(`^${ID_PATTERN}$`);

/**
 * The only link a set source may carry: a plain Quizlet set address,
 * `https://quizlet.com/<digits>/<slug>/` -- no language part, no query, no
 * fragment (AC-13). The Worker never contacts Quizlet; this is a format check.
 */
const QUIZLET_SET_URL_RE = /^https:\/\/quizlet\.com\/\d{1,20}\/[\p{L}\p{N}_%.~-]+\/$/u;

export function isPlainQuizletSetUrl(value: unknown): value is string {
  return typeof value === "string" && value.length <= MAX_FIELD_CHARS && QUIZLET_SET_URL_RE.test(value);
}
export function isId(value: unknown): value is string {
  return typeof value === "string" && ID_RE.test(value);
}

/** The three editable cells of a row; each has a `<field>_rev` column beside it (ADR-0004). */
export type CellField = "word" | "translation" | "definition";
export const CELL_FIELDS: readonly CellField[] = ["word", "translation", "definition"];

export function isCellField(value: unknown): value is CellField {
  return typeof value === "string" && (CELL_FIELDS as readonly string[]).includes(value);
}

/** A revision as a client sends it back: a non-negative integer. */
export function isRev(value: unknown): value is number {
  return typeof value === "number" && Number.isSafeInteger(value) && value >= 0;
}

export type ParsedEntries = { ok: true; entries: PublishEntry[]; keptIndexes: number[] } | { ok: false; error: string };
export type ParsedDetail = { ok: true; detail: SessionDetail } | { ok: false; error: string };
export type ParsedTitle = { ok: true; title: string | null } | { ok: false; error: string; code: "title_invalid" };

export type ParsedDescription =
  | { ok: true; description: string | null }
  | { ok: false; error: string; code: "description_invalid" };
export type ParsedTags = { ok: true; tagsJson: string | null } | { ok: false; error: string; code: "tags_invalid" };

/** A collection description: at most 500 characters (collection_details_sheet.dart). */
export const MAX_DESCRIPTION_CHARS = 500;
/** Typed tags: at most 10 per kind, each 1 to 30 characters (lib/core/services/tag_rules.dart). */
export const MAX_TAGS_PER_KIND = 10;
export const MAX_TAG_CHARS = 30;

/** A collection name: 1 to 60 characters (code points, as the app counts runes), one line. */
export const MAX_TITLE_CHARS = 60;
/** `code` is set when the answer should carry one (`invalid_source`, sad §8). */
export type ParsedSources =
  | { ok: true; sources: DeclaredSource[] }
  | { ok: false; error: string; code?: "invalid_source" };
export type ParsedRepublish =
  | { ok: true; republish: { publishedId: string; editToken: string } | null }
  | { ok: false; error: string };

/**
 * `sources` is optional (older apps, and sessions with no set and "Include
 * photos" off, send none, AC-24, AC-26, AC-12). Each source needs an addressable id and a distinct `order`; a
 * missing `kind` is a photo, a `set` also needs a `name` and a plain Quizlet
 * `url` (else `invalid_source`). The list comes back sorted by `order`, the
 * pager's order. There is no cap on the number: the bound is the 500 entries
 * and the 1 MB body (ADR-0006).
 */
export function parseSources(value: unknown): ParsedSources {
  if (value === undefined || value === null) return { ok: true, sources: [] };
  if (!Array.isArray(value)) {
    return { ok: false, error: "`sources` must be an array of `{id, order}` objects" };
  }
  const sources: DeclaredSource[] = [];
  for (const item of value) {
    if (typeof item !== "object" || item === null) {
      return { ok: false, error: "`sources` must be an array of `{id, order}` objects" };
    }
    const record = item as Record<string, unknown>;
    if (typeof record.id !== "string" || !ID_RE.test(record.id)) {
      return { ok: false, error: "A source `id` must be 1-64 letters, digits or dashes" };
    }
    if (typeof record.order !== "number" || !Number.isInteger(record.order) || record.order < 0) {
      return { ok: false, error: "A source `order` must be a non-negative integer" };
    }
    if (sources.some((s) => s.id === record.id)) {
      return { ok: false, error: "Each source needs a distinct `id`" };
    }
    if (sources.some((s) => s.order === record.order)) {
      return { ok: false, error: "Each source needs a distinct `order`" };
    }
    const kind = record.kind ?? "photo";
    if (kind === "photo") {
      if (record.name !== undefined || record.url !== undefined) {
        return { ok: false, error: "A photo source has no `name` or `url`", code: "invalid_source" };
      }
      sources.push({ kind: "photo", id: record.id, order: record.order });
      continue;
    }
    if (kind !== "set") {
      return { ok: false, error: "A source `kind` must be `photo` or `set`", code: "invalid_source" };
    }
    const name = typeof record.name === "string" ? record.name.trim() : "";
    if (name === "" || name.length > MAX_FIELD_CHARS) {
      return {
        ok: false,
        error: `A set source needs a \`name\` of 1-${MAX_FIELD_CHARS} characters`,
        code: "invalid_source",
      };
    }
    if (!isPlainQuizletSetUrl(record.url)) {
      return {
        ok: false,
        error: "A set source `url` must be a plain Quizlet set link, https://quizlet.com/<id>/<name>/",
        code: "invalid_source",
      };
    }
    sources.push({ kind: "set", id: record.id, order: record.order, name, url: record.url });
  }
  return { ok: true, sources: sources.sort((a, b) => a.order - b.order) };
}

/**
 * `publishedId` + `editToken` ask to overwrite an earlier link (ADR-0008). Both
 * are optional; when either is missing the publish is a first publish. Whether
 * they match a live session is the store's call, not the parser's.
 */
export function parseRepublish(body: Record<string, unknown>): ParsedRepublish {
  const { publishedId, editToken } = body;
  if (publishedId !== undefined && publishedId !== null && typeof publishedId !== "string") {
    return { ok: false, error: "`publishedId` must be a string" };
  }
  if (editToken !== undefined && editToken !== null && typeof editToken !== "string") {
    return { ok: false, error: "`editToken` must be a string" };
  }
  if (typeof publishedId !== "string" || typeof editToken !== "string") return { ok: true, republish: null };
  return { ok: true, republish: { publishedId, editToken } };
}

/** `detail` is optional on the request (older apps never send it); anything else must be a known mode. */
export function parseDetail(value: unknown): ParsedDetail {
  if (value === undefined) return { ok: true, detail: "translation" };
  if (typeof value === "string" && (SESSION_DETAILS as readonly string[]).includes(value)) {
    return { ok: true, detail: value as SessionDetail };
  }
  return { ok: false, error: "`detail` must be one of: translation, definition, both" };
}

/**
 * `title` is optional (older apps never send it; absent stores NULL). A string must be 1 to
 * 60 characters, not only spaces, with no line break; it is kept as typed, untrimmed
 * (collections-screen contract, AC-02). The app checks the same rule before sending.
 */
export function parseTitle(value: unknown): ParsedTitle {
  if (value === undefined) return { ok: true, title: null };
  if (typeof value === "string") {
    const chars = [...value].length;
    if (chars >= 1 && chars <= MAX_TITLE_CHARS && value.trim() !== "" && !/[\r\n]/.test(value)) {
      return { ok: true, title: value };
    }
  }
  return { ok: false, error: `\`title\` must be 1 to ${MAX_TITLE_CHARS} characters on one line`, code: "title_invalid" };
}

/**
 * `description` is optional (absent, null or "" stores NULL). Over 500 characters refuses the
 * publish, as `title` does: the app checks the same rule before sending.
 */
export function parseDescription(value: unknown): ParsedDescription {
  if (value === undefined || value === null || value === "") return { ok: true, description: null };
  if (typeof value === "string" && [...value].length <= MAX_DESCRIPTION_CHARS) return { ok: true, description: value };
  return {
    ok: false,
    error: `\`description\` must be at most ${MAX_DESCRIPTION_CHARS} characters`,
    code: "description_invalid",
  };
}

/**
 * `tags` is optional (absent or null stores NULL); when sent it is `{origin: [..], topic: [..]}`
 * with at most 10 tags of 1 to 30 characters per kind and nothing else. Stored as that JSON.
 */
export function parseTags(value: unknown): ParsedTags {
  if (value === undefined || value === null) return { ok: true, tagsJson: null };
  const invalid: ParsedTags = {
    ok: false,
    error: `\`tags\` must hold at most ${MAX_TAGS_PER_KIND} origin and ${MAX_TAGS_PER_KIND} topic tags of 1 to ${MAX_TAG_CHARS} characters`,
    code: "tags_invalid",
  };
  if (typeof value !== "object" || Array.isArray(value)) return invalid;
  const record = value as Record<string, unknown>;
  if (Object.keys(record).some((key) => key !== "origin" && key !== "topic")) return invalid;
  const kind = (list: unknown): list is string[] =>
    Array.isArray(list) &&
    list.length <= MAX_TAGS_PER_KIND &&
    list.every((tag) => typeof tag === "string" && tag.length >= 1 && [...tag].length <= MAX_TAG_CHARS);
  if (!kind(record.origin) || !kind(record.topic)) return invalid;
  return { ok: true, tagsJson: JSON.stringify({ origin: record.origin, topic: record.topic }) };
}

/** A detail text: kept when it is a non-empty string within `MAX_FIELD_CHARS`, else dropped. */
function detailText(value: unknown): string | undefined {
  return typeof value === "string" && value !== "" && value.length <= MAX_FIELD_CHARS ? value : undefined;
}

const ORIGIN_KEYS = new Set(["film", "season", "episode", "time"]);
const ORIGIN_TIME_RE = /^$|^[0-9]{1,2}:[0-9]{2}:[0-9]{2}$/;

/** A film origin as the contract's `WordOrigin`; anything malformed or over-long drops the whole origin. */
function parseOrigin(value: unknown): WordOrigin | undefined {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return undefined;
  const record = value as Record<string, unknown>;
  if (Object.keys(record).some((key) => !ORIGIN_KEYS.has(key))) return undefined;
  const film = detailText(record.film);
  const counter = (n: unknown, max: number): number | null | undefined =>
    n === undefined || n === null ? null : Number.isInteger(n) && (n as number) >= 0 && (n as number) <= max ? (n as number) : undefined;
  const season = counter(record.season, 999);
  const episode = counter(record.episode, 9999);
  const time = record.time ?? "";
  if (film === undefined || season === undefined || episode === undefined) return undefined;
  if (typeof time !== "string" || !ORIGIN_TIME_RE.test(time)) return undefined;
  return { film, season, episode, time };
}

/**
 * Reads an entry's `EntryDetails` (clone-shared-collection). Never refuses: a `rowId` that is not
 * an id or that `usedRowIds` already holds is dropped (the store then gives a random id), and so is
 * any value over its limit.
 */
function parseEntryDetails(record: Record<string, unknown>, usedRowIds: Set<string>): EntryDetails {
  const details: EntryDetails = {};
  if (isId(record.rowId) && !usedRowIds.has(record.rowId)) {
    usedRowIds.add(record.rowId);
    details.rowId = record.rowId;
  }
  const context = detailText(record.context);
  if (context !== undefined) details.context = context;
  const contextForm = detailText(record.contextForm);
  if (contextForm !== undefined) details.contextForm = contextForm;
  const contextTranslation = detailText(record.contextTranslation);
  if (contextTranslation !== undefined) details.contextTranslation = contextTranslation;
  const origin = parseOrigin(record.origin);
  if (origin !== undefined) details.origin = origin;
  return details;
}

/**
 * Validates the `entries` list of a create request. Blank rows (both fields
 * empty after trimming) are dropped rather than rejected -- the app keeps a
 * trailing empty row by design and must not be able to leak it onto the page.
 * A row's `sourceId`, when present, must name one of `declaredSourceIds`.
 * `keptIndexes` are the kept entries' positions in the list as sent (dialogues refer to those).
 */
export function parseEntries(value: unknown, declaredSourceIds: ReadonlySet<string> = new Set()): ParsedEntries {
  if (!Array.isArray(value)) {
    return { ok: false, error: "Body must be a JSON object with an `entries` array" };
  }
  if (value.length > MAX_ENTRIES) {
    return { ok: false, error: `At most ${MAX_ENTRIES} entries per session` };
  }
  const entries: PublishEntry[] = [];
  const keptIndexes: number[] = [];
  const usedRowIds = new Set<string>();
  for (const [index, item] of value.entries()) {
    if (typeof item !== "object" || item === null) {
      return { ok: false, error: "Each entry must be an object with `word` and `translation` strings" };
    }
    const record = item as Record<string, unknown>;
    if (typeof record.word !== "string" || typeof record.translation !== "string") {
      return { ok: false, error: "Each entry must be an object with `word` and `translation` strings" };
    }
    if (record.definition !== undefined && typeof record.definition !== "string") {
      return { ok: false, error: "An entry's `definition` must be a string" };
    }
    const sourceId = record.sourceId ?? undefined;
    if (sourceId !== undefined && (typeof sourceId !== "string" || !declaredSourceIds.has(sourceId))) {
      return { ok: false, error: "An entry's `sourceId` must name a declared source" };
    }
    const word = record.word.trim();
    const translation = record.translation.trim();
    const definition = typeof record.definition === "string" ? record.definition.trim() : "";
    if (word.length > MAX_FIELD_CHARS || translation.length > MAX_FIELD_CHARS) {
      return { ok: false, error: `A field may hold at most ${MAX_FIELD_CHARS} characters` };
    }
    if (definition.length > MAX_FIELD_CHARS) {
      // Names the word so the learner knows which definition to shorten (spec AC-19).
      return { ok: false, error: `The definition of "${word}" is too long (at most ${MAX_FIELD_CHARS} characters)` };
    }
    // Blank only when all three are empty: a definition-only row is real content.
    if (word === "" && translation === "" && definition === "") continue;
    const entry: PublishEntry = { word, translation };
    if (definition !== "") entry.definition = definition;
    if (sourceId !== undefined) entry.sourceId = sourceId;
    entries.push({ ...entry, ...parseEntryDetails(record, usedRowIds) });
    keptIndexes.push(index);
  }
  if (entries.length === 0) {
    return { ok: false, error: "The word list is empty" };
  }
  return { ok: true, entries, keptIndexes };
}
