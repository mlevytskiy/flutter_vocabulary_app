import { MAX_RAW_BYTES, htmlResponse, isAllowedMediaType, jsonResponse } from "../http";
import type { RouteContext, RouteDefinition } from "../routing";
import { logEvent } from "../log";
import { ankiFileName, renderAnkiFileFor } from "./anki";
import { pageAssets, pageHeaders } from "./assets";
import { MAX_DIALOGUES_PER_IMPORT, parseDialogues } from "./dialogues";
import { badRequest, gone, listFull, pageError } from "./edit";
import { renderNotFoundPage, renderSessionPage } from "./page";
import {
  appendToSession,
  createSession,
  getDialoguePictureObject,
  getSourceObject,
  hasSourceStorage,
  loadSession,
  republishSession,
  storeDeclaredPhoto,
  storeDialoguePicture,
} from "./store";
import {
  ID_PATTERN,
  MAX_PUBLISH_BODY_BYTES,
  isId,
  parseDescription,
  parseDetail,
  parseEntries,
  parseRepublish,
  parseSources,
  parseTags,
  parseTitle,
  toDocument,
} from "./types";

/** The "this word list is gone" page, the same for an unknown and an expired id (AC-32). */
async function gonePage(): Promise<Response> {
  return htmlResponse(renderNotFoundPage(), 404, await pageHeaders());
}

function publicUrl(url: URL, sessionId: string): string {
  return `${url.origin}/s/${sessionId}`;
}

/**
 * POST /sessions -- secret-gated.
 * `{ detail?, title?, description?, tags?: {origin, topic},
 *    entries: [{word, translation, definition?, sourceId?, rowId?, context?, contextForm?, contextTranslation?, origin?}], sources?: [{id, order, kind?, name?, url?}],
 *    dialogues?: [{id, lines, entries: positions in `entries`, importId?, picture?: {mediaType}}],
 *    publishedId?, editToken? }` -> `{ id, url, expiresAt, editToken }`.
 * With a `publishedId` and the `editToken` it was published with, the same
 * link is overwritten (ADR-0008); an expired id or a wrong token publishes a
 * new link instead, so the app always gets a working one back.
 */
async function handleCreateSession({ request, env, url }: RouteContext): Promise<Response> {
  const declared = Number(request.headers.get("content-length") ?? "0");
  if (declared > MAX_PUBLISH_BODY_BYTES) {
    return jsonResponse({ error: "Payload is too large" }, 413);
  }
  const text = await request.text();
  if (text.length > MAX_PUBLISH_BODY_BYTES) {
    return jsonResponse({ error: "Payload is too large" }, 413);
  }

  let body: unknown;
  try {
    body = JSON.parse(text);
  } catch {
    return jsonResponse({ error: "Body must be JSON" }, 400);
  }
  if (typeof body !== "object" || body === null) {
    return jsonResponse({ error: "Body must be a JSON object with an `entries` array" }, 400);
  }
  const record = body as Record<string, unknown>;
  const sources = parseSources(record.sources);
  if (!sources.ok) {
    return jsonResponse(sources.code ? { error: sources.error, code: sources.code } : { error: sources.error }, 400);
  }
  const parsed = parseEntries(record.entries, new Set(sources.sources.map((source) => source.id)));
  if (!parsed.ok) {
    return jsonResponse({ error: parsed.error }, 400);
  }
  const dialogues = parseDialogues(record.dialogues, parsed.keptIndexes);
  if (!dialogues.ok) {
    return jsonResponse({ error: dialogues.error }, 400);
  }
  const detail = parseDetail(record.detail);
  if (!detail.ok) {
    return jsonResponse({ error: detail.error }, 400);
  }
  const republish = parseRepublish(record);
  if (!republish.ok) {
    return jsonResponse({ error: republish.error }, 400);
  }
  const title = parseTitle(record.title);
  if (!title.ok) {
    return jsonResponse({ error: title.error, code: title.code }, 400);
  }
  const description = parseDescription(record.description);
  if (!description.ok) {
    return jsonResponse({ error: description.error, code: description.code }, 400);
  }
  const tags = parseTags(record.tags);
  if (!tags.ok) {
    return jsonResponse({ error: tags.error, code: tags.code }, 400);
  }

  const input = {
    entries: parsed.entries,
    entryIndexes: parsed.keptIndexes,
    sources: sources.sources,
    detail: detail.detail,
    dialogues: dialogues.dialogues,
    title: title.title,
    description: description.description,
    tagsJson: tags.tagsJson,
  };
  const republished =
    republish.republish &&
    (await republishSession(env, republish.republish.publishedId, republish.republish.editToken, input));
  const { session, editToken } = republished || (await createSession(env, input));
  // Whether a title came, never the title itself (sad §8, Logging).
  logEvent(republished ? "session republished" : "session published", { session: session.id, title: title.title !== null });
  return jsonResponse({ id: session.id, url: publicUrl(url, session.id), expiresAt: session.expiresAt, editToken });
}

/**
 * POST /sessions/:id/sources/:sourceId -- secret-gated. Raw image bytes, like
 * /analyze, for a photo the publish declared (ADR-0006). A repeat after the
 * bytes arrived answers the same and changes nothing, so the app may retry.
 */
