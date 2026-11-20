// The Rules a PDF import starts with and "Reset to default" puts back
// (words-from-pdf spec AC-10).
const pdfDefaultRules = 'Pick English words and phrases worth learning for a Ukrainian speaker at my level. '
    'First take the vocabulary the material itself teaches, even if it is easy: words and phrases on a vocabulary page '
    '(its title may say New vocabulary, Key words, Glossary or Word list), ones given with definitions or translations, '
    'ones used in gap-fill, matching or discussion tasks, and phrases repeated across several pages. '
    'Then add other useful words above my level. '
    'Keep phrasal verbs, idioms and fixed expressions as one entry, written as in the text (for example "in favour of"). '
    'Skip names, numbers, abbreviations, page numbers and instructions to the reader. '
    'For each entry give a Ukrainian translation that fits the text, a short English definition, '
    'and the sentence where it appears.';

/// Earlier defaults: Rules saved as one of these were never edited by the
/// learner, so they load as the current [pdfDefaultRules] (owner, 2026-11-20:
/// vocabulary pages; owner, 2026-11-21: the material's own vocabulary first).
const pdfPreviousDefaultRules = <String>[
  'Pick English words and short phrases from the text that are worth learning for a Ukrainian speaker at my level. '
      'Some pages may be vocabulary pages: their title says so (for example "New vocabulary", "Vocabulary", '
      '"Key words", "Glossary" or "Word list"). Take every word and phrase listed on such a page first, whatever my level. '
      'Then prefer words above my level that are useful outside this text too. '
      'Skip names of people and places, numbers, abbreviations, headings and page numbers. '
      'Keep phrasal verbs and fixed expressions as one entry (for example "take into account"). '
      'Put the most useful words first. '
      'For each word give a Ukrainian translation that fits how it is used in the text, a short English definition, '
      'and the sentence from the text where it appears.',
  'Pick English words and short phrases from the text that are worth learning for a Ukrainian speaker at my level. '
      'Prefer words above my level that are useful outside this text too. '
      'Skip names of people and places, numbers, abbreviations, headings and page numbers. '
      'Keep phrasal verbs and fixed expressions as one entry (for example "take into account"). '
      'Put the most useful words first. '
      'For each word give a Ukrainian translation that fits how it is used in the text, a short English definition, '
      'and the sentence from the text where it appears.',
];
