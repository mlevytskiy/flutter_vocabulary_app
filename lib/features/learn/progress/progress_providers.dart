import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/providers.dart';
import 'activity.dart';
import 'learning_progress.dart';

part 'progress_providers.g.dart';

/// The day the progress counts are for; tests pin it.
final progressClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The progress of collection [collectionId]; null while loading or when it
/// is gone (learning-progress, owner 2026-11-26).
@riverpod
Progress? collectionProgressOf(Ref ref, String collectionId) {
  final data = ref.watch(learningDataProvider).value;
  if (data == null) return null;
  final c = data.collections.where((c) => c.collectionId == collectionId).firstOrNull;
  return c == null ? null : collectionProgress(c, ref.watch(progressClockProvider)());
}

/// The progress of folder [folderId] and everything below it; null while
/// loading.
@riverpod
Progress? folderProgressOf(Ref ref, String folderId) {
  final data = ref.watch(learningDataProvider).value;
  if (data == null) return null;
  return folderProgress(folderId, data.collections, data.folders, ref.watch(progressClockProvider)());
}

/// The tiles' progress lines (Collections settings' "Show learning
/// progress"): the share known of every collection and folder by id; null
/// while the setting is off or the data loads.
@riverpod
({Map<String, double> collections, Map<String, double> folders})? tileProgress(Ref ref) {
  if (!ref.watch(showLearningProgressProvider)) return null;
  final data = ref.watch(learningDataProvider).value;
  if (data == null) return null;
  final now = ref.watch(progressClockProvider)();
  return (
    collections: {for (final c in data.collections) c.collectionId: collectionProgress(c, now).share},
    folders: {
      for (final f in data.folders) f.folderId: folderProgress(f.folderId, data.collections, data.folders, now).share,
    },
  );
}

/// The open folder of "Learning now"'s All Collections part (owner
/// 2026-11-27): the same levels as the Collections screen, opened on their
/// own so the two screens never move each other.
@riverpod
class LearningNowFolder extends _$LearningNowFolder {
  @override
  String? build() => null;

  /// Opens [folderId]; null is the top level.
  void open(String? folderId) => state = folderId;
}

/// The activity grid of the root of Learning progress (learning-reminders,
/// variant A): the answers of the last [activityWeeks] weeks from the review
/// log, imported logs left out. Read again whenever the collections change
/// (an answer writes its box too).
@riverpod
Future<Activity> learningActivity(Ref ref) async {
  ref.watch(learningDataProvider);
  final now = ref.watch(progressClockProvider)();
  try {
    final store = await ref.watch(collectionStoreProvider.future);
    return buildActivity(await store.reviewWordsSince(activityStart(now)), now);
  } catch (_) {
    // No store (a widget test without one): an empty grid.
    return buildActivity(const [], now);
  }
}