async function handleUploadSource({ request, env, url, params }: RouteContext): Promise<Response> {
  if (!hasSourceStorage(env)) {
    return jsonResponse({ error: "Source storage is not configured on this Worker (enable R2, see README)" }, 503);
  }
  const mediaType = request.headers.get("content-type");
  if (!isAllowedMediaType(mediaType)) {
    return jsonResponse({ error: "Content-Type header must be one of: image/jpeg, image/png, image/webp" }, 400);
  }
  const session = await loadSession(env, params.id);
  if (!session) {
    return jsonResponse({ error: "Session not found" }, 404);
  }
  if (!session.sources.some((source) => source.id === params.sourceId && source.kind === "photo")) {
    return jsonResponse({ error: "This session declared no source with that id" }, 404);
  }

  const bytes = await request.arrayBuffer();
  if (bytes.byteLength === 0) {
    return jsonResponse({ error: "Request body must contain image bytes" }, 400);
  }
  if (bytes.byteLength > MAX_RAW_BYTES) {
    return jsonResponse({ error: "Image is too large" }, 413);
  }

  const outcome = await storeDeclaredPhoto(env, session, params.sourceId, bytes, mediaType);
  if (outcome === "not_declared") {
    return jsonResponse({ error: "This session declared no source with that id" }, 404);
  }
  return jsonResponse({
    sourceId: params.sourceId,
    url: `${publicUrl(url, session.id)}/sources/${params.sourceId}`,
    pageUrl: publicUrl(url, session.id),
  });
}

/** What a write that needs the session's edit token answers when it is missing or wrong. */
function forbidden(): Response {
  return pageError(403, "forbidden", "The edit token is missing or wrong.");
}

/**
 * POST /sessions/:id/dialogues -- secret-gated, and `x-edit-token` must be the
 * token the session was published with. `{ importId, entries: [{word, translation,
 * definition?}], dialogues: [{id, lines, entries: positions in `entries`, picture?}] }`
 * -> `{ importId, rev, url }`. Adds the rows after the existing rows and the
 * dialogues after the existing dialogues at one new revision (ADR-0005); an
 * import already added -- by id, or because a republish carried its dialogues --
 * adds nothing and answers the same, so the app may retry. An unknown or
 * expired session is `gone`, a wrong token is refused.
 */
async function handleAppendDialogues({ request, env, url, params }: RouteContext): Promise<Response> {
  const text = await request.text();
  if (text.length > MAX_PUBLISH_BODY_BYTES) {
    return pageError(413, "bad_request", "Payload is too large");
  }
  let body: unknown;
  try {
    body = JSON.parse(text);
  } catch {
    return badRequest("Body must be JSON");
  }
  if (typeof body !== "object" || body === null || Array.isArray(body)) {
    return badRequest("Body must be a JSON object with `importId` and `entries`");
  }
  const record = body as Record<string, unknown>;
  if (!isId(record.importId)) return badRequest("`importId` must be 1-64 letters, digits or dashes");
  const importId = record.importId;
  const parsed = parseEntries(record.entries);
  if (!parsed.ok) return badRequest(parsed.error);
  // Every dialogue of the body belongs to this import, so the per-import cap counts them together.
  const declared = record.dialogues ?? [];
  if (!Array.isArray(declared)) return badRequest("`dialogues` must be an array");
  const dialogues = parseDialogues(
    declared.map((item) => (typeof item === "object" && item !== null ? { ...item, importId } : item)),
    parsed.keptIndexes
  );
  if (!dialogues.ok) return badRequest(dialogues.error);
  if (dialogues.dialogues.length > MAX_DIALOGUES_PER_IMPORT) {
    return badRequest(`At most ${MAX_DIALOGUES_PER_IMPORT} dialogues per import`);
  }

  const result = await appendToSession(env, params.id, request.headers.get("x-edit-token"), {
    importId,
    entries: parsed.entries,
    entryIndexes: parsed.keptIndexes,
    dialogues: dialogues.dialogues,
  });
  switch (result.outcome) {
    case "gone":
      return gone();
    case "forbidden":
      return forbidden();
    case "list_full":
      return listFull();
    default:
      return jsonResponse({ importId, rev: result.rev, url: publicUrl(url, params.id) });
  }
}

/**
 * POST /sessions/:id/dialogues/:dialogueId/picture -- secret-gated, with the
 * session's `x-edit-token`. Raw image bytes of the dialogue's scene picture,
 * like a photo upload. A repeat after the bytes arrived answers the same and
 * changes nothing. Only the app can call it: the page has no route that draws
 * or stores a picture (AC-22).
 */
