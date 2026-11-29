# Tracker — clone-shared-collection

> Status of every task in the epic. `implement` updates `done` as it commits each task.
> States: `todo` · `in_progress` · `blocked` · `review` · `done`.

| # | Task | Layer | Owner | Estimate | Blocked by | Status |
|---|---|---|---|---|---|---|
| T01 | [Promote the page-details migration as 0013](./t01-page-details-migration.md) | migration | Maksym | S | — | todo |
| T02 | [Keep the phone's row ids and store the new fields on publish, republish and append](./t02-worker-publish-row-ids-and-details.md) | ports | Maksym | M | T01 | todo |
| T03 | [Answer the change feed without a cursor with the whole page](./t03-worker-feed-full-read.md) | ports | Maksym | M | T01 | todo |
| T04 | [Draw the QR code on the shared page and open the large QR view](./t04-page-qr-code.md) | ui | Maksym | M | — | todo |
| T05 | [Show the description, tags, sentences and film origins on the shared page](./t05-page-read-only-details.md) | ui | Maksym | S | T01, T04 | todo |
| T06 | [Serve the app-link files and add "Open in the mobile app" to the page](./t06-app-links-and-open-in-app.md) | ports | Maksym | M | T04 | todo |
| T07 | [Add the original-page fields to WordCollection and keep them on autosave](./t07-original-page-fields.md) | domain | Maksym | S | — | todo |
| T08 | [Accept only this app's shared page links and take the page id](./t08-shared-page-link.md) | domain | Maksym | S | — | todo |
| T09 | [Read the shared page and its feed into a page snapshot](./t09-shared-page-client.md) | infra | Maksym | M | T08 | todo |
| T10 | [Make the clone in one transaction and fetch its pictures](./t10-clone-maker.md) | app | Maksym | M | T07, T09 | todo |
| T11 | [Publish row ids and the new fields, and warn that they become public](./t11-publish-details-and-share-warning.md) | app | Maksym | S | — | todo |
| T12 | [Diff the base, the page and the learner's words into change lines](./t12-clone-merge.md) | domain | Maksym | M | T09 | todo |
| T13 | [Watch the current clone's original page about every 10 seconds](./t13-original-page-watcher.md) | app | Maksym | M | T07, T09, T10, T12 | todo |
| T14 | [Hand links and scans to a pending scan, and open the app from page links](./t14-pending-scan-and-deep-links.md) | wiring | Maksym | M | T08 | todo |
| T15 | [Add "Scan QR code" to the menu and build the scanner page](./t15-scan-qr-screen.md) | ui | Maksym | M | T08, T14 | todo |
| T16 | [Open a pending scan: "Opening shared list…" and "Already in your collections"](./t16-open-shared-list.md) | ui | Maksym | M | T07, T09, T14 | todo |
| T17 | [Build the "Add to my collections" sheet with its folder choice](./t17-add-clone-sheet.md) | ui | Maksym | M | T10, T16 | todo |
| T18 | [Show the change snackbar and the page-gone notice on any screen](./t18-change-snackbar.md) | ui | Maksym | S | T13, T16, T19 | todo |
| T19 | [Build the Update list and Take changes](./t19-update-list.md) | ui | Maksym | M | T07, T12 | todo |
| T20 | [Show the original page in the collection details](./t20-details-original-page-row.md) | ui | Maksym | S | T07 | todo |

**Total:** 20 tasks, ~16.5 person-days.
