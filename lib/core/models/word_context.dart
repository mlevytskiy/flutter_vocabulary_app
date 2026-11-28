import 'package:isar_community/isar.dart';

import 'word_origin.dart';

part 'word_context.g.dart';

/// A row's context: the sentence showing its word in use and what belongs to
/// that sentence (gap-read word forms, owner Maksym 2026-11-28). Embedded in
/// `WordPair.wordContext`; the row's old flat fields (`context`,
/// `contextKind`, `contextTried`, `sentenceTranslation`,
/// `sentenceTranslationOf`) were moved in here once by `CollectionStore`, and
/// `WordPair` still reads and writes them under those names.
@embedded
class WordContext {
  /// The sentence; '' when there is none yet.
  String text = '';

  /// What [text] holds. Stored by name.
  @Enumerated(EnumType.name)
  ContextKind kind = ContextKind.none;

  /// True once the context backfill has tried this row, found or not, so it
  /// is not asked again (word-context ADR-0001).
  bool tried = false;

  /// The row's word as [text] writes it, whole ("came it up" for "come up",
  /// "drove" for "drive"): where the Learn gap goes and what its chip says.
  /// Null while not known; cleared when [text] changes (`WordPair.context`).
  String? form;

  /// The learner's own Ukrainian translation of [translationOf] (the sentence
  /// the Learn read card shows), typed with "Edit translation" (squirrel edit
  /// translation, owner 2026-11-27); used in place of Google's while that
  /// sentence is still the word's sentence.
  String? translation;
  String? translationOf;

  WordContext();

  WordContext copy() => WordContext()
    ..text = text
    ..kind = kind
    ..tried = tried
    ..form = form
    ..translation = translation
    ..translationOf = translationOf;

  /// Whether this holds anything at all.
  @ignore
  bool get isBlank =>
      text.isEmpty && kind == ContextKind.none && !tried && form == null && translation == null && translationOf == null;
}
