// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'progress_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The progress of collection [collectionId]; null while loading or when it
/// is gone (learning-progress, owner 2026-11-26).

@ProviderFor(collectionProgressOf)
final collectionProgressOfProvider = CollectionProgressOfFamily._();

/// The progress of collection [collectionId]; null while loading or when it
/// is gone (learning-progress, owner 2026-11-26).

final class CollectionProgressOfProvider
    extends $FunctionalProvider<Progress?, Progress?, Progress?>
    with $Provider<Progress?> {
  /// The progress of collection [collectionId]; null while loading or when it
  /// is gone (learning-progress, owner 2026-11-26).
  CollectionProgressOfProvider._(
      {required CollectionProgressOfFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'collectionProgressOfProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionProgressOfHash();

  @override
  String toString() {
    return r'collectionProgressOfProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<Progress?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Progress? create(Ref ref) {
    final argument = this.argument as String;
    return collectionProgressOf(
      ref,
      argument,
    );
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Progress? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Progress?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CollectionProgressOfProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$collectionProgressOfHash() =>
    r'75bf3644247db55c083e761fbae7f35afbf7861b';

/// The progress of collection [collectionId]; null while loading or when it
/// is gone (learning-progress, owner 2026-11-26).

final class CollectionProgressOfFamily extends $Family
    with $FunctionalFamilyOverride<Progress?, String> {
  CollectionProgressOfFamily._()
      : super(
          retry: null,
          name: r'collectionProgressOfProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// The progress of collection [collectionId]; null while loading or when it
  /// is gone (learning-progress, owner 2026-11-26).

  CollectionProgressOfProvider call(
    String collectionId,
  ) =>
      CollectionProgressOfProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'collectionProgressOfProvider';
}

/// The progress of folder [folderId] and everything below it; null while
/// loading.

@ProviderFor(folderProgressOf)
final folderProgressOfProvider = FolderProgressOfFamily._();

/// The progress of folder [folderId] and everything below it; null while
/// loading.

final class FolderProgressOfProvider
    extends $FunctionalProvider<Progress?, Progress?, Progress?>
    with $Provider<Progress?> {
  /// The progress of folder [folderId] and everything below it; null while
  /// loading.
  FolderProgressOfProvider._(
      {required FolderProgressOfFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'folderProgressOfProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$folderProgressOfHash();

  @override
  String toString() {
    return r'folderProgressOfProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<Progress?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Progress? create(Ref ref) {
    final argument = this.argument as String;
    return folderProgressOf(
      ref,
      argument,
    );
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Progress? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Progress?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is FolderProgressOfProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$folderProgressOfHash() => r'04c35a7a544c31ad2c761694da640c55c35fea0b';

/// The progress of folder [folderId] and everything below it; null while
/// loading.

final class FolderProgressOfFamily extends $Family
    with $FunctionalFamilyOverride<Progress?, String> {
  FolderProgressOfFamily._()
      : super(
          retry: null,
          name: r'folderProgressOfProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// The progress of folder [folderId] and everything below it; null while
  /// loading.

  FolderProgressOfProvider call(
    String folderId,
  ) =>
      FolderProgressOfProvider._(argument: folderId, from: this);

  @override
  String toString() => r'folderProgressOfProvider';
}

/// The tiles' progress lines (Collections settings' "Show learning
/// progress"): the share known of every collection and folder by id; null
/// while the setting is off or the data loads.

@ProviderFor(tileProgress)
final tileProgressProvider = TileProgressProvider._();

/// The tiles' progress lines (Collections settings' "Show learning
/// progress"): the share known of every collection and folder by id; null
/// while the setting is off or the data loads.

final class TileProgressProvider extends $FunctionalProvider<
        ({
          Map<String, double> collections,
          Map<String, double> folders,
        })?,
        ({
          Map<String, double> collections,
          Map<String, double> folders,
        })?,
        ({
          Map<String, double> collections,
          Map<String, double> folders,
        })?>
    with
        $Provider<
            ({
              Map<String, double> collections,
              Map<String, double> folders,
            })?> {
  /// The tiles' progress lines (Collections settings' "Show learning
  /// progress"): the share known of every collection and folder by id; null
  /// while the setting is off or the data loads.
  TileProgressProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'tileProgressProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$tileProgressHash();

  @$internal
  @override
  $ProviderElement<
      ({
        Map<String, double> collections,
        Map<String, double> folders,
      })?> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ({
    Map<String, double> collections,
    Map<String, double> folders,
  })? create(Ref ref) {
    return tileProgress(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
      ({
        Map<String, double> collections,
        Map<String, double> folders,
      })? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<
          ({
            Map<String, double> collections,
            Map<String, double> folders,
          })?>(value),
    );
  }
}

String _$tileProgressHash() => r'2cb4f33e27663c9ee9cd8555f78a150ef38494de';

/// The open folder of "Learning now"'s All Collections part (owner
/// 2026-11-27): the same levels as the Collections screen, opened on their
/// own so the two screens never move each other.

@ProviderFor(LearningNowFolder)
final learningNowFolderProvider = LearningNowFolderProvider._();

/// The open folder of "Learning now"'s All Collections part (owner
/// 2026-11-27): the same levels as the Collections screen, opened on their
/// own so the two screens never move each other.
final class LearningNowFolderProvider
    extends $NotifierProvider<LearningNowFolder, String?> {
  /// The open folder of "Learning now"'s All Collections part (owner
  /// 2026-11-27): the same levels as the Collections screen, opened on their
  /// own so the two screens never move each other.
  LearningNowFolderProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learningNowFolderProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learningNowFolderHash();

  @$internal
  @override
  LearningNowFolder create() => LearningNowFolder();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$learningNowFolderHash() => r'ff32871679fac5ec2e2f052437c6fa8330b23dcb';

/// The open folder of "Learning now"'s All Collections part (owner
/// 2026-11-27): the same levels as the Collections screen, opened on their
/// own so the two screens never move each other.

abstract class _$LearningNowFolder extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<String?, String?>, String?, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The activity grid of the root of Learning progress (learning-reminders,
/// variant A): the answers of the last [activityWeeks] weeks from the review
/// log, imported logs left out. Read again whenever the collections change
/// (an answer writes its box too).

@ProviderFor(learningActivity)
final learningActivityProvider = LearningActivityProvider._();

/// The activity grid of the root of Learning progress (learning-reminders,
/// variant A): the answers of the last [activityWeeks] weeks from the review
/// log, imported logs left out. Read again whenever the collections change
/// (an answer writes its box too).

final class LearningActivityProvider extends $FunctionalProvider<
        AsyncValue<Activity>, Activity, FutureOr<Activity>>
    with $FutureModifier<Activity>, $FutureProvider<Activity> {
  /// The activity grid of the root of Learning progress (learning-reminders,
  /// variant A): the answers of the last [activityWeeks] weeks from the review
  /// log, imported logs left out. Read again whenever the collections change
  /// (an answer writes its box too).
  LearningActivityProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learningActivityProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learningActivityHash();

  @$internal
  @override
  $FutureProviderElement<Activity> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Activity> create(Ref ref) {
    return learningActivity(ref);
  }
}

String _$learningActivityHash() => r'6d4140403bfc68b7eb034cd79b9d343276061d01';
