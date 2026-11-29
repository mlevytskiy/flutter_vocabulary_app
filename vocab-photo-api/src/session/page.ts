import type { DialogueView } from "./dialogues";
import { qrSvg } from "./qr";
import { androidIntentLink, appLink } from "../links";
import { STYLE } from "./style";
import { MAX_ENTRIES, type StoredRow, type StoredSession, type StoredSource } from "./types";

/**
 * Server-rendered HTML for the public page (ADR-0002). The table is complete
 * and readable before the browser script (src/session/client/page.js) runs;
 * the script only adds editing and the rest on top. Every value that came
 * from a request goes through `escapeHtml` -- a word field that renders as
 * markup on a page handed to someone else is the obvious hole (AC-33).
 *
 * The data the script needs rides on attributes: the session and its
 * revision on <main>, the row id and source photo on <tr>, the field and
 * its revision on <td>. Cell text sits in `<div class="v">` with
 * `white-space: pre-wrap`, so a definition keeps its line break and the
 * script reads back exactly the stored text.
 */

export function escapeHtml(value: string): string {
  return value
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

export function shell(title: string, body: string, scriptPath?: string): string {
  const script = scriptPath ? `\n<script type="module" src="${escapeHtml(scriptPath)}"></script>` : "";
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>${escapeHtml(title)}</title>
<style>${STYLE}</style>${script}
</head>
<body>
${body}
</body>
</html>
`;
}

function formatDate(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return d.toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric" });
}

/** `28.10.2026`: the short date of the phone layout's meta line. */
function formatShortDate(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  const two = (n: number) => String(n).padStart(2, "0");
  return `${two(d.getUTCDate())}.${two(d.getUTCMonth() + 1)}.${d.getUTCFullYear()}`;
}

type Field = "word" | "translation" | "definition";

const FIELD_TITLES: Record<Field, string> = { word: "Word", translation: "Translation", definition: "Definition" };

/**
 * Translation and Definition show when any row holds text in them; an
 * all-empty one collapses to a narrow "add" control (AC-21, AC-22, AC-27).
 * The page decides from the data, not from the learner's word detail mode.
 */
function collapsedColumns(session: StoredSession): Field[] {
  const fields: Field[] = ["translation", "definition"];
  return fields.filter((field) => session.rows.every((row) => row[field] === ""));
}

function sourceUrl(sessionId: string, sourceId: string): string {
  return `/s/${encodeURIComponent(sessionId)}/sources/${encodeURIComponent(sourceId)}`;
}

/** A card needs a word: the download leaves out a row whose word is blank (AC-31). */
function needsWord(row: StoredRow): boolean {
  return row.word.trim() === "";
}

/** "Friends · S2 E5 · 12:40": the parts a film origin has, in that order; "" when it has none. */
function originText(origin: NonNullable<StoredRow["origin"]>): string {
  const place = [origin.season !== null ? `S${origin.season}` : "", origin.episode !== null ? `E${origin.episode}` : ""]
    .filter((part) => part !== "")
    .join(" ");
  return [origin.film, place, origin.time].filter((part) => part !== "").join(" · ");
}

/** The read-only lines under a word: its example sentence and a film word's origin (AC-25). Nothing when it has neither. */
function renderWordDetails(row: StoredRow): string {
  const origin = row.origin ? originText(row.origin) : "";
  const sentence = row.context ? `<div class="sentence">${escapeHtml(row.context)}</div>` : "";
  return sentence + (origin !== "" ? `<div class="origin">${escapeHtml(origin)}</div>` : "");
}

/** The description and tags under the title; nothing for a page without them (AC-25). */
function renderPageDetails(session: StoredSession): string {
  const description = session.description ? `<p class="description">${escapeHtml(session.description)}</p>\n` : "";
  const tags = [...(session.tags?.origin ?? []), ...(session.tags?.topic ?? [])];
  const list = tags.length > 0 ? `<ul class="tags">${tags.map((tag) => `<li>${escapeHtml(tag)}</li>`).join("")}</ul>\n` : "";
  return description + list;
}

function renderCell(row: StoredRow, field: Field): string {
  const rev = field === "word" ? row.wordRev : field === "translation" ? row.translationRev : row.definitionRev;
  const mark =
    field === "word" ? `<p class="needs-word-mark">not in the download — needs a word</p>` : "";
  const details = field === "word" ? renderWordDetails(row) : "";
  return `<td class="c-${field}" data-field="${field}" data-rev="${rev}"><div class="v">${escapeHtml(row[field])}</div>${details}${mark}</td>`;
}

function renderRow(row: StoredRow): string {
  const source = row.sourceId !== null ? ` data-source="${escapeHtml(row.sourceId)}"` : "";
  const cls = needsWord(row) ? ` class="needs-word"` : "";
  // The number itself is a CSS counter, so added and hidden rows renumber by themselves.
  const number = `<td class="n"><button type="button" class="del" aria-label="Delete this row">×</button></td>`;
  return `<tr data-row="${escapeHtml(row.id)}"${source}${cls}>${number}${renderCell(row, "word")}${renderCell(row, "translation")}${renderCell(row, "definition")}</tr>`;
}

/** The row the plus button adds (AC-13): the script clones it and gives it an id. */
const BLANK_ROW: StoredRow = {
  id: "",
  position: 0,
  sourceId: null,
  word: "",
  wordRev: 0,
  translation: "",
  translationRev: 0,
  definition: "",
  definitionRev: 0,
  context: null,
  origin: null,
};

function renderBlankRow(): string {
  return `<template id="blank-row">${renderRow(BLANK_ROW).replace(` class="needs-word"`, "")}</template>`;
}

function renderHeader(field: Field, collapsed: boolean): string {
  const title = FIELD_TITLES[field];
  const content = collapsed
    ? `<button type="button" class="add-col" data-open="${field}" aria-label="Add ${title}">+ ${title}</button>`
    : title;
  return `<th class="c-${field}" scope="col">${content}</th>`;
}

/**
 * The source pager (wide layout) and the phone's sources dialog, from the
 * declared slots in order (a photo, or a set source with its name and link). A slot whose bytes never arrived is an empty
 * placeholder in its place. No slots (none declared, or "include photos"
 * off) renders neither (AC-08, AC-24, AC-26). The pager's arrows and the
 * phone's photo dialog (AC-05, AC-07) are wired by the script, which fills
 * the dialog's strip from the pager's slides when it opens.
 */
function renderPhotos(session: StoredSession): string {
  const slots = [...session.sources].sort((a, b) => a.ord - b.ord);
  if (slots.length === 0) return "";
  const total = slots.length;
  const slide = (slot: StoredSource, i: number): string => {
    const position = `${i + 1} of ${total}`;
    if (slot.kind === "set") {
      // A set source: its name and its plain link, as text (sad §8), no image.
      const name = escapeHtml(slot.name ?? "");
      const link = escapeHtml(slot.url ?? "");
      return `<figure class="slide set-slide" data-source="${escapeHtml(slot.id)}"><div class="set-card"><p class="set-name">${name}</p><a class="set-link" href="${link}" target="_blank" rel="noopener noreferrer">${link}</a></div><figcaption>${position}</figcaption></figure>`;
    }
    const picture =
      slot.status === "arrived"
        ? `<img src="${escapeHtml(sourceUrl(session.id, slot.id))}" alt="Source photo ${position}" loading="lazy">`
        : `<div class="placeholder" role="img" aria-label="Source photo ${position}, not available">Photo not available</div>`;
    return `<figure class="slide" data-source="${escapeHtml(slot.id)}">${picture}<figcaption>${position}</figcaption></figure>`;
  };
  return `<aside class="photos" aria-label="Source photos">
<div class="pager-track" tabindex="0" aria-label="Source photos, use the arrow keys to move">
${slots.map(slide).join("\n")}
</div>
<div class="pager-nav" hidden><button type="button" data-pager="prev" aria-label="Previous photo">‹</button><button type="button" data-pager="next" aria-label="Next photo">›</button></div>
</aside>
<dialog class="photo-dialog" aria-label="Source photos">
<div class="dialog-bar"><button type="button" data-dialog="prev" aria-label="Previous photo">‹</button><span class="dialog-count" aria-live="polite"></span><button type="button" data-dialog="next" aria-label="Next photo">›</button><button type="button" data-dialog="close" aria-label="Close the photos">×</button></div>
<div class="dialog-view"><div class="dialog-strip"></div></div>
</dialog>`;
}

/**
 * The phone layout's photo button, next to the download link: up to three
 * stacked thumbnails that open the photo dialog. Nothing without slots.
 */
function renderPhotoButton(session: StoredSession): string {
  const slots = [...session.sources].sort((a, b) => a.ord - b.ord);
  if (slots.length === 0) return "";
  const total = slots.length;
  const thumbs = slots
    .slice(0, 3)
    .map((slot) =>
      slot.kind === "set"
        ? `<span class="thumb set-thumb"></span>`
        : slot.status === "arrived"
        ? `<img class="thumb" src="${escapeHtml(sourceUrl(session.id, slot.id))}" alt="" loading="lazy">`
        : `<span class="thumb"></span>`
    )
    .join("");
  const label = slots.some((slot) => slot.kind === "set")
    ? total === 1
      ? "Show the source"
      : `Show the ${total} sources`
    : total === 1
      ? "Show the source photo"
      : `Show the ${total} source photos`;
  return `<button type="button" class="photo-button${total > 1 ? " stack" : ""}" aria-label="${label}">${thumbs}</button>`;
}

/**
 * A line with the dialogue words' places in <strong>. `places` holds, per word, its [start, end)
 * UTF-16 offsets in this line (the change feed's shape); overlapping ones (a word inside a phrase)
 * merge into one bold run. Everything else is escaped text.
 */
function renderLine(line: string, places: [number, number][]): string {
  const runs: [number, number][] = [];
  for (const [start, end] of [...places].sort((a, b) => a[0] - b[0] || a[1] - b[1])) {
    const last = runs[runs.length - 1];
    if (last && start < last[1]) last[1] = Math.max(last[1], end);
    else runs.push([start, end]);
  }
  let out = "";
  let at = 0;
  for (const [start, end] of runs) {
    out += escapeHtml(line.slice(at, start)) + `<strong>${escapeHtml(line.slice(start, end))}</strong>`;
    at = end;
  }
  return out + escapeHtml(line.slice(at));
}

/**
 * One dialogue page (AC-20): its lines with every word's places bold, the scene picture once it has
 * arrived, and the list of its words. Read-only: nothing here edits the dialogue or draws a picture
 * (AC-22). The data is the change feed's `dialogues` entry (`DialogueView`), so the page script can
 * build the same markup from a feed answer. The picture's `?v=` is the feed's `picture.rev`.
 */
export function renderDialogue(sessionId: string, dialogue: DialogueView): string {
  const lines = dialogue.lines
    .map((line, i) => `<p class="dialogue-line">${renderLine(line, dialogue.words.flatMap((w) => w.places[i] ?? []))}</p>`)
    .join("\n");
  const picture = dialogue.picture
    ? `\n<img class="dialogue-picture" src="/s/${encodeURIComponent(sessionId)}/dialogues/${encodeURIComponent(dialogue.id)}/picture?v=${dialogue.picture.rev}" alt="Scene picture for this dialogue" loading="lazy">`
    : "";
  const words = dialogue.words
    .map((w) => {
      const translation = w.translation !== "" ? ` <span class="dw-translation">${escapeHtml(w.translation)}</span>` : "";
      const definition = w.definition !== "" ? ` <span class="dw-definition">${escapeHtml(w.definition)}</span>` : "";
      return `<li data-row="${escapeHtml(w.rowId)}"><span class="dw-word">${escapeHtml(w.word)}</span>${translation}${definition}</li>`;
    })
    .join("\n");
  return `<section class="dialogue-page" data-dialogue="${escapeHtml(dialogue.id)}" data-position="${dialogue.position}">
<div class="dialogue-lines">
${lines}
</div>${picture}
<ul class="dialogue-words">
${words}
</ul>
</section>`;
}

/** The dialogue pages after the word table, in the phone's order; nothing for a session without any. */
function renderDialogues(session: StoredSession): string {
  if (session.dialogues.length === 0) return "";
  return `<div class="dialogues" aria-label="Dialogues from the film">
${session.dialogues.map((d) => renderDialogue(session.id, d)).join("\n")}
</div>
`;
}

/** What a screen reader says for the code; the same in the header corner and the large view. */
const QR_LABEL = "QR code of this page";

/**
 * The large QR view (SCR-02): a <dialog> like the photo dialog, with its close button in a
 * `.dialog-bar`. The page script opens it from the header code or the actions-row button and
 * closes it on the button, Escape or a tap outside (clone-shared-collection AC-01, AC-02).
 */
function renderQrDialog(code: string): string {
  return `<dialog class="qr-dialog" aria-label="QR code of this page">
<div class="dialog-bar"><button type="button" data-qr="close" aria-label="Close the QR code">×</button></div>
<div class="qr-large">${code}</div>
<p class="qr-hint">Scan with the phone camera</p>
</dialog>`;
}

/** "Open in the mobile app" (phone width only, by CSS): the app's scheme link, and the Android intent link the script prefers. */
function renderOpenInApp(sessionId: string, pageUrl: string): string {
  return `<a class="btn open-app" href="${escapeHtml(appLink(sessionId))}" data-intent="${escapeHtml(androidIntentLink(sessionId, pageUrl))}">Open in the mobile app</a>`;
}

/**
 * The page. `pageUrl` is the page's own public link, which its QR code holds (ADR-0006): drawn
 * on every render, so a page published before the code existed shows it too (AC-03).
 */
export function renderSessionPage(session: StoredSession, scriptPath: string, pageUrl: string): string {
  const collapsed = collapsedColumns(session);
  const count = session.rows.length;
  const words = `${count} ${count === 1 ? "word" : "words"}`;
  // The collection's name (collections-screen, AC-29); a page published without one keeps "Vocabulary".
  const name = session.title ?? "Vocabulary";
  const photos = renderPhotos(session);
  const code = qrSvg(pageUrl, QR_LABEL);
  const classes = [photos ? "has-photos" : "", session.dialogues.length > 0 ? "has-dialogues" : "", ...collapsed.map((field) => `no-${field}`)].filter((c) => c !== "");
  const head = (["word", "translation", "definition"] as Field[])
    .map((field) => renderHeader(field, collapsed.includes(field)))
    .join("");
  const body = `<main data-session="${escapeHtml(session.id)}" data-rev="${session.rev}" data-max-rows="${MAX_ENTRIES}"${classes.length > 0 ? ` class="${classes.join(" ")}"` : ""}>
<header class="title${session.title === null ? "" : " named"}"><h1>${escapeHtml(name)}</h1><span class="meta-short">${words} · until ${escapeHtml(formatShortDate(session.expiresAt))}</span><button type="button" class="qr-corner" aria-label="Show the QR code large">${code}</button></header>
${renderPageDetails(session)}<p class="meta">${words} · published ${escapeHtml(formatDate(session.createdAt))} · available until ${escapeHtml(formatDate(session.expiresAt))}</p>
<p class="actions"><a class="btn" href="/s/${encodeURIComponent(session.id)}/words.txt" download>Download for AnkiDroid</a><a class="btn learn" href="/s/${encodeURIComponent(session.id)}/learn">Learn</a>${renderPhotoButton(session)}<button type="button" class="btn qr-button" aria-label="Show the QR code">QR</button>${renderOpenInApp(session.id, pageUrl)}</p>
<div class="layout">
<div class="table-area">
<div class="table-scroll">
<table>
<thead><tr><th class="n" scope="col">#</th>${head}</tr></thead>
<tbody>
${session.rows.map(renderRow).join("\n")}
</tbody>
</table>
${renderBlankRow()}
</div>
<p class="add-row"><button type="button" class="add">+ Add a word</button></p>
<p class="credit">Definitions: Merriam-Webster</p>
</div>
${photos}
</div>
${renderQrDialog(code)}
${renderDialogues(session)}<div class="toasts" aria-live="polite"></div>
</main>`;
  return shell(`${name} — ${words}`, body, scriptPath);
}

export function renderNotFoundPage(): string {
  return shell(
    "This word list is gone",
    `<main>
<div class="gone">
<h1>This word list is gone</h1>
<p>Shared lists stay up for 30 days. This one has expired, or the link is not quite right.</p>
</div>
</main>`
  );
}
