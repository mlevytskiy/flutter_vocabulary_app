/// A word's learning status (fsrs-statuses, owner 2026-11-27), cached on its
/// `WordBox` and worked out by `computeStatus` after every review. New values
/// are only appended: the box stores the name.
enum WordStatus { newWord, notLearned, learned, fullyLearned, mastered }
