---
status: built
owner: Maksym
updated_at: "2026-11-27"
---

# Learning activity and reminder — spec

Owner decisions of 2026-11-27, design page https://claude.ai/artifact/X7y9ZzFjUDZEJusTmxRZp4
(variant A for the activity grid, R1 for the reminder page). Builds on fsrs-statuses (the review
log and the 04:00 learning day).

## 1. Activity grid (root of Learning progress only)

- Shown above "Current collection" at the root level of Learning progress; hidden inside a folder.
- "You learned on N days in the last 6 months." — N = learning days in the grid with at least one
  answer. A bell button sits at the end of this sentence (inline, no extra row).
- "Streak now: X days. Best: Y days." — X counts days in a row with answers up to today; a today
  without answers yet does not break it. Y is the longest run inside the grid.
- 26 weeks × 7 days, Monday first, the last column holding today; month labels above, Mon/Wed/Fri
  beside. One box = one learning day (starts at 04:00, `learningDayStart`).
- Colour = cards answered that day, from `ReviewLog` (imported logs left out): none, 1–9, 10–24,
  25–49, 50+, stepping from `surfaceContainerHighest` to `primary`.
- A tap on a box shows "Thu, 26 Nov: 34 cards" under the grid (minutes are left out while
  `durationMs` is always 0). Less → More legend.
- Data: `CollectionStore.reviewTimesSince` → `learningActivityProvider` (re-read whenever the
  collections change).

## 2. Learning reminder page (R1, `LearningReminderRoute`, `/reminder`)

Opened from the bell. Edits a copy; Save stores it (shared_preferences `learning_reminder`, one
JSON value, no model) and sets the reminders again.

- "How long do you want to learn a day?" 5/10/15/20/30 min — used in the notification's title and
  as the calendar event's length only.
- "Remind me to learn" switch; turning it on asks for the notification permission (a snackbar says
  how to turn them on when refused).
- Time (time picker) + Morning 08:00 / Lunch 13:00 / Evening 19:30; days M–S.
- "Remind me again if I ignore it": again after 15/30/60 min, at most 1/2/3 more times; "Next ones:
  20:00, 20:30."
- "You will see": "Time for N minutes of English" / "Your words are waiting for a review."
- "Add to Google Calendar" (§4).

## 3. Scheduling

- The day is done after one answer in a learning session (owner: one Learn session a day is
  enough, no setting). Every `updateWithLogs` that appends a log fires
  `CollectionStore.reviewsWritten`; `ReminderService` then sets the reminders again, leaving out
  every reminder (and repeat) of today's learning day.
- Reminders are set 7 days ahead as one-off notifications (the day's one plus its repeats), at most
  60 pending (iOS keeps 64). They are set again on app start, on Save and after every answer.
- Android: exact alarms when the phone allows them (`SCHEDULE_EXACT_ALARM`, no prompt), else
  inexact while idle. Reboots keep them (boot receiver).

## 4. Google Calendar

No API and no sign-in: `url_launcher` opens
`https://calendar.google.com/calendar/render?action=TEMPLATE` with "Learn English", the next
occurrence (local time, the goal's length) and `RRULE:FREQ=DAILY` or
`RRULE:FREQ=WEEKLY;BYDAY=…`. A bottom sheet confirms first and says calendar reminders ring even on
days already learned and change only in Google Calendar.

## 5. Assumptions

1. One-off notifications are set at absolute UTC moments, so no device time-zone lookup
   (`flutter_timezone`) is needed; being set again at least daily keeps them right across a
   daylight-saving change.
2. The notification's text is fixed ("Your words are waiting for a review.") rather than a due
   count, which would be stale by the time it shows.
3. Exact-alarm permission is not asked for; without it Android delivers close to the time.

## 6. Open

- A tap on a notification opens the app where it was; it does not open Learn.
- Minutes per day (and "day done when the goal is reached") wait for real answer times.
- On-device check: permission prompt, delivery, reboot, the calendar link in the Google Calendar
  app.
