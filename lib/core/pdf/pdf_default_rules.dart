// The Rules a PDF import starts with and "Reset to default" puts back
// (words-from-pdf spec AC-10).
const pdfDefaultRules =
    'Pick English words and short phrases from the text that are worth learning for a Ukrainian speaker at my level. '
    'Some pages may be vocabulary pages: their title says so (for example "New vocabulary", "Vocabulary", '
    '"Key words", "Glossary" or "Word list"). Take every word and phrase listed on such a page first, whatever my level. '
    'Then prefer words above my level that are useful outside this text too. '
    'Skip names of people and places, numbers, abbreviations, headings and page numbers. '
    'Keep phrasal verbs and fixed expressions as one entry (for example "take into account"). '
    'Put the most useful words first. '
    'For each word give a Ukrainian translation that fits how it is used in the text, a short English definition, '
    'and the sentence from the text where it appears.';

/// Earlier defaults: Rules saved as one of these were never edited by the
/// learner, so they load as the current [pdfDefaultRules] (owner, 2026-11-20:
/// vocabulary pages).
const pdfPreviousDefaultRules = <String>[
  'Pick English words and short phrases from the text that are worth learning for a Ukrainian speaker at my level. '
      'Prefer words above my level that are useful outside this text too. '
      'Skip names of people and places, numbers, abbreviations, headings and page numbers. '
      'Keep phrasal verbs and fixed expressions as one entry (for example "take into account"). '
      'Put the most useful words first. '
      'For each word give a Ukrainian translation that fits how it is used in the text, a short English definition, '
      'and the sentence from the text where it appears.',
];
