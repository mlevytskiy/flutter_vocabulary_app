// A local stand-in for the Anthropic Messages API, started by `scripts/test.mjs`
// and passed to `wrangler dev` as ANTHROPIC_API_URL (subtitle imports only; the
// photo `/analyze` call keeps its own URL). It answers `POST /v1/messages` in the
// API's own shape, chosen by the first subtitle line in the request:
//   "STUB:empty"       -> a complete reply with no words
//   "STUB:no-english"  -> the no-English-lines flag
//   "STUB:cutoff"      -> stop_reason "max_tokens" (a cut-off reply)
//   "STUB:malformed"   -> prose instead of the JSON object
//   "STUB:refusal"     -> stop_reason "refusal"
//   "STUB:error"       -> 500
//   "STUB:slow:<ms>"   -> the default reply after <ms> milliseconds
// A grouping request (its system prompt names "topical groups", user content = JSON {words, keep}, mnemonic-story
// T7) picks its mode from a word that starts "STUB:" and otherwise answers the keep groups
// unchanged plus the other words in even new groups of 7 to 19 (the app's rules):
//   "STUB:small-groups" -> the live bad reply (many groups under 7, invented ids) on the first ask,
//                          a valid split when the request carries `problems` (the retry)
//   "STUB:small-always" -> the bad reply on every ask
//   "STUB:error" / "STUB:refusal" / "STUB:malformed" as above, "STUB:no-groups" -> JSON with no groups
// A picture prompt writer request (system names an "image generator", user = numbered captions, mnemonic-story
// owner feedback 2026-10-07) answers valid JSON {character, scenes} with one scene per caption, or prose
// when the user message carries "STUB:badjson".
//   "STUB:no-dialogues"  -> the default words and an empty dialogues list
//   "STUB:bad-dialogues" -> the default words, no dialogues key (a reply that breaks the asked-for shape)
//   anything else      -> 14 ranked candidates, with a case duplicate, for the
//                         route to drop session words and cut to the maximum
// A learn data request (learn-kit; system names "data for vocabulary exercises", user = JSON {kind, words})
// answers one valid item per word for its kind, in a fenced block. Markers, as a word:
//   "STUB:none"    -> {"rowId", "none": true} for that word
//   "STUB:broken"  -> an answer that breaks the kind's rule, for that word
//   "STUB:missing" -> no item for that word
//   "STUB:error" / "STUB:refusal" / "STUB:malformed" for the whole reply, "STUB:slow" -> the reply after 2 s
// A learn check request (system names "check a learner's", user = JSON {word, translation, sentence, task, extra})
// answers "ok" with usesWord false (the Worker computes its own). Markers inside the sentence:
//   "STUB:wrong" -> not ok, a fixed sentence and a note of over 100 characters
//   "STUB:same"  -> not ok, the fixed sentence equal to the learner's
//   "STUB:notask" -> usesTask false
//   "STUB:error" / "STUB:malformed" / "STUB:slow" as above
// A talk turn (learn-redesign T16; system names an "English conversation partner", user = JSON {scene, words, target,
// history}) answers a short line and a question. Markers in the learner's last message:
//   "STUB:empty" -> an empty reply; "STUB:error" -> 500; "STUB:slow" -> the reply after 2 s
// A talk start (user = JSON {topic, words, kind}, talk-mission) answers a mission plan on the first three words in
// a fenced JSON block; "STUB:malformed" in the topic -> prose, "STUB:error" -> 500, "STUB:slow" -> after 2 s.
// A naming request (system names a "vocabulary collection", user = JSON {words}, collection-naming) answers
// {"name": "Kitchen Tools"}. Markers, as the first word: "STUB:error" -> 500, "STUB:malformed" -> prose,
// "STUB:long" -> a name of 80 characters in quotes with a full stop, "STUB:empty" -> {"name": ""}.
// A description request (system names a "vocabulary set") answers {"description": "Words for cooking at home: tools
// and actions."}; "STUB:error", "STUB:malformed" and "STUB:long" (600 characters in quotes) as for naming.
// An autofill request (system names "several of a learner's word lists", user = JSON {collections}) answers a name
// and a description for every collection plus one for an id nobody asked about; a collection with the id
// "STUB:skip" gets none, a first collection "STUB:error" -> 500, "STUB:malformed" -> prose.
// A topics request (learn-welcome T6, learn-warm-up-v2 T3; system names "conversation topics", user = JSON
// {words, topics, profile?, mood?}) answers {"wordIds": [...], "profileId", "lines"} in a fenced block: the last
// three topic ids, the fourth topic's id as profileId when a profile was sent, and the line
// "You talk about {id} today." for each. Markers, as the first word:
//   "STUB:partial" -> one unknown id and the sixth topic's id twice (the route fills the rest)
//   "STUB:profile" -> the profileId even without a profile (the route must ignore it)
//   "STUB:badlines" -> a 21-word line, a line with a link, and no line for the third topic
//   "STUB:error" -> 500, "STUB:malformed" -> prose, "STUB:slow" -> the reply after 2 s
// A warm-up reaction (learn-warm-up-v2 T4; system names "one short friendly reaction", user = JSON {question,
// answer}) answers "Nice, that sounds like a lovely plan!". Markers anywhere in the answer:
//   "STUB:error" -> 500, "STUB:slow" -> the reply after 2 s, "STUB:long" -> 19 words, "STUB:link" -> a URL,
//   "STUB:two" -> two sentences, "STUB:echo" -> repeats the rest of the answer
// A PDF import (system names "vocabulary from a PDF", words-from-pdf T7) answers every highlight in
// <highlights> translated, then the AI words "harbour", "tide", "fog" and "notintext" (the last not in any test
// text). Markers anywhere in the user content: "STUB:pdf-essay" -> an essay, "STUB:pdf-no-english" ->
// {"no_english": true}, "STUB:pdf-cutoff" -> stop_reason "max_tokens", "STUB:pdf-error" -> 500,
// "STUB:pdf-slow" -> the reply after 2 s.
// A word list on a topic (system names "vocabulary on a topic", words-from-ai) answers the words
// "harbour", "tide", "fog", "Harbour" (a repeat) and one without a translation, each with an example.
// Markers in the user content: "STUB:gen-essay" -> prose, "STUB:gen-cutoff" -> stop_reason "max_tokens",
// "STUB:gen-error" -> 500.
// `GET /__calls` answers `{ count, last, lastApiKey }` -- how many calls so far,
// the last request body and its x-api-key -- so a test can tell whether the AI
// was reached.
import { createServer } from "node:http";

