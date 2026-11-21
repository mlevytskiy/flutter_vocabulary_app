// What the learner reads when a link import stops (words-from-link sad §8):
// the spec's texts, word for word.

/// The link import's messages (spec AC-05, AC-06, AC-07, AC-08, AC-14, AC-17).
abstract final class LinkImportMessages {
  /// AC-05: not a public http(s) address, or a redirect (or page
  /// navigation) to one.
  static const notWebLink = "This link can't be opened. Paste a web link (https://…).";

  /// AC-07: a public link that does not open — a 404 or server error, a
  /// host that does not resolve, an unknown content type, a failed page
  /// load or an error while opening (orchestrator for the owner, 2026-11-21).
  static const cannotOpen = "This link can't be opened. Check it and try again.";

  /// AC-06: a Google file not shared "Anyone with the link".
  static const notShared =
      "This file isn't shared with 'Anyone with the link'. Share it that way, or download it and use From PDF.";

  /// AC-07: a download over 50 MB.
  static const tooLarge = 'This file is too large. The largest accepted is 50 MB.';

  /// AC-07: a page with no readable text.
  static const noText = 'No text to read on this page.';

  /// AC-07: not open within 30 s (60 s for a download).
  static const timedOut = 'The link took too long to open. Try again.';

  /// AC-08: a cookie, sign-in, pay or "checking your browser" wall.
  static const wall = 'This page blocks reading. Open it in a browser, or download it.';

  /// AC-14: a link PDF that can no longer be downloaded from Notes.
  static const linkGone = "This link can't be opened any more.";

  /// AC-17: a Drive file that is neither a PDF nor a Google document.
  static const notPdfDrive =
      "This Drive file isn't a PDF or a Google document. Download it as PDF and use From PDF.";

  /// AC-17: a second Drive confirmation step.
  static const driveBlocked = "Can't download this Drive file. Download it and use From PDF.";

  /// words-from-table AC-06: a Google Sheet not shared "Anyone with the
  /// link", or a published sheet link that no longer opens.
  static const sheetNotShared =
      "This sheet isn't shared with 'Anyone with the link'. Share it that way and try again.";

  /// words-from-table AC-07: an Excel file.
  static const excel = 'This is an Excel file. Save it as Google Sheets or CSV and share that link.';

  /// words-from-table AC-07: a table download over 5 MB.
  static const tableTooLarge = 'This table is too large. The largest accepted is 5 MB.';

  /// words-from-table AC-07: a table with no rows.
  static const noRows = 'No rows to read in this table.';
}
