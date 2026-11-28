import 'dart:convert';

import 'package:isar_community/isar.dart';

import 'translation_result.dart';
import 'word_context.dart';
import 'word_origin.dart';

part 'word_pair.g.dart';

/// One row of the word list. Embedded inside [WordCollection] — Isar has no separate
/// collection for it, so a row only ever exists as part of the session it was
/// collected in.
@embedded
class WordPair {
  String word;
  String translation;

  /// Drives the dots button next to the Translation field: solid once a
  /// translate brought a dictionary block back. See `docs/lightning_icon_rules.md`.
  bool hasTranslationOptions;

  /// The dots popup's body, stored as JSON rather than as an embedded object:
  /// this is Google's shape, and a string survives Google changing it.
  String? translationOptionsJson;

  bool wordMarkedFilled;
  bool translationMarkedFilled;

  /// English explanation of the word (definition-mode). Shown, exported and
  /// published only when the word detail mode includes definitions, but always
  /// kept: changing the mode never deletes it.
  String definition;

  /// The dictionary senses already fetched for this row, as JSON — reused by
  /// the definition dots popup without a second lookup (ADR-0003). Dropped when
  /// the Word changes, like [translationOptionsJson].
  String? definitionOptionsJson;

  bool definitionMarkedFilled;

  /// The `SessionSource.id` of the photo this row was recognised from; null for
  /// a typed row and for every row saved before good-looking-web (AC-25, AC-26).
  /// Editing the row keeps it; clearing the row drops it.
  String? sourceId;

  /// A UUID that stays with this row for good, so a word group can name its
  /// rows and follow them through edits and deletions (mnemonic-story AC-17,
  /// ADR-0003). Empty only on a row not stored yet and on rows saved before
  /// mnemonic-story; `CollectionStore` fills it in once.
  String rowId;

  /// Where the word came from (word-context AC-01, ADR-0001). Not a
  /// constructor argument: every new row starts with the defaults, and a copy
  /// carries a copy of it.
  WordOrigin origin = WordOrigin();

  /// The row's context: its sentence and what belongs to it (gap-read word
  /// forms, owner Maksym 2026-11-28). Read and written through [context],
  /// [contextKind], [contextTried], [contextForm], [sentenceTranslation] and
  /// [sentenceTranslationOf].
  WordContext wordContext = WordContext();

  /// A sentence showing the word in use; '' when there is none yet. A new
  /// sentence drops the old one's [contextForm].
  @ignore
  String get context => wordContext.text;
  set context(String value) {
    if (value != wordContext.text) wordContext.form = null;
    wordContext.text = value;
  }

  /// What [context] holds.
  @ignore
  ContextKind get contextKind => wordContext.kind;
  set contextKind(ContextKind value) => wordContext.kind = value;

  /// True once the context backfill has tried this row, found or not, so it
  /// is not asked again (word-context ADR-0001).
  @ignore
  bool get contextTried => wordContext.tried;
  set contextTried(bool value) => wordContext.tried = value;

  /// The learner's own translation of [sentenceTranslationOf]
  /// ([WordContext.translation]).
  @ignore
  String? get sentenceTranslation => wordContext.translation;
  set sentenceTranslation(String? value) => wordContext.translation = value;
  @ignore
  String? get sentenceTranslationOf => wordContext.translationOf;
  set sentenceTranslationOf(String? value) => wordContext.translationOf = value;

  /// The word as [context] writes it ([WordContext.form]).
  @ignore
  String? get contextForm => wordContext.form;
  set contextForm(String? value) => wordContext.form = value;

  /// The context fields as stored before [wordContext] (their stored names
  /// pinned); `CollectionStore` moves them into [wordContext] once and empties
  /// them. Nothing else reads them.
  @Name('context')
  String legacyContext = '';
  @Name('contextKind')
  @Enumerated(EnumType.name)
  ContextKind legacyContextKind = ContextKind.none;
  @Name('contextTried')
  bool legacyContextTried = false;
  @Name('sentenceTranslation')
  String? legacySentenceTranslation;
  @Name('sentenceTranslationOf')
  String? legacySentenceTranslationOf;

  /// Whether the old flat context fields still hold something.
  @ignore
  bool get hasLegacyContext =>
      legacyContext.isNotEmpty ||
      legacyContextKind != ContextKind.none ||
      legacyContextTried ||
      legacySentenceTranslation != null ||
      legacySentenceTranslationOf != null;

  /// Moves the old flat context fields into [wordContext] (where it is still
  /// blank) and empties them. Returns whether anything changed.
  bool moveLegacyContext() {
    if (!hasLegacyContext) return false;
    if (wordContext.isBlank) {
      wordContext
        ..text = legacyContext
        ..kind = legacyContextKind
        ..tried = legacyContextTried
        ..translation = legacySentenceTranslation
        ..translationOf = legacySentenceTranslationOf;
    }
    legacyContext = '';
    legacyContextKind = ContextKind.none;
    legacyContextTried = false;
    legacySentenceTranslation = null;
    legacySentenceTranslationOf = null;
    return true;
  }