export const STUB_WORDS = [
  "reluctant", "tide", "Reluctant", "harbour", "fog", "grab", "rope", "lift",
  "drift", "wary", "shore", "stern", "gale", "moor",
].map((word) => ({
  word,
  translation: `переклад ${word.toLowerCase()}`,
  description: `The meaning of ${word.toLowerCase()}.`,
  context: `A line with ${word.toLowerCase()} in it.`,
}));

// Dialogues the default reply carries (the Worker keeps them only when the import asks for them): one
// holding two words, one with a link to a word that is not in its lines and one the model never proposed,
// one only for "fog" (gone when the session already has it), and one of 9 lines (over the limit).
export const STUB_DIALOGUES = [
  { lines: ["A: You look reluctant.", "B: The tide is coming in."], words: ["reluctant", "tide"] },
  { lines: ["A: Grab the rope!", "B: Lifting it now."], words: ["grab", "rope", "lift", "harbour", "notproposed"] },
  { lines: ["A: What fog.", "B: Yes."], words: ["fog"] },
  { lines: Array.from({ length: 9 }, (_, i) => `Line ${i + 1} of the tide.`), words: ["tide"] },
];

const message = (model, text, stop_reason = "end_turn") => ({
  id: "msg_stub",
  type: "message",
  role: "assistant",
  model,
  content: [{ type: "thinking", thinking: "", signature: "stub" }, { type: "text", text }],
  stop_reason,
  usage: { input_tokens: 1200, output_tokens: 340, cache_read_input_tokens: 0, cache_creation_input_tokens: 0 },
});
const list = (words, noEnglish = false, dialogues = STUB_DIALOGUES) =>
  JSON.stringify({ no_english_lines: noEnglish, words, ...(dialogues ? { dialogues } : {}) });

