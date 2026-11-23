---
status: Draft
owner: "Maksym (learner, app owner), 2026-11-23"
reviewers: ["Tech Lead"]
updated_at: "2026-11-23"
feature_size: "S"
---

# Spec — words-from-ai (Add new word · Generate words with AI)

> **Builds on:** [words-from-pdf](../words-from-pdf/spec.md) (results dialog, progress dialog, allowance pattern) · speed dial `lib/features/words/widgets/words_speed_dial.dart`

## 1. Context

The Words screen's + speed dial only imports words from somewhere (photo, subtitles, PDF, web link, Quizlet). Typing a word means finding the blank row at the end of a long list, and there is no way to get words on a topic when there is no material.

Decisions (owner, 2026-11-23):
- Two new speed-dial items at the top, nearest the + button: **Add new word** (pencil) and **Generate words with AI** (sparkle), each with its own new `AppDecor` colour slot in every theme.
- A short spec and a direct build, no full SDD pipeline.
- The AI dialog asks for the topic, how many words (1–50, default 10) and the level (A1–C2, preset from the PDF import's level).
- AI generation has its own allowance on the Worker (same limits as PDF imports: 10 per address per 10 minutes, 20 per UTC day in all), counted apart from PDF imports.

## 2. Goals

- One tap puts the cursor in an empty Word field at the end of the list, with the keyboard up.
- A learner gets a list of new words on any topic, with translations, and keeps the ones they want, exactly as after a PDF import.

## 3. Non-goals

- No new source in Notes for generated words, no new domain model, no new package.
- The topic and count are not remembered between imports (the level is, through the PDF import's level).

## 4. User stories

- US-01: As a learner, I add a word without scrolling to the end of my list.
- US-02: As a learner, I ask the AI for N words on a topic at my level and add the ones I keep.

## 5. Acceptance criteria

### AC-01 (US-01) — happy
**Given** the Words screen **When** the learner taps + then **Add new word** **Then** the list scrolls to the blank row at its end (one is added if the last row has a word), its Word field takes focus and the keyboard shows.

### AC-02 (US-02) — happy
**Given** the Words screen **When** the learner taps + then **Generate words with AI** **Then** a dialog "Generate words with AI" opens with a Topic field (empty, at most 200 characters), "How many words" (1–50, default 10), "My English level" (A1–C2, the PDF import's level), Close and Generate; Generate is enabled only with a topic and a count in range.

### AC-03 (US-02) — happy
**Given** the dialog filled in **When** the learner taps Generate **Then** a progress dialog "Generating words…" with Cancel shows while the Worker's `POST /words/generate` runs, then the results dialog (the PDF one) named after the topic with the model · time · cost line lists the words with their Ukrainian translation, English definition and an example sentence; the learner removes what they don't want and Done adds the rest at the end of the list; each added row keeps the example as its context, marked as written by the AI.

### AC-04 (US-02) — edge
**Given** words the collection already holds **When** words are generated **Then** they are sent to the Worker, which never returns them, and the app never adds a word twice.

### AC-05 (US-02) — error
**Given** a failure **When** generating **Then** the progress dialog closes and a message says what happened: too many generations ("Too many AI word lists. Wait a few minutes and try again."), timeout, no connection, or "The words couldn't be generated. Try again from the + button."; Cancel says nothing and adds nothing. Every Generate that reaches the AI counts toward the allowance.

### AC-06 (US-02) — cross-context
**Given** another collection was opened while generating **When** Done **Then** the words go to the collection Generate started in.

## 6. Non-functional

- The topic is data, fenced in the prompt; it is never logged (logs carry counts only).
- `POST /words/generate` is secret-gated and rate-limited like every non-public route; the body is at most 64 KB.
- Model: the PDF import's (`claude-sonnet-5`); output budget 250 tokens a word + 1 000.

## 7. Metrics / KPIs

N/A — owner, 2026-11-23.