  WordPair({
    this.word = '',
    this.translation = '',
    this.hasTranslationOptions = false,
    this.translationOptionsJson,
    this.wordMarkedFilled = false,
    this.translationMarkedFilled = false,
    this.definition = '',
    this.definitionOptionsJson,
    this.definitionMarkedFilled = false,
    this.sourceId,
    this.rowId = '',
    String context = '',
    ContextKind contextKind = ContextKind.none,
    bool contextTried = false,
    String? sentenceTranslation,
    String? sentenceTranslationOf,
    String? contextForm,
  }) {
    wordContext
      ..text = context
      ..kind = contextKind
      ..tried = contextTried
      ..form = contextForm
      ..translation = sentenceTranslation
      ..translationOf = sentenceTranslationOf;
  }

  @ignore
  TranslationResult? get translationOptions {
    if (translationOptionsJson == null) return null;
    try {
      final json = jsonDecode(translationOptionsJson!) as Map<String, dynamic>;
      return TranslationResult.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  set translationOptions(TranslationResult? value) {
    if (value == null) {
      translationOptionsJson = null;
    } else {
      translationOptionsJson = jsonEncode(value.toJson());
    }
  }

  factory WordPair.fromJson(Map<String, dynamic> json) => WordPair(
        word: json['word'] as String? ?? '',
        translation: json['translation'] as String? ?? '',
        hasTranslationOptions: json['hasTranslationOptions'] as bool? ?? false,
        translationOptionsJson: json['translationOptionsJson'] as String?,
        wordMarkedFilled: json['wordMarkedFilled'] as bool? ?? false,
        translationMarkedFilled: json['translationMarkedFilled'] as bool? ?? false,
        definition: json['definition'] as String? ?? '',
        definitionOptionsJson: json['definitionOptionsJson'] as String?,
        definitionMarkedFilled: json['definitionMarkedFilled'] as bool? ?? false,
        sourceId: json['sourceId'] as String?,
        rowId: json['rowId'] as String? ?? '',
        context: json['context'] as String? ?? '',
        contextKind: ContextKind.values.asNameMap()[json['contextKind']] ??
            ContextKind.none,
        contextTried: json['contextTried'] as bool? ?? false,
        sentenceTranslation: json['sentenceTranslation'] as String?,
        sentenceTranslationOf: json['sentenceTranslationOf'] as String?,
        contextForm: json['contextForm'] as String?,
      )..origin = json['origin'] is Map<String, dynamic>
          ? WordOrigin.fromJson(json['origin'] as Map<String, dynamic>)
          : WordOrigin();

  Map<String, dynamic> toJson() => {
        'word': word,
        'translation': translation,
        'hasTranslationOptions': hasTranslationOptions,
        'translationOptionsJson': translationOptionsJson,
        'wordMarkedFilled': wordMarkedFilled,
        'translationMarkedFilled': translationMarkedFilled,
        'definition': definition,
        'definitionOptionsJson': definitionOptionsJson,
        'definitionMarkedFilled': definitionMarkedFilled,
        'sourceId': sourceId,
        'rowId': rowId,
        'origin': origin.toJson(),
        'context': context,
        'contextKind': contextKind.name,
        'contextTried': contextTried,
        'sentenceTranslation': sentenceTranslation,
        'sentenceTranslationOf': sentenceTranslationOf,
        'contextForm': contextForm,
      };

  /// A verbatim copy — used when writing to / reading from the store so the
  /// stored object and the one the screen holds never share a reference.
  WordPair copy() => WordPair(
        word: word,
        translation: translation,
        hasTranslationOptions: hasTranslationOptions,
        translationOptionsJson: translationOptionsJson,
        wordMarkedFilled: wordMarkedFilled,
        translationMarkedFilled: translationMarkedFilled,
        definition: definition,
        definitionOptionsJson: definitionOptionsJson,
        definitionMarkedFilled: definitionMarkedFilled,
        sourceId: sourceId,
        rowId: rowId,
        context: context,
        contextKind: contextKind,
        contextTried: contextTried,
        sentenceTranslation: sentenceTranslation,
        sentenceTranslationOf: sentenceTranslationOf,
        contextForm: contextForm,
      )
        ..origin = origin.copy()
        // A row not moved yet keeps its old fields, so a store write of the
        // copy loses nothing.
        ..legacyContext = legacyContext
        ..legacyContextKind = legacyContextKind
        ..legacyContextTried = legacyContextTried
        ..legacySentenceTranslation = legacySentenceTranslation
        ..legacySentenceTranslationOf = legacySentenceTranslationOf;

  @ignore
  bool get isEmpty =>
      word.trim().isEmpty &&
      translation.trim().isEmpty &&
      definition.trim().isEmpty;

  /// A row counts as filled — listed, exported and published — when it has a
  /// word plus a translation or a definition, whatever the word detail mode
  /// (spec AC-12). Mode-independent on purpose: switching modes must never make
  /// rows appear or disappear.
  @ignore
  bool get isFilled =>
      word.trim().isNotEmpty &&
      (translation.trim().isNotEmpty || definition.trim().isNotEmpty);
  @ignore
  bool get isValid => word.trim().isNotEmpty && translation.trim().isNotEmpty;
}