function answer(model, firstLine) {
  switch (firstLine) {
    case "STUB:empty": return { status: 200, body: message(model, list([])) };
    case "STUB:no-english": return { status: 200, body: message(model, list([], true)) };
    case "STUB:cutoff": return { status: 200, body: message(model, list(STUB_WORDS).slice(0, 200), "max_tokens") };
    case "STUB:no-dialogues": return { status: 200, body: message(model, list(STUB_WORDS, false, [])) };
    case "STUB:bad-dialogues": return { status: 200, body: message(model, list(STUB_WORDS, false, null)) };
    case "STUB:malformed": return { status: 200, body: message(model, "Here are some words: reluctant, tide.") };
    case "STUB:refusal": return { status: 200, body: message(model, "", "refusal") };
    case "STUB:error": return { status: 500, body: { type: "error", error: { type: "api_error", message: "stub" } } };
    default: return { status: 200, body: message(model, list(STUB_WORDS)) };
  }
}

function groupingAnswer(model, content) {
  let request;
  try {
    request = JSON.parse(content);
  } catch {
    return { status: 400, body: { type: "error", error: { type: "invalid_request_error", message: "stub: not JSON" } } };
  }
  const marker = request.words.map((w) => w.word).find((w) => w.startsWith("STUB:"));
  if (marker === "STUB:no-groups") return { status: 200, body: message(model, JSON.stringify({ note: "none" })) };
  const kept = new Set(request.keep.flatMap((g) => g.rowIds));
  const fresh = request.words.map((w) => w.rowId).filter((id) => !kept.has(id));
  const keepGroups = request.keep.map((g) => ({ id: g.id, name: g.name, rowIds: g.rowIds }));
  if (marker === "STUB:small-always" || (marker === "STUB:small-groups" && !request.problems)) {
    // What Haiku really answered: small groups, each with an invented id.
    const groups = [...keepGroups];
    for (let at = 0, i = 0; at < fresh.length; i += 1) {
      const size = [2, 4, 4, 4, 5, 5, 5, 6, 5, 5][i % 10];
      groups.push({ id: `topic${i}`, name: `Topic ${i}`, rowIds: fresh.slice(at, at + size) });
      at += size;
    }
    return { status: 200, body: message(model, JSON.stringify({ groups })) };
  }
  if (marker && marker !== "STUB:small-groups") return answer(model, marker);
  const count = fresh.length < 7 ? 1 : Math.ceil(fresh.length / 19);
  const groups = [...keepGroups];
  for (let i = 0; i < count; i += 1) {
    const from = Math.floor((fresh.length * i) / count);
    const to = Math.floor((fresh.length * (i + 1)) / count);
    if (to > from) groups.push({ name: `Stub group ${i + 1}`, rowIds: fresh.slice(from, to) });
  }
  return { status: 200, body: message(model, "```json\n" + JSON.stringify({ groups }) + "\n```") };
}

