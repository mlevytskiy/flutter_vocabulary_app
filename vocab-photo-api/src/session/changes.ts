import type { Env } from "../env";
import { jsonResponse } from "../http";
import type { RouteContext, RouteDefinition } from "../routing";
import { presentDialogue } from "./dialogues";
import { isLiveSession } from "./store";
import { CELL_FIELDS, ID_PATTERN, type CellField } from "./types";

/**
 * The change feed the shared page polls (ADR-0005): everything of a session
 * whose revision is above the page's cursor, read in one D1 batch so the
 * answer is one consistent snapshot. Public and not rate-limited -- polling is
 * a read (sad §8, AC-35).
 *
 * A row whose three cells are all above the cursor goes out whole (`rows`):
 * every add stamps all three with its revision, so this covers each row added
 * after the cursor, even one edited since; an old row whose three cells were
 * all edited is sent whole too, which the page applies the same way. Any other
 * live row sends only its changed cells (`cells`); a deleted one sends a
 * tombstone (`deleted`) -- writes to a deleted row are refused, so a tombstone
 * has no later cell changes. `sources` are photo slots whose bytes arrived.
 *
 * Film dialogues (get-words-from-subtitles-improvment, AC-20/AC-21): a dialogue
 * is sent whole, in its current state, when it was added after the cursor, its
 * scene picture arrived after it, or any row linked to it changed after it.
 * Its words are the linked rows still alive whose word still appears in a line
 * (the AC-05 rule), each with its bold places per line. A changed dialogue left
 * with no words goes out as `removedDialogues`. The keys `dialogues` and
 * `removedDialogues` are present only when non-empty, so an answer without
 * dialogue changes is exactly what it was before.
 *
 * Without `since` the same route is the full read of the page (clone-shared-collection
 * ADR-0003), see `handleFullRead`.
 */

interface ChangedRow {
  id: string;
  position: number;
  source_id: string | null;
  word: string;
  word_rev: number;
  translation: string;
  translation_rev: number;
  definition: string;
  definition_rev: number;
  deleted_at_rev: number | null;
}

interface ArrivedSource {
  id: string;
  ord: number;
  media_type: string;
  arrived_rev: number;
}

interface ChangedDialogue {
  id: string;
  position: number;
  lines_json: string;
  picture_arrived_rev: number | null;
  picture_media_type: string | null;
}

interface DialogueWordRow {
  dialogue_id: string;
  row_id: string;
  word: string;
  translation: string;
  definition: string;
}

interface SessionRevs {
  rev: number;
  replaced_rev: number;
  expires_at: string;
}

const SINCE_RE = /^(0|[1-9][0-9]{0,15})$/;

// A dialogue the cursor has not seen: new, its picture arrived, or a linked row changed. The row
// test is the expression of rows_changed_idx, as above.
const DIALOGUE_CHANGED = `d.session_id = ?1 AND (
  d.added_rev > ?2
  OR coalesce(d.picture_arrived_rev, 0) > ?2
  OR EXISTS (
    SELECT 1 FROM dialogue_words dw JOIN rows r ON r.session_id = dw.session_id AND r.id = dw.row_id
    WHERE dw.session_id = d.session_id AND dw.dialogue_id = d.id
      AND max(r.word_rev, r.translation_rev, r.definition_rev, coalesce(r.deleted_at_rev, 0)) > ?2
  )
)`;

function readFeed(env: Env, sessionId: string, since: number) {
  return env.DB.batch([
    env.DB.prepare(`SELECT rev, replaced_rev, expires_at FROM sessions WHERE id = ?1`).bind(sessionId),
    // The exact expression of rows_changed_idx, so the read uses the index.
    env.DB.prepare(
      `SELECT id, position, source_id, word, word_rev, translation, translation_rev,
              definition, definition_rev, deleted_at_rev
       FROM rows
       WHERE session_id = ?1
         AND max(word_rev, translation_rev, definition_rev, coalesce(deleted_at_rev, 0)) > ?2
       ORDER BY position`
    ).bind(sessionId, since),
    env.DB.prepare(
      `SELECT id, ord, media_type, arrived_rev FROM sources
       WHERE session_id = ?1 AND kind = 'photo' AND status = 'arrived' AND arrived_rev > ?2
       ORDER BY ord`
    ).bind(sessionId, since),
    env.DB.prepare(
      `SELECT d.id, d.position, d.lines_json, d.picture_arrived_rev, d.picture_media_type
       FROM dialogues d WHERE ${DIALOGUE_CHANGED} ORDER BY d.position`
    ).bind(sessionId, since),
    // The words of those dialogues: linked rows still alive, read in the same batch as the rows.
    env.DB.prepare(
      `SELECT dw.dialogue_id, r.id AS row_id, r.word, r.translation, r.definition
       FROM dialogue_words dw
       JOIN dialogues d ON d.session_id = dw.session_id AND d.id = dw.dialogue_id
       JOIN rows r ON r.session_id = dw.session_id AND r.id = dw.row_id
       WHERE ${DIALOGUE_CHANGED} AND r.deleted_at_rev IS NULL
       ORDER BY r.position`
    ).bind(sessionId, since),
  ]);
}

