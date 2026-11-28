import '../models/word_pair.dart';
import 'word_forms.dart';

/// Fills each row's `WordContext.form` from its context by the rules
/// ([formIn]: endings, spelling changes, irregular verbs, split phrases), no
/// AI (gap-read word forms, owner Maksym 2026-11-28). A form the context
/// still holds is kept, whoever wrote it (the AI's too); a stale one is
/// found again, or dropped when the rules find nothing (Learn then asks the
/// AI, in the background). Runs on every store write. Returns whether
/// anything changed.
bool fillContextForms(Iterable<WordPair> rows) {
  var changed = false;
  for (final w in rows) {
    final text = w.context;
    final form = w.contextForm;
    if (text.trim().isEmpty || w.word.trim().isEmpty) {
      if (form != null) {
        w.contextForm = null;
        changed = true;
      }
      continue;
    }
    if (form != null && placesOf(text, form).isNotEmpty) continue;
    final found = formIn(text, w.word);
    if (found != form) {
      w.contextForm = found;
      changed = true;
    }
  }
  return changed;
}

/// Whether [row] has a context the rules could not read: Learn asks the AI
/// where its word stands there ("locate").
bool needsLocatedForm(WordPair row) =>
    row.context.trim().isNotEmpty && row.word.trim().isNotEmpty && row.contextForm == null;