const LEARN_VALUES = {
  synonym: (w) => ({ synonym: `similar to ${w.word}` }),
  definition: (w) => ({ definition: `The sense of ${w.translation || "it"}.` }),
  clues: () => ({ clues: ["A vague clue.", "A clearer clue.", "Almost the answer."] }),
  sentence: (w) => ({ sentence: `We saw the ${w.word} today.` }),
  pattern: (w) => ({ sentence: `We saw the ${w.word} today.`, pattern: "We saw the [noun] today.", usage: "for things you saw" }),
  translate: (w) => ({ source: `Ми бачили ${w.translation || "щось"} сьогодні.`, cue: w.translation || "щось", model: `We saw the ${w.word} today.` }),
  // The context's first two words stand for the word's form there.
  locate: (w) => ({ form: w.context.split(" ").slice(0, 2).join(" ") }),
};
const LEARN_BROKEN = {
  synonym: (w) => ({ synonym: w.word }),
  definition: () => ({ definition: "x".repeat(161) }),
  clues: () => ({ clues: ["one", "two"] }),
  sentence: () => ({ sentence: "There is no such word here." }),
  pattern: (w) => ({ sentence: `We saw the ${w.word} today.`, pattern: `We saw the ${w.word} [noun].`, usage: "u" }),
  translate: () => ({ source: "Ми бачили щось.", cue: "не тут", model: "We saw something." }),
  locate: () => ({ form: "not in the context" }),
};

function learnDataAnswer(model, content) {
  const request = JSON.parse(content);
  const marker = request.words.map((w) => w.word).find((w) => ["STUB:error", "STUB:refusal", "STUB:malformed"].includes(w));
  if (marker) return answer(model, marker);
  const items = [];
  for (const w of request.words) {
    if (w.word === "STUB:missing") continue;
    if (w.word === "STUB:none") items.push({ rowId: w.rowId, none: true });
    else items.push({ rowId: w.rowId, ...(w.word === "STUB:broken" ? LEARN_BROKEN : LEARN_VALUES)[request.kind](w) });
  }
  return { status: 200, body: message(model, "```json\n" + JSON.stringify({ items }) + "\n```") };
}

function learnCheckAnswer(model, content) {
  const { sentence } = JSON.parse(content);
  if (sentence.includes("STUB:error")) return answer(model, "STUB:error");
  if (sentence.includes("STUB:malformed")) return answer(model, "STUB:malformed");
  let reply = { usesWord: false, usesTask: true, ok: true, fixed: "", note: "" };
  if (sentence.includes("STUB:wrong")) {
    reply = {
      usesWord: true, usesTask: true, ok: false, fixed: "I walked home yesterday.",
      note: "Use the past simple here because the action finished yesterday, and remember that walk is a regular verb.",
    };
  } else if (sentence.includes("STUB:same")) {
    reply = { usesWord: true, usesTask: true, ok: false, fixed: sentence, note: "Nothing to fix." };
  } else if (sentence.includes("STUB:notask")) {
    reply = { usesWord: true, usesTask: false, ok: false, fixed: "A sentence that follows the task.", note: "Follow the task." };
  }
  return { status: 200, body: message(model, JSON.stringify(reply)) };
}

