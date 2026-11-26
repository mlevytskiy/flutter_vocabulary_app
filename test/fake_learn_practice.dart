import 'package:flutter_vocabulary_app/core/providers.dart';

/// Learn settings set to Talk with AI after the cards (gap-read): for the
/// tests of the flow's Talk path, written before the exercises became the
/// default. Never reads preferences.
class TalkPractice extends LearnPracticeNotifier {
  @override
  Future<void> get loaded async {}

  @override
  LearnPractice build() => LearnPractice.talk;
}

/// The override that pins the practice to Talk.
final talkPracticeOverride = learnPracticeProvider.overrideWith(TalkPractice.new);

/// Learn settings left on the exercises (the default); never reads
/// preferences.
class ExercisesPractice extends LearnPracticeNotifier {
  @override
  Future<void> get loaded async {}

  @override
  LearnPractice build() => LearnPractice.exercises;
}