/**
 * Each changed dialogue as its current state, or its id when no linked word is left (AC-11, AC-26):
 * a word stays only where it still appears in some line, with its places per line.
 */
function* dialogueChanges(changed: ChangedDialogue[], wordsByDialogue: Map<string, DialogueWordRow[]>) {
  for (const dialogue of changed) {
    yield (
      presentDialogue(
        {
          id: dialogue.id,
          position: dialogue.position,
          lines: JSON.parse(dialogue.lines_json) as string[],
          pictureArrivedRev: dialogue.picture_arrived_rev,
          pictureMediaType: dialogue.picture_media_type,
        },
        wordsByDialogue.get(dialogue.id) ?? []
      ) ?? dialogue.id
    );
  }
}

const gone = () => jsonResponse({ error: "This word list is gone.", code: "gone" }, 404);

interface FullSession {
  rev: number;
  expires_at: string;
  title: string | null;
  description: string | null;
  tags_json: string | null;
  detail: string;
}

interface FullRowRecord {
  id: string;
  position: number;
  source_id: string | null;
  word: string;
  translation: string;
  definition: string;
  context: string | null;
  context_form: string | null;
  context_translation: string | null;
  origin_json: string | null;
}

interface FullSourceRecord {
  id: string;
  ord: number;
  kind: "photo" | "set";
  name: string | null;
  url: string | null;
  media_type: string | null;
  status: "pending" | "arrived";
}

function readFullPage(env: Env, sessionId: string) {
  return env.DB.batch([
    env.DB.prepare(
      `SELECT rev, expires_at, title, description, tags_json, detail FROM sessions WHERE id = ?1`
    ).bind(sessionId),
    env.DB.prepare(
      `SELECT id, position, source_id, word, translation, definition,
              context, context_form, context_translation, origin_json
       FROM rows WHERE session_id = ?1 AND deleted_at_rev IS NULL ORDER BY position`
    ).bind(sessionId),
    env.DB.prepare(
      `SELECT id, ord, kind, name, url, media_type, status FROM sources WHERE session_id = ?1 ORDER BY ord`
    ).bind(sessionId),
    env.DB.prepare(
      `SELECT id, position, lines_json, picture_arrived_rev, picture_media_type
       FROM dialogues WHERE session_id = ?1 ORDER BY position`
    ).bind(sessionId),
    env.DB.prepare(
      `SELECT dw.dialogue_id, r.id AS row_id, r.word, r.translation, r.definition
       FROM dialogue_words dw JOIN rows r ON r.session_id = dw.session_id AND r.id = dw.row_id
       WHERE dw.session_id = ?1 AND r.deleted_at_rev IS NULL ORDER BY r.position`
    ).bind(sessionId),
  ]);
}

function groupWords(words: DialogueWordRow[]): Map<string, DialogueWordRow[]> {
  const byDialogue = new Map<string, DialogueWordRow[]>();
  for (const word of words) {
    const list = byDialogue.get(word.dialogue_id) ?? [];
    list.push(word);
    byDialogue.set(word.dialogue_id, list);
  }
  return byDialogue;
}

/**
 * The full read (clone-shared-collection ADR-0003, contract `FullPage`): the whole live page in
 * one D1 batch -- title, description, tags, detail, the live rows in page order (a row whose word
 * was emptied included, as the page shows it) with their sentence and film origin, every source
 * slot (sets always arrived; a photo says whether its bytes arrived) and the live dialogues.
 * Every new field is null on a page published before that feature.
 */