function learnTalkAnswer(model, content, system = "") {
  const mixed = system.includes("mixed-mode");
  const { scene = "", topic, words = [], history = [] } = JSON.parse(content);
  if (topic !== undefined) {
    // A mission plan (talk-mission): the first three words, or a reply that breaks the shape.
    if (topic.includes("STUB:error")) return answer(model, "STUB:error");
    if (topic.includes("STUB:malformed")) return { status: 200, body: message(model, "Let's go to the beach!") };
    const plan = {
      title: "The Lost Boat", role: "You are a tourist at a small harbour.", goal: "Find out who took your boat.",
      brief: "The character is a grumpy harbour keeper who saw everything but wants a coffee first.",
      words: words.slice(0, 3).map((w) => w.word), opening: "Morning. You look worried. What brings you here so early?",
      picture: "A grumpy harbour keeper on a misty pier at dawn.",
      ...(mixed ? { choices: ["Offer a coffee", "Ask about the boat"], speakingPrompt: "" } : {}),
    };
    return { status: 200, body: message(model, "```json\n" + JSON.stringify(plan) + "\n```") };
  }
  const last = history.length ? history[history.length - 1].text : scene;
  if (last.includes("STUB:error")) return answer(model, "STUB:error");
  // learn-warm-up-v2 T5: with a grammar focus each reply carries a verdict -- "wrong" for "STUB:wrong",
  // a value off the list for "STUB:odd", "right" otherwise; "STUB:prose" answers a plain reply as plain text.
  const { grammar } = JSON.parse(content);
  const verdict = grammar === undefined ? {}
    : { grammarVerdict: last.includes("STUB:wrong") ? "wrong" : last.includes("STUB:odd") ? "perhaps" : "right" };
  if (mixed) {
    const n = history.filter((m) => m.role === "learner").length;
    return { status: 200, body: message(model, JSON.stringify({
      reply: system.includes("MUST be complete") ? "You found your boat. Thanks for helping!" : "Let us find the boat together.",
      choices: !system.includes("MUST be complete") && n % 3 !== 2 ? ["Look along the shore", "Ask for a map"] : [],
      speakingPrompt: n % 3 === 2 ? "Describe where you last saw the boat." : "",
      ...verdict,
    })) };
  }
  const plain = system.includes("This is the last turn") ? "We did it. The boat is back at the pier."
    : last.includes("STUB:empty") ? "  " : "That sounds lovely. What can you see near the water?";
  const wrap = grammar !== undefined && !last.includes("STUB:prose");
  return { status: 200, body: message(model, wrap ? JSON.stringify({ reply: plain, ...verdict }) : plain) };
}

function learnTopicsAnswer(model, content) {
  const { words = [], topics = [], profile } = JSON.parse(content);
  const first = words[0] ?? "";
  if (first === "STUB:error") return answer(model, "STUB:error");
  if (first === "STUB:malformed") return { status: 200, body: message(model, "Travel sounds like a nice topic.") };
  const wordIds = first === "STUB:partial" ? ["no-such-topic", topics[5].id, topics[5].id] : topics.slice(-3).map((t) => t.id);
  const profileId = profile !== undefined || first === "STUB:profile" ? topics[3].id : null;
  const lines = Object.fromEntries([...wordIds, ...(profileId ? [profileId] : [])].map((id) => [id, `You talk about ${id} today.`]));
  if (first === "STUB:badlines") {
    lines[wordIds[0]] = Array.from({ length: 21 }, () => "word").join(" ") + ".";
    lines[wordIds[1]] = "Read https://example.com first.";
    delete lines[wordIds[2]];
  }
  return { status: 200, body: message(model, "```json\n" + JSON.stringify({ wordIds, profileId, lines }) + "\n```") };
}

function reactionAnswer(model, content) {
  const { answer: said = "" } = JSON.parse(content);
  if (said.includes("STUB:error")) return answer(model, "STUB:error");
  const text = said.includes("STUB:long") ? "That is a really wonderful thing to hear and I am so very happy you told me!"
    : said.includes("STUB:link") ? "Read more at https://example.com today."
    : said.includes("STUB:two") ? "Nice choice. I like it too."
    : said.includes("STUB:echo") ? `So ${said.replace(/STUB:\S+\s*/, "").replace(/^I /, "you ")}, nice!`
    : "Nice, that sounds like a lovely plan!";
  return { status: 200, body: message(model, text) };
}

function namingAnswer(model, content) {
  let first = "";
  try {
    first = JSON.parse(content).words?.[0]?.word ?? "";
  } catch {}
  if (first === "STUB:error") return { status: 500, body: { type: "error", error: { type: "api_error", message: "stub" } } };
  const text = first === "STUB:malformed" ? "A fine name would be Kitchen Tools."
    : first === "STUB:long" ? JSON.stringify({ name: `"${"Very long name ".repeat(6).trim()}."` })
    : first === "STUB:empty" ? JSON.stringify({ name: "" })
    : JSON.stringify({ name: "Kitchen Tools" });
  return { status: 200, body: message(model, text) };
}

