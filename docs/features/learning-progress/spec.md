---
status: draft
owner: Maksym
updated_at: "2026-11-26"
---

# Learning progress — spec

Owner decisions of 2026-11-26 (proposal pages "Learning Progress Proposal" and "Progress Page
Variants", variant 3 chosen; the first, busier proposal was rejected as overwhelming).
Builds on learn-session (the size card, sentence cards and recall cards).

## 1. Spaced repetition

Progress comes from the Leitner boxes the app already keeps (`WordCollection.boxes`): a word
moves up at most one box a day, and reviews come 1, 2, 4, 8 and 16 days apart. A collection can
never be learned in one sitting.

New field: `WordBox.lastRating` — the last self-check button pressed for the word: `''` (never
rated in a self-check), `dontRemember`, `hard`, `medium`, `easy`. Written by every rating
(`rateBox`) and by the older exercise sessions (`applySession`: a clean word counts as `medium`,
a missed word as `dontRemember`).

- **Know**: `lastRating` is `medium` or `easy`. A box written before this field (`''`) counts as
  known when its box is 2 or higher.
- **Know very well**: `lastRating` is `easy` and the box is 2 or higher (box 2 is reached only by
  an Easy on a later day than the first rating: the word came back after a pause and was known
  at once).

## 2. Progress page (collection and folder)

Variant 3, "two sentences":

- `You know 13 of 38 words.` (display font, the number pair in primary)
- `And 4 of these 13 I know you know very well.` (smaller, same style) — hidden when 0
- one thin progress bar: known ÷ all words to learn
- `7 are waiting for a review today.` (muted) — hidden when 0
- a Learn button at the bottom

A folder page counts every word to learn in the folder and its subfolders, then lists one row per
collection or subfolder: name, a thin bar, and "N today" when words are due; a collection never
learned shows greyed with "not started". A row opens that collection's page.

Opened from (owner 2026-11-26): a tap on the current collection's progress line on the Words
screen (the main screen); the collection's / folder's details sheet; a row of "Learning now".
A tap on a tile's progress line on the Collections screen does NOT open it for now (owner: a
better approach for the Collections screen comes later); the tile's tap keeps its current
behaviour.

## 3. "Learning now" (side menu)

A side-menu item "Learning now" opens a page in two parts (owner 2026-11-27, replacing the first
list of learned collections):

1. **Current collection: <name>** with the thin progress bar under it; a tap opens its progress
   page. While a folder is open in part 2, this part shows that folder instead: its name as the
   title, its progress (everything in it and its subfolders), and a tap opens the folder's page.
2. **All Collections:** the Collections screen's grid of folders and collections, each tile with
   a small checkbox just left of its picture (empty border in the pictures' purple) and no source
   badges. A folder tile opens the folder in place (Up and the path above the
   grid); a collection tile opens its progress page. Checked = in learning: its due words may join
   other collections' sessions. Every collection is listed; checking one never learned puts it in
   learning. A folder is checked when every collection in it and in its subfolders is checked;
   its checkbox checks or unchecks all of them (an empty folder's checkbox is disabled). A
   two-icon toggle beside the title (crossed-out bar chart = hidden, bar chart = shown; the chosen one is lit) shows or hides each tile's progress line (shown on open,
   not saved).

Pressing Learn on a collection adds it, checked; unchecking keeps it unchecked. Kept in
shared_preferences (`learn.learning.started`, `learn.learning.off`: collection ids), so no new
model.

## 4. Review words from other collections

A session of collection X adds words from the other checked collections, on top of X's own
words: first their due words, the longest overdue first (fsrs-statuses; mastered words never);
then, when fewer are due than the places (owner Maksym, 2026-11-27, review-new-words), their new
words fill the rest — each collection's words in list order, one collection after the other in
turn. New words count toward the day's limit of new words (`SrsConfig.newWordsPerDay`, all
collections): X's own new words take it first, the added ones only what is left. Unchecked
collections give nothing. The pure rule is `pickReviewWords` in `flow/review_words.dart`. The
number of places:

| X's size | Added words |
|---|---|
| small (≤12) | 2 or 3, picked at random |
| middle (13–25) | 4 |
| big (26–59) | 5 |
| extra big (60+) | 6 |

Fewer when fewer are due and no new words are left (or the day's limit is used up); none when
no other collection is checked. They go through the sentence cards and recall cards like X's
words; a rating moves the word in its own collection (with its review log). Their recall card
shows "from <collection name>" in small muted text and is drawn on "Ivory paper", both sides
(`AppDecor.reviewCard` / `reviewCardBorder`).

## 5. Tiles on the Collections screen

Collections settings gets a switch "Show learning progress", off by default. On: every
collection and folder tile shows a thin progress line under its picture (the same known ÷ all
bar), and the name moves below the line. Off: tiles stay as today.

The Words screen shows the current collection's progress line under its title, only while the
switch is on.

A review word's "from <collection>" line sits under "Tap to flip" on the recall card's front,
bodySmall in `muted` (owner 2026-11-26: "let's try this approach").

## Open

- §2 says the progress page opens from "the folder's details sheet", but folders have no details
  sheet (only collections have one, opened from the Words screen's edit button). Built: the
  collection details sheet's "Learning progress" row; the folder page opens only from a parent
  folder's page rows. Where a folder's page opens from is for the owner to decide (with the
  "better approach for the Collections screen").