async function handleUploadDialoguePicture({ request, env, url, params }: RouteContext): Promise<Response> {
  if (!hasSourceStorage(env)) {
    return jsonResponse({ error: "Picture storage is not configured on this Worker (enable R2, see README)" }, 503);
  }
  const mediaType = request.headers.get("content-type");
  if (!isAllowedMediaType(mediaType)) {
    return badRequest("Content-Type header must be one of: image/jpeg, image/png, image/webp");
  }
  const bytes = await request.arrayBuffer();
  if (bytes.byteLength === 0) return badRequest("Request body must contain image bytes");
  if (bytes.byteLength > MAX_RAW_BYTES) return pageError(413, "bad_request", "Image is too large");

  const outcome = await storeDialoguePicture(
    env,
    params.id,
    request.headers.get("x-edit-token"),
    params.dialogueId,
    bytes,
    mediaType
  );
  switch (outcome) {
    case "gone":
      return gone();
    case "forbidden":
      return forbidden();
    case "not_declared":
      return pageError(404, "not_found", "This session has no dialogue with that id.");
    default:
      return jsonResponse({
        dialogueId: params.dialogueId,
        url: `${publicUrl(url, params.id)}/dialogues/${params.dialogueId}/picture`,
        pageUrl: publicUrl(url, params.id),
      });
  }
}

/** GET /s/:id -- public. The page a person reads. */
async function handleSessionPage({ env, params, url }: RouteContext): Promise<Response> {
  const session = await loadSession(env, params.id);
  if (!session) {
    return gonePage();
  }
  const { scriptPath } = await pageAssets();
  return htmlResponse(renderSessionPage(session, scriptPath, publicUrl(url, session.id)), 200, await pageHeaders());
}

/**
 * GET /s/:id/words.txt -- public. The AnkiDroid file, generated from the
 * stored session at request time so it always reflects the current words
 * (task-07). Served as a download: without `content-disposition: attachment`
 * a phone browser renders the text inline and there is no file to hand to
 * AnkiDroid.
 */
async function handleAnkiDownload({ env, params }: RouteContext): Promise<Response> {
  const session = await loadSession(env, params.id);
  if (!session) {
    return gonePage();
  }
  return new Response(renderAnkiFileFor(toDocument(session)), {
    status: 200,
    headers: {
      "content-type": "text/plain; charset=utf-8",
      "content-disposition": `attachment; filename="${ankiFileName(new Date())}"`,
      "cache-control": "no-store",
    },
  });
}

/**
 * GET /s/:id/sources/:sourceId -- public. The bytes of one arrived photo of this
 * session, served as the page's <img>. Anything else is the gone page (AC-24).
 */
async function handleGetSource({ env, params }: RouteContext): Promise<Response> {
  const object = await getSourceObject(env, params.id, params.sourceId);
  if (!object) {
    return gonePage();
  }
  return new Response(object.body, {
    status: 200,
    headers: {
      "content-type": object.httpMetadata?.contentType ?? "application/octet-stream",
      "content-length": String(object.size),
      "etag": object.httpEtag,
      // A source never changes once uploaded; the id is random.
      "cache-control": "public, max-age=86400, immutable",
    },
  });
}

/**
 * GET /s/:id/dialogues/:dialogueId/picture -- public. The bytes of one arrived
 * scene picture of this live session; anything else is the gone page, as for photos.
 */
async function handleGetDialoguePicture({ env, params }: RouteContext): Promise<Response> {
  const object = await getDialoguePictureObject(env, params.id, params.dialogueId);
  if (!object) {
    return gonePage();
  }
  return new Response(object.body, {
    status: 200,
    headers: {
      "content-type": object.httpMetadata?.contentType ?? "application/octet-stream",
      "content-length": String(object.size),
      "etag": object.httpEtag,
      // A picture never changes once uploaded; the dialogue id is random.
      "cache-control": "public, max-age=86400, immutable",
    },
  });
}

export const sessionRoutes: RouteDefinition[] = [
  { method: "POST", pattern: /^\/sessions$/, public: false, handler: handleCreateSession },
  {
    method: "POST",
    pattern: new RegExp(`^/sessions/(?<id>${ID_PATTERN})/sources/(?<sourceId>${ID_PATTERN})$`),
    public: false,
    handler: handleUploadSource,
  },
  {
    method: "POST",
    pattern: new RegExp(`^/sessions/(?<id>${ID_PATTERN})/dialogues$`),
    public: false,
    handler: handleAppendDialogues,
  },
  {
    method: "POST",
    pattern: new RegExp(`^/sessions/(?<id>${ID_PATTERN})/dialogues/(?<dialogueId>${ID_PATTERN})/picture$`),
    public: false,
    handler: handleUploadDialoguePicture,
  },
  { method: "GET", pattern: new RegExp(`^/s/(?<id>${ID_PATTERN})$`), public: true, handler: handleSessionPage },
  {
    method: "GET",
    pattern: new RegExp(`^/s/(?<id>${ID_PATTERN})/words\\.txt$`),
    public: true,
    handler: handleAnkiDownload,
  },
  {
    method: "GET",
    pattern: new RegExp(`^/s/(?<id>${ID_PATTERN})/sources/(?<sourceId>${ID_PATTERN})$`),
    public: true,
    handler: handleGetSource,
  },
  {
    method: "GET",
    pattern: new RegExp(`^/s/(?<id>${ID_PATTERN})/dialogues/(?<dialogueId>${ID_PATTERN})/picture$`),
    public: true,
    handler: handleGetDialoguePicture,
  },
];