function describeAnswer(model, content) {
  let first = "";
  try {
    first = JSON.parse(content).words?.[0]?.word ?? "";
  } catch {}
  if (first === "STUB:error") return { status: 500, body: { type: "error", error: { type: "api_error", message: "stub" } } };
  const text = first === "STUB:malformed" ? "These words are about the kitchen."
    : first === "STUB:long" ? JSON.stringify({ description: `"${"A long sentence about words. ".repeat(20).trim()}"` })
    : JSON.stringify({ description: "Words for cooking at home: tools and actions." });
  return { status: 200, body: message(model, text) };
}

function autofillAnswer(model, content) {
  let collections = [];
  try {
    collections = JSON.parse(content).collections ?? [];
  } catch {}
  if (collections[0]?.id === "STUB:error") return { status: 500, body: { type: "error", error: { type: "api_error", message: "stub" } } };
  if (collections[0]?.id === "STUB:malformed") return { status: 200, body: message(model, "Here are some names.") };
  const answers = collections
    .filter((c) => c.id !== "STUB:skip")
    .map((c) => ({ id: c.id, name: `Name ${c.id}`, description: `About ${c.id}.` }));
  answers.push({ id: "not-asked", name: "Invented" });
  return { status: 200, body: message(model, JSON.stringify({ collections: answers })) };
}

function pdfAnswer(model, content) {
  if (content.includes("STUB:pdf-error")) return answer(model, "STUB:error");
  if (content.includes("STUB:pdf-essay")) return { status: 200, body: message(model, "PDFs are a fine way to read. Here is an essay about them.") };
  if (content.includes("STUB:pdf-no-english")) return { status: 200, body: message(model, JSON.stringify({ no_english: true })) };
  const block = content.match(/<highlights>\n(.*)\n<\/highlights>/);
  const highlights = block ? JSON.parse(block[1]) : [];
  const words = [
    ...highlights.map((h) => ({ word: h.text, seen: h.text, translation: `переклад ${h.text}`, definition: `The meaning of ${h.text}.`, context: h.sentence, highlight: true })),
    ...["harbour", "tide", "fog", "notintext"].map((w) => ({ word: w, seen: w, translation: `переклад ${w}`, definition: `The meaning of ${w}.`, context: `A line with ${w}.`, highlight: false })),
  ];
  const text = JSON.stringify(words);
  if (content.includes("STUB:pdf-cutoff")) return { status: 200, body: message(model, text.slice(0, 50), "max_tokens") };
  return { status: 200, body: message(model, text) };
}

function generateAnswer(model, content) {
  if (content.includes("STUB:gen-error")) return answer(model, "STUB:error");
  if (content.includes("STUB:gen-essay")) return { status: 200, body: message(model, "Here are some lovely words about the sea.") };
  const words = [
    ...["harbour", "tide", "fog", "Harbour"].map((w) => ({ word: w, translation: `переклад ${w}`, definition: `The meaning of ${w}.`, example: `A line with ${w}.` })),
    { word: "untranslated", translation: "", definition: "No translation.", example: "" },
  ];
  const text = JSON.stringify(words);
  if (content.includes("STUB:gen-cutoff")) return { status: 200, body: message(model, text.slice(0, 50), "max_tokens") };
  return { status: 200, body: message(model, text) };
}