async function handleFullRead(env: Env, sessionId: string): Promise<Response> {
  let [sessionRead, rowsRead, sourcesRead, dialoguesRead, dialogueWordsRead] = await readFullPage(env, sessionId);
  let session = (sessionRead.results as FullSession[])[0];
  if (!session) {
    // A link still only in KV: loading it imports it into D1 (T4).
    if (!(await isLiveSession(env, sessionId))) return gone();
    [sessionRead, rowsRead, sourcesRead, dialoguesRead, dialogueWordsRead] = await readFullPage(env, sessionId);
    session = (sessionRead.results as FullSession[])[0];
    if (!session) return gone();
  }
  if (Date.parse(session.expires_at) <= Date.now()) return gone();

  const rows = (rowsRead.results as FullRowRecord[]).map((row) => ({
    rowId: row.id,
    position: row.position,
    sourceId: row.source_id,
    word: row.word,
    translation: row.translation,
    definition: row.definition,
    context: row.context,
    contextForm: row.context_form,
    contextTranslation: row.context_translation,
    origin: row.origin_json === null ? null : (JSON.parse(row.origin_json) as unknown),
  }));
  const sources = (sourcesRead.results as FullSourceRecord[]).map((source) =>
    source.kind === "set"
      ? { id: source.id, ord: source.ord, kind: source.kind, arrived: true, name: source.name ?? "", url: source.url ?? "" }
      : source.status === "arrived"
        ? { id: source.id, ord: source.ord, kind: source.kind, arrived: true, mediaType: source.media_type ?? "" }
        : { id: source.id, ord: source.ord, kind: source.kind, arrived: false }
  );
  const wordsByDialogue = groupWords(dialogueWordsRead.results as DialogueWordRow[]);
  const dialogues = [...dialogueChanges(dialoguesRead.results as ChangedDialogue[], wordsByDialogue)].filter(
    (dialogue) => typeof dialogue !== "string"
  );
  return jsonResponse({
    full: true,
    rev: session.rev,
    title: session.title,
    description: session.description,
    tags: session.tags_json === null ? null : (JSON.parse(session.tags_json) as unknown),
    detail: session.detail,
    rows,
    sources,
    dialogues,
  });
}

async function handleChanges({ url, env, params }: RouteContext): Promise<Response> {
  // No cursor at all is the full read; a cursor that is not a revision stays a 400.
  if (!url.searchParams.has("since")) return handleFullRead(env, params.id);
  const sinceParam = url.searchParams.get("since") ?? "";
  if (!SINCE_RE.test(sinceParam) || !Number.isSafeInteger(Number(sinceParam))) {
    return jsonResponse({ error: "since must be a revision (a whole number from 0).", code: "bad_request" }, 400);
  }
  const since = Number(sinceParam);

  let [sessionRead, rowsRead, sourcesRead, dialoguesRead, dialogueWordsRead] = await readFeed(env, params.id, since);
  let session = (sessionRead.results as SessionRevs[])[0];
  if (!session) {
    // A link still only in KV: loading it imports it into D1 (T4).
    if (!(await isLiveSession(env, params.id))) return gone();
    [sessionRead, rowsRead, sourcesRead, dialoguesRead, dialogueWordsRead] = await readFeed(env, params.id, since);
    session = (sessionRead.results as SessionRevs[])[0];
    if (!session) return gone();
  }
  if (Date.parse(session.expires_at) <= Date.now()) return gone();

  // A cursor from before a republish, or one this list never reached, is from
  // another version of the list: the page reloads it whole (ADR-0008).
  if (since < session.replaced_rev || since > session.rev) {
    return jsonResponse({ rev: session.rev, reload: true });
  }

  const cells: { rowId: string; field: CellField; value: string; rev: number }[] = [];
  const rows: unknown[] = [];
  const deleted: { rowId: string; rev: number }[] = [];
  for (const row of rowsRead.results as ChangedRow[]) {
    if (row.deleted_at_rev !== null) {
      deleted.push({ rowId: row.id, rev: row.deleted_at_rev });
    } else if (Math.min(row.word_rev, row.translation_rev, row.definition_rev) > since) {
      rows.push({
        rowId: row.id,
        position: row.position,
        sourceId: row.source_id,
        word: row.word,
        translation: row.translation,
        definition: row.definition,
        revs: { word: row.word_rev, translation: row.translation_rev, definition: row.definition_rev },
      });
    } else {
      for (const field of CELL_FIELDS) {
        const rev = row[`${field}_rev`];
        if (rev > since) cells.push({ rowId: row.id, field, value: row[field], rev });
      }
    }
  }
  const sources = (sourcesRead.results as ArrivedSource[]).map((source) => ({
    id: source.id,
    ord: source.ord,
    mediaType: source.media_type,
    rev: source.arrived_rev,
  }));
  const wordsByDialogue = groupWords(dialogueWordsRead.results as DialogueWordRow[]);
  const dialogues: unknown[] = [];
  const removedDialogues: string[] = [];
  for (const dialogue of dialogueChanges(dialoguesRead.results as ChangedDialogue[], wordsByDialogue)) {
    if (typeof dialogue === "string") removedDialogues.push(dialogue);
    else dialogues.push(dialogue);
  }
  return jsonResponse({
    rev: session.rev,
    cells,
    rows,
    deleted,
    sources,
    ...(dialogues.length > 0 ? { dialogues } : {}),
    ...(removedDialogues.length > 0 ? { removedDialogues } : {}),
  });
}

export const changesRoutes: RouteDefinition[] = [
  {
    method: "GET",
    pattern: new RegExp(`^/s/(?<id>${ID_PATTERN})/changes$`),
    public: true,
    handler: handleChanges,
  },
];