export function startAnthropicStub() {
  const calls = { count: 0, last: null, lastApiKey: null };
  const server = createServer((req, res) => {
    const url = new URL(req.url, "http://stub");
    if (url.pathname === "/__calls") {
      res.writeHead(200, { "content-type": "application/json" });
      return res.end(JSON.stringify(calls));
    }
    let raw = "";
    req.on("data", (chunk) => (raw += chunk));
    req.on("end", () => {
      const body = JSON.parse(raw || "{}");
      calls.count += 1;
      calls.last = body;
      calls.lastApiKey = req.headers["x-api-key"] ?? null;
      const content = typeof body.messages?.[0]?.content === "string" ? body.messages[0].content : "";
      if (typeof body.system === "string" && body.system.includes("several of a learner's word lists")) {
        const { status, body: reply } = autofillAnswer(body.model, content);
        res.writeHead(status, { "content-type": "application/json" });
        return res.end(JSON.stringify(reply));
      }
      if (typeof body.system === "string" && body.system.includes("vocabulary set")) {
        const { status, body: reply } = describeAnswer(body.model, content);
        res.writeHead(status, { "content-type": "application/json" });
        return res.end(JSON.stringify(reply));
      }
      if (typeof body.system === "string" && body.system.includes("vocabulary collection")) {
        const { status, body: reply } = namingAnswer(body.model, content);
        res.writeHead(status, { "content-type": "application/json" });
        return res.end(JSON.stringify(reply));
      }
      if (typeof body.system === "string" && body.system.includes("vocabulary on a topic")) {
        const { status, body: reply } = generateAnswer(body.model, content);
        res.writeHead(status, { "content-type": "application/json" });
        return res.end(JSON.stringify(reply));
      }
      if (typeof body.system === "string" && body.system.includes("vocabulary from a PDF")) {
        const { status, body: reply } = pdfAnswer(body.model, content);
        const send = () => {
          if (res.destroyed) return;
          res.writeHead(status, { "content-type": "application/json" });
          res.end(JSON.stringify(reply));
        };
        return content.includes("STUB:pdf-slow") ? setTimeout(send, 2000) : send();
      }
      if (typeof body.system === "string" && body.system.includes("topical groups")) {
        const { status, body: reply } = groupingAnswer(body.model, content);
        res.writeHead(status, { "content-type": "application/json" });
        return res.end(JSON.stringify(reply));
      }
      const learn = typeof body.system !== "string" ? undefined
        : body.system.includes("data for vocabulary exercises") ? learnDataAnswer
        : body.system.includes("check a learner's") ? learnCheckAnswer
        : body.system.includes("English conversation partner") ? learnTalkAnswer
        : body.system.includes("conversation topics") ? learnTopicsAnswer
        : body.system.includes("one short friendly reaction") ? reactionAnswer : undefined;
      if (learn) {
        const { status, body: reply } = learn(body.model, content, body.system);
        const send = () => {
          if (res.destroyed) return;
          res.writeHead(status, { "content-type": "application/json" });
          res.end(JSON.stringify(reply));
        };
        return content.includes("STUB:slow") ? setTimeout(send, 2000) : send();
      }
      if (typeof body.system === "string" && body.system.includes("image generator")) {
        const count = (content.match(/^\d+\. /gm) ?? []).length;
        const text = content.includes("STUB:badjson")
          ? "Here is a lovely picture of the story, no JSON."
          : JSON.stringify({ character: "a young adult with short dark hair, a blue jacket, and a backpack", scenes: Array.from({ length: count }, (_, i) => `scene number ${i + 1}`) });
        res.writeHead(200, { "content-type": "application/json" });
        return res.end(JSON.stringify(message(body.model, text)));
      }
      // A subtitle import: the scenario is the first word of the <words> JSON block.
      const wordsBlock = content.match(/^<words>\n(.*)\n<\/words>/);
      const firstLine = wordsBlock ? (JSON.parse(wordsBlock[1])[0]?.word ?? "") : content.split("\n")[0];
      const slow = firstLine.match(/^STUB:slow:(\d+)$/);
      const { status, body: reply } = answer(body.model, slow ? "" : firstLine);
      const send = () => {
        if (res.destroyed) return;
        res.writeHead(status, { "content-type": "application/json" });
        res.end(JSON.stringify(reply));
      };
      slow ? setTimeout(send, Number(slow[1])) : send();
    });
  });
  return new Promise((resolve) => {
    server.listen(0, "127.0.0.1", () => {
      const url = `http://127.0.0.1:${server.address().port}/`;
      resolve({ url, close: () => server.close() });
    });
  });
}
