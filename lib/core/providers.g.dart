// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(vocabPhotoService)
final vocabPhotoServiceProvider = VocabPhotoServiceProvider._();

final class VocabPhotoServiceProvider extends $FunctionalProvider<
    VocabPhotoService,
    VocabPhotoService,
    VocabPhotoService> with $Provider<VocabPhotoService> {
  VocabPhotoServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'vocabPhotoServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$vocabPhotoServiceHash();

  @$internal
  @override
  $ProviderElement<VocabPhotoService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  VocabPhotoService create(Ref ref) {
    return vocabPhotoService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VocabPhotoService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VocabPhotoService>(value),
    );
  }
}

String _$vocabPhotoServiceHash() => r'380ca452d4e4be41e35c3b9266cfb041bceaa536';

@ProviderFor(photoScaler)
final photoScalerProvider = PhotoScalerProvider._();

final class PhotoScalerProvider
    extends $FunctionalProvider<PhotoScaler, PhotoScaler, PhotoScaler>
    with $Provider<PhotoScaler> {
  PhotoScalerProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'photoScalerProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$photoScalerHash();

  @$internal
  @override
  $ProviderElement<PhotoScaler> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PhotoScaler create(Ref ref) {
    return photoScaler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhotoScaler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhotoScaler>(value),
    );
  }
}

String _$photoScalerHash() => r'af179c8f6325da4a20a8c72b488e27151515346a';

/// Camera and gallery picks for the photo chain (photo-from-gallery T2);
/// a provider so widget tests can swap in a fake picker.

@ProviderFor(imagePicker)
final imagePickerProvider = ImagePickerProvider._();

/// Camera and gallery picks for the photo chain (photo-from-gallery T2);
/// a provider so widget tests can swap in a fake picker.

final class ImagePickerProvider
    extends $FunctionalProvider<ImagePicker, ImagePicker, ImagePicker>
    with $Provider<ImagePicker> {
  /// Camera and gallery picks for the photo chain (photo-from-gallery T2);
  /// a provider so widget tests can swap in a fake picker.
  ImagePickerProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'imagePickerProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$imagePickerHash();

  @$internal
  @override
  $ProviderElement<ImagePicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ImagePicker create(Ref ref) {
    return imagePicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ImagePicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ImagePicker>(value),
    );
  }
}

String _$imagePickerHash() => r'7740c09b2d6b395ce466f1b72b93b31db7bfd740';

/// Reads a shared page, its feed and pictures (clone-shared-collection);
/// tests swap in a client with a MockClient.

@ProviderFor(sharedPageClient)
final sharedPageClientProvider = SharedPageClientProvider._();

/// Reads a shared page, its feed and pictures (clone-shared-collection);
/// tests swap in a client with a MockClient.

final class SharedPageClientProvider extends $FunctionalProvider<
    SharedPageClient,
    SharedPageClient,
    SharedPageClient> with $Provider<SharedPageClient> {
  /// Reads a shared page, its feed and pictures (clone-shared-collection);
  /// tests swap in a client with a MockClient.
  SharedPageClientProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sharedPageClientProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sharedPageClientHash();

  @$internal
  @override
  $ProviderElement<SharedPageClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SharedPageClient create(Ref ref) {
    return sharedPageClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SharedPageClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SharedPageClient>(value),
    );
  }
}

String _$sharedPageClientHash() => r'45a393948fcbfbc8e980aaecb39b64fc96fee57e';

@ProviderFor(collectionStore)
final collectionStoreProvider = CollectionStoreProvider._();

final class CollectionStoreProvider extends $FunctionalProvider<
        AsyncValue<CollectionStore>, CollectionStore, FutureOr<CollectionStore>>
    with $FutureModifier<CollectionStore>, $FutureProvider<CollectionStore> {
  CollectionStoreProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'collectionStoreProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionStoreHash();

  @$internal
  @override
  $FutureProviderElement<CollectionStore> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<CollectionStore> create(Ref ref) {
    return collectionStore(ref);
  }
}

String _$collectionStoreHash() => r'734e53cb3306b24784379060398a3d74e2bac7c5';

/// Checks the current clone's original page about every 10 s while the app is
/// open (clone-shared-collection T13, ADR-0007). Read once at app start; its
/// `notices` feed the notice host.

@ProviderFor(originalPageWatcher)
final originalPageWatcherProvider = OriginalPageWatcherProvider._();

/// Checks the current clone's original page about every 10 s while the app is
/// open (clone-shared-collection T13, ADR-0007). Read once at app start; its
/// `notices` feed the notice host.

final class OriginalPageWatcherProvider extends $FunctionalProvider<
    OriginalPageWatcher,
    OriginalPageWatcher,
    OriginalPageWatcher> with $Provider<OriginalPageWatcher> {
  /// Checks the current clone's original page about every 10 s while the app is
  /// open (clone-shared-collection T13, ADR-0007). Read once at app start; its
  /// `notices` feed the notice host.
  OriginalPageWatcherProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'originalPageWatcherProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$originalPageWatcherHash();

  @$internal
  @override
  $ProviderElement<OriginalPageWatcher> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OriginalPageWatcher create(Ref ref) {
    return originalPageWatcher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OriginalPageWatcher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OriginalPageWatcher>(value),
    );
  }
}

String _$originalPageWatcherHash() =>
    r'afc2b1f35f9fe73e86ec58f704116e45b43641f5';

/// The phone's notifications for the learning reminder (learning-reminders);
/// tests swap in a fake.

@ProviderFor(reminderNotifications)
final reminderNotificationsProvider = ReminderNotificationsProvider._();

/// The phone's notifications for the learning reminder (learning-reminders);
/// tests swap in a fake.

final class ReminderNotificationsProvider extends $FunctionalProvider<
    ReminderNotifications,
    ReminderNotifications,
    ReminderNotifications> with $Provider<ReminderNotifications> {
  /// The phone's notifications for the learning reminder (learning-reminders);
  /// tests swap in a fake.
  ReminderNotificationsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'reminderNotificationsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$reminderNotificationsHash();

  @$internal
  @override
  $ProviderElement<ReminderNotifications> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReminderNotifications create(Ref ref) {
    return reminderNotifications(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderNotifications value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderNotifications>(value),
    );
  }
}

String _$reminderNotificationsHash() =>
    r'16e5d6f33773cdf9768b07bd72d01383dfdda38f';

/// The learning reminder's settings in shared_preferences.

@ProviderFor(reminderStore)
final reminderStoreProvider = ReminderStoreProvider._();

/// The learning reminder's settings in shared_preferences.

final class ReminderStoreProvider
    extends $FunctionalProvider<ReminderStore, ReminderStore, ReminderStore>
    with $Provider<ReminderStore> {
  /// The learning reminder's settings in shared_preferences.
  ReminderStoreProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'reminderStoreProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$reminderStoreHash();

  @$internal
  @override
  $ProviderElement<ReminderStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReminderStore create(Ref ref) {
    return reminderStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderStore>(value),
    );
  }
}

String _$reminderStoreHash() => r'6539137bb14aff4ca11f1b2187d74d268298a749';

/// Sets the learning reminders; brought up on app start (learning-reminders),
/// then sets them again after every answer in a learning session.

@ProviderFor(reminderService)
final reminderServiceProvider = ReminderServiceProvider._();

/// Sets the learning reminders; brought up on app start (learning-reminders),
/// then sets them again after every answer in a learning session.

final class ReminderServiceProvider extends $FunctionalProvider<ReminderService,
    ReminderService, ReminderService> with $Provider<ReminderService> {
  /// Sets the learning reminders; brought up on app start (learning-reminders),
  /// then sets them again after every answer in a learning session.
  ReminderServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'reminderServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$reminderServiceHash();

  @$internal
  @override
  $ProviderElement<ReminderService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReminderService create(Ref ref) {
    return reminderService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderService>(value),
    );
  }
}

String _$reminderServiceHash() => r'97a5aa1ba9a2cd66fe7f20e07f1da05e0c9c3646';

/// The learning reminder's settings, for the bell and the reminder page.

@ProviderFor(ReminderSettingsNotifier)
final reminderSettingsProvider = ReminderSettingsNotifierProvider._();

/// The learning reminder's settings, for the bell and the reminder page.
final class ReminderSettingsNotifierProvider
    extends $AsyncNotifierProvider<ReminderSettingsNotifier, ReminderSettings> {
  /// The learning reminder's settings, for the bell and the reminder page.
  ReminderSettingsNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'reminderSettingsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$reminderSettingsNotifierHash();

  @$internal
  @override
  ReminderSettingsNotifier create() => ReminderSettingsNotifier();
}

String _$reminderSettingsNotifierHash() =>
    r'6939757913a79f19871e47214c42d68980ad0a59';

/// The learning reminder's settings, for the bell and the reminder page.

abstract class _$ReminderSettingsNotifier
    extends $AsyncNotifier<ReminderSettings> {
  FutureOr<ReminderSettings> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<ReminderSettings>, ReminderSettings>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<ReminderSettings>, ReminderSettings>,
        AsyncValue<ReminderSettings>,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Puts the user's data aside to show the app as to a new user, and brings
/// it back (new-user-trial, owner 2026-10-17).

@ProviderFor(newUserTrial)
final newUserTrialProvider = NewUserTrialProvider._();

/// Puts the user's data aside to show the app as to a new user, and brings
/// it back (new-user-trial, owner 2026-10-17).

final class NewUserTrialProvider
    extends $FunctionalProvider<NewUserTrial, NewUserTrial, NewUserTrial>
    with $Provider<NewUserTrial> {
  /// Puts the user's data aside to show the app as to a new user, and brings
  /// it back (new-user-trial, owner 2026-10-17).
  NewUserTrialProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'newUserTrialProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$newUserTrialHash();

  @$internal
  @override
  $ProviderElement<NewUserTrial> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NewUserTrial create(Ref ref) {
    return newUserTrial(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NewUserTrial value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NewUserTrial>(value),
    );
  }
}

String _$newUserTrialHash() => r'914f1c160762186768b6cda8ed7401d812808cfb';

/// When the new-user trial's backup was made; null while no trial is on.

@ProviderFor(newUserBackup)
final newUserBackupProvider = NewUserBackupProvider._();

/// When the new-user trial's backup was made; null while no trial is on.

final class NewUserBackupProvider extends $FunctionalProvider<
        AsyncValue<DateTime?>, DateTime?, FutureOr<DateTime?>>
    with $FutureModifier<DateTime?>, $FutureProvider<DateTime?> {
  /// When the new-user trial's backup was made; null while no trial is on.
  NewUserBackupProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'newUserBackupProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$newUserBackupHash();

  @$internal
  @override
  $FutureProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<DateTime?> create(Ref ref) {
    return newUserBackup(ref);
  }
}

String _$newUserBackupHash() => r'a385c54cf25fbd0a4a932aea61c2d67dddd8beca';

/// The kept 1600 px copies of the session photos (good-looking-web T17).

@ProviderFor(sourcePhotoStore)
final sourcePhotoStoreProvider = SourcePhotoStoreProvider._();

/// The kept 1600 px copies of the session photos (good-looking-web T17).

final class SourcePhotoStoreProvider extends $FunctionalProvider<
    SourcePhotoStore,
    SourcePhotoStore,
    SourcePhotoStore> with $Provider<SourcePhotoStore> {
  /// The kept 1600 px copies of the session photos (good-looking-web T17).
  SourcePhotoStoreProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sourcePhotoStoreProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sourcePhotoStoreHash();

  @$internal
  @override
  $ProviderElement<SourcePhotoStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SourcePhotoStore create(Ref ref) {
    return sourcePhotoStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SourcePhotoStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SourcePhotoStore>(value),
    );
  }
}

String _$sourcePhotoStoreHash() => r'5ba15f72c22a820489d043a9260d86a9f9d91b3d';

/// The Android Back-gesture exclusion for the photo tab
/// (side-bar-for-main-screen ADR-0002).

@ProviderFor(systemGestureExclusion)
final systemGestureExclusionProvider = SystemGestureExclusionProvider._();

/// The Android Back-gesture exclusion for the photo tab
/// (side-bar-for-main-screen ADR-0002).

final class SystemGestureExclusionProvider extends $FunctionalProvider<
    SystemGestureExclusion,
    SystemGestureExclusion,
    SystemGestureExclusion> with $Provider<SystemGestureExclusion> {
  /// The Android Back-gesture exclusion for the photo tab
  /// (side-bar-for-main-screen ADR-0002).
  SystemGestureExclusionProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'systemGestureExclusionProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$systemGestureExclusionHash();

  @$internal
  @override
  $ProviderElement<SystemGestureExclusion> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SystemGestureExclusion create(Ref ref) {
    return systemGestureExclusion(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemGestureExclusion value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemGestureExclusion>(value),
    );
  }
}

String _$systemGestureExclusionHash() =>
    r'6e5cfd25b75fb8acad89848713fcd6222249a31f';

/// The story runs, kept in the same database as the sessions (ADR-0003).

@ProviderFor(storyRunStore)
final storyRunStoreProvider = StoryRunStoreProvider._();

/// The story runs, kept in the same database as the sessions (ADR-0003).

final class StoryRunStoreProvider extends $FunctionalProvider<
        AsyncValue<StoryRunStore>, StoryRunStore, FutureOr<StoryRunStore>>
    with $FutureModifier<StoryRunStore>, $FutureProvider<StoryRunStore> {
  /// The story runs, kept in the same database as the sessions (ADR-0003).
  StoryRunStoreProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'storyRunStoreProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$storyRunStoreHash();

  @$internal
  @override
  $FutureProviderElement<StoryRunStore> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<StoryRunStore> create(Ref ref) {
    return storyRunStore(ref);
  }
}

String _$storyRunStoreHash() => r'406c5b86ac090c61141ffc690cd2065301fb3140';

/// The compressed story pictures kept on the phone.

@ProviderFor(storyPictureStore)
final storyPictureStoreProvider = StoryPictureStoreProvider._();

/// The compressed story pictures kept on the phone.

final class StoryPictureStoreProvider extends $FunctionalProvider<
    StoryPictureStore,
    StoryPictureStore,
    StoryPictureStore> with $Provider<StoryPictureStore> {
  /// The compressed story pictures kept on the phone.
  StoryPictureStoreProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'storyPictureStoreProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$storyPictureStoreHash();

  @$internal
  @override
  $ProviderElement<StoryPictureStore> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StoryPictureStore create(Ref ref) {
    return storyPictureStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoryPictureStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoryPictureStore>(value),
    );
  }
}

String _$storyPictureStoreHash() => r'625afbaf103c13e839e9def2035d1edb5251d58f';

@ProviderFor(googleTranslateService)
final googleTranslateServiceProvider = GoogleTranslateServiceProvider._();

final class GoogleTranslateServiceProvider extends $FunctionalProvider<
    GoogleTranslateService,
    GoogleTranslateService,
    GoogleTranslateService> with $Provider<GoogleTranslateService> {
  GoogleTranslateServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'googleTranslateServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$googleTranslateServiceHash();

  @$internal
  @override
  $ProviderElement<GoogleTranslateService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoogleTranslateService create(Ref ref) {
    return googleTranslateService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoogleTranslateService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoogleTranslateService>(value),
    );
  }
}

String _$googleTranslateServiceHash() =>
    r'6afdf9f3d52ebdc231e65e17d05446c50f457432';

/// Text to speech. Talk with AI's lines go to OpenAI's voice or the phone's
/// as Learn settings say (openai-voice, AC-31), read when each line starts.

@ProviderFor(pronunciationService)
final pronunciationServiceProvider = PronunciationServiceProvider._();

/// Text to speech. Talk with AI's lines go to OpenAI's voice or the phone's
/// as Learn settings say (openai-voice, AC-31), read when each line starts.

final class PronunciationServiceProvider extends $FunctionalProvider<
    PronunciationService,
    PronunciationService,
    PronunciationService> with $Provider<PronunciationService> {
  /// Text to speech. Talk with AI's lines go to OpenAI's voice or the phone's
  /// as Learn settings say (openai-voice, AC-31), read when each line starts.
  PronunciationServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'pronunciationServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$pronunciationServiceHash();

  @$internal
  @override
  $ProviderElement<PronunciationService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PronunciationService create(Ref ref) {
    return pronunciationService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PronunciationService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PronunciationService>(value),
    );
  }
}

String _$pronunciationServiceHash() =>
    r'211acea92b814bc5ce76f39902597439d6aac7ff';

/// The Worker's speech route for Talk with AI's OpenAI voice (openai-voice,
/// AC-31).

@ProviderFor(openAiVoiceService)
final openAiVoiceServiceProvider = OpenAiVoiceServiceProvider._();

/// The Worker's speech route for Talk with AI's OpenAI voice (openai-voice,
/// AC-31).

final class OpenAiVoiceServiceProvider extends $FunctionalProvider<
    OpenAiVoiceService,
    OpenAiVoiceService,
    OpenAiVoiceService> with $Provider<OpenAiVoiceService> {
  /// The Worker's speech route for Talk with AI's OpenAI voice (openai-voice,
  /// AC-31).
  OpenAiVoiceServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'openAiVoiceServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$openAiVoiceServiceHash();

  @$internal
  @override
  $ProviderElement<OpenAiVoiceService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OpenAiVoiceService create(Ref ref) {
    return openAiVoiceService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OpenAiVoiceService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OpenAiVoiceService>(value),
    );
  }
}

String _$openAiVoiceServiceHash() =>
    r'a250e5a16ea4f5f4901b845f6b43a18eccecf037';

/// The Worker's account routes (account-login, owner 2026-11-30).

@ProviderFor(accountApi)
final accountApiProvider = AccountApiProvider._();

/// The Worker's account routes (account-login, owner 2026-11-30).

final class AccountApiProvider
    extends $FunctionalProvider<AccountApi, AccountApi, AccountApi>
    with $Provider<AccountApi> {
  /// The Worker's account routes (account-login, owner 2026-11-30).
  AccountApiProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'accountApiProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$accountApiHash();

  @$internal
  @override
  $ProviderElement<AccountApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccountApi create(Ref ref) {
    return accountApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountApi>(value),
    );
  }
}

String _$accountApiHash() => r'6664c181ac1642ee558f34c240a761272b22ecaf';

/// Google ID tokens for sign-in and for connecting Google (account-login).

@ProviderFor(googleIdTokenSource)
final googleIdTokenSourceProvider = GoogleIdTokenSourceProvider._();

/// Google ID tokens for sign-in and for connecting Google (account-login).

final class GoogleIdTokenSourceProvider extends $FunctionalProvider<
    GoogleIdTokenSource,
    GoogleIdTokenSource,
    GoogleIdTokenSource> with $Provider<GoogleIdTokenSource> {
  /// Google ID tokens for sign-in and for connecting Google (account-login).
  GoogleIdTokenSourceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'googleIdTokenSourceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$googleIdTokenSourceHash();

  @$internal
  @override
  $ProviderElement<GoogleIdTokenSource> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoogleIdTokenSource create(Ref ref) {
    return googleIdTokenSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoogleIdTokenSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoogleIdTokenSource>(value),
    );
  }
}

String _$googleIdTokenSourceHash() =>
    r'eb53b750c2ac6c9152ccaf1a06267d5948352495';

/// Dictionary senses for the definition field, via the Worker (ADR-0002).

@ProviderFor(dictionaryService)
final dictionaryServiceProvider = DictionaryServiceProvider._();

/// Dictionary senses for the definition field, via the Worker (ADR-0002).

final class DictionaryServiceProvider extends $FunctionalProvider<
    DictionaryService,
    DictionaryService,
    DictionaryService> with $Provider<DictionaryService> {
  /// Dictionary senses for the definition field, via the Worker (ADR-0002).
  DictionaryServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'dictionaryServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$dictionaryServiceHash();

  @$internal
  @override
  $ProviderElement<DictionaryService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DictionaryService create(Ref ref) {
    return dictionaryService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DictionaryService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DictionaryService>(value),
    );
  }
}

String _$dictionaryServiceHash() => r'55c5a3e42d3dab60fb9f17e0724c51e347330b20';

/// The launch backfill of empty contexts (word-context AC-12, ADR-0004),
/// started once by the words notifier after the collection autofill.

@ProviderFor(contextBackfill)
final contextBackfillProvider = ContextBackfillProvider._();

/// The launch backfill of empty contexts (word-context AC-12, ADR-0004),
/// started once by the words notifier after the collection autofill.

final class ContextBackfillProvider extends $FunctionalProvider<ContextBackfill,
    ContextBackfill, ContextBackfill> with $Provider<ContextBackfill> {
  /// The launch backfill of empty contexts (word-context AC-12, ADR-0004),
  /// started once by the words notifier after the collection autofill.
  ContextBackfillProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'contextBackfillProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$contextBackfillHash();

  @$internal
  @override
  $ProviderElement<ContextBackfill> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ContextBackfill create(Ref ref) {
    return contextBackfill(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContextBackfill value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContextBackfill>(value),
    );
  }
}

String _$contextBackfillHash() => r'85850987f5ac83c2a803d4a24ce9089986da9b9b';

/// The Worker's story routes: offered AIs, grouping, runs (mnemonic-story T12).

@ProviderFor(storyApiService)
final storyApiServiceProvider = StoryApiServiceProvider._();

/// The Worker's story routes: offered AIs, grouping, runs (mnemonic-story T12).

final class StoryApiServiceProvider extends $FunctionalProvider<StoryApiService,
    StoryApiService, StoryApiService> with $Provider<StoryApiService> {
  /// The Worker's story routes: offered AIs, grouping, runs (mnemonic-story T12).
  StoryApiServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'storyApiServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$storyApiServiceHash();

  @$internal
  @override
  $ProviderElement<StoryApiService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StoryApiService create(Ref ref) {
    return storyApiService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoryApiService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoryApiService>(value),
    );
  }
}

String _$storyApiServiceHash() => r'a236884d7c0ebee6e6e8e747202f0035a3f0f616';

/// The Worker's collection naming (collection-naming, owner 2026-10-18).

@ProviderFor(collectionNamingService)
final collectionNamingServiceProvider = CollectionNamingServiceProvider._();

/// The Worker's collection naming (collection-naming, owner 2026-10-18).

final class CollectionNamingServiceProvider extends $FunctionalProvider<
    CollectionNamingService,
    CollectionNamingService,
    CollectionNamingService> with $Provider<CollectionNamingService> {
  /// The Worker's collection naming (collection-naming, owner 2026-10-18).
  CollectionNamingServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'collectionNamingServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionNamingServiceHash();

  @$internal
  @override
  $ProviderElement<CollectionNamingService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CollectionNamingService create(Ref ref) {
    return collectionNamingService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CollectionNamingService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CollectionNamingService>(value),
    );
  }
}

String _$collectionNamingServiceHash() =>
    r'ea710e876937b0fa9333378880697a6e9fce73db';

/// The Worker's Talk topics (learn-welcome AC-03), bundled three on failure.

@ProviderFor(learnTopicsService)
final learnTopicsServiceProvider = LearnTopicsServiceProvider._();

/// The Worker's Talk topics (learn-welcome AC-03), bundled three on failure.

final class LearnTopicsServiceProvider extends $FunctionalProvider<
    LearnTopicsService,
    LearnTopicsService,
    LearnTopicsService> with $Provider<LearnTopicsService> {
  /// The Worker's Talk topics (learn-welcome AC-03), bundled three on failure.
  LearnTopicsServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learnTopicsServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learnTopicsServiceHash();

  @$internal
  @override
  $ProviderElement<LearnTopicsService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LearnTopicsService create(Ref ref) {
    return learnTopicsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LearnTopicsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LearnTopicsService>(value),
    );
  }
}

String _$learnTopicsServiceHash() =>
    r'26a99ff87cc08e8d6c7785c4917d8b583b3391a2';

/// The free warm-up reaction (learn-warm-up-v2 AC-05), fixed line on failure.

@ProviderFor(warmUpReactionService)
final warmUpReactionServiceProvider = WarmUpReactionServiceProvider._();

/// The free warm-up reaction (learn-warm-up-v2 AC-05), fixed line on failure.

final class WarmUpReactionServiceProvider extends $FunctionalProvider<
    WarmUpReactionService,
    WarmUpReactionService,
    WarmUpReactionService> with $Provider<WarmUpReactionService> {
  /// The free warm-up reaction (learn-warm-up-v2 AC-05), fixed line on failure.
  WarmUpReactionServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'warmUpReactionServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$warmUpReactionServiceHash();

  @$internal
  @override
  $ProviderElement<WarmUpReactionService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WarmUpReactionService create(Ref ref) {
    return warmUpReactionService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WarmUpReactionService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WarmUpReactionService>(value),
    );
  }
}

String _$warmUpReactionServiceHash() =>
    r'536ecb0d7f5d141efbd1abb7fdab0d1beb8582c4';

/// The fire-and-forget warm-up and talk counts (learn-warm-up-v2 AC-17).

@ProviderFor(learnEventsService)
final learnEventsServiceProvider = LearnEventsServiceProvider._();

/// The fire-and-forget warm-up and talk counts (learn-warm-up-v2 AC-17).

final class LearnEventsServiceProvider extends $FunctionalProvider<
    LearnEventsService,
    LearnEventsService,
    LearnEventsService> with $Provider<LearnEventsService> {
  /// The fire-and-forget warm-up and talk counts (learn-warm-up-v2 AC-17).
  LearnEventsServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learnEventsServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learnEventsServiceHash();

  @$internal
  @override
  $ProviderElement<LearnEventsService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LearnEventsService create(Ref ref) {
    return learnEventsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LearnEventsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LearnEventsService>(value),
    );
  }
}

String _$learnEventsServiceHash() =>
    r'5b1126676c0a9a1bf08f70f087da788b9e30dba0';

/// The Worker's exercise services: data and sentence checks (learn-kit S-13).

@ProviderFor(learnApiService)
final learnApiServiceProvider = LearnApiServiceProvider._();

/// The Worker's exercise services: data and sentence checks (learn-kit S-13).

final class LearnApiServiceProvider extends $FunctionalProvider<LearnApiService,
    LearnApiService, LearnApiService> with $Provider<LearnApiService> {
  /// The Worker's exercise services: data and sentence checks (learn-kit S-13).
  LearnApiServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learnApiServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learnApiServiceHash();

  @$internal
  @override
  $ProviderElement<LearnApiService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LearnApiService create(Ref ref) {
    return learnApiService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LearnApiService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LearnApiService>(value),
    );
  }
}

String _$learnApiServiceHash() => r'2da4556e695e318b873e02fe83b565960e790244';

/// The Worker's talk turns for Talk with AI (learn-redesign ADR-0007).

@ProviderFor(talkApiService)
final talkApiServiceProvider = TalkApiServiceProvider._();

/// The Worker's talk turns for Talk with AI (learn-redesign ADR-0007).

final class TalkApiServiceProvider
    extends $FunctionalProvider<TalkApiService, TalkApiService, TalkApiService>
    with $Provider<TalkApiService> {
  /// The Worker's talk turns for Talk with AI (learn-redesign ADR-0007).
  TalkApiServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'talkApiServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$talkApiServiceHash();

  @$internal
  @override
  $ProviderElement<TalkApiService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TalkApiService create(Ref ref) {
    return talkApiService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TalkApiService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TalkApiService>(value),
    );
  }
}

String _$talkApiServiceHash() => r'210b666c417cfb782e871aedfb4eeb8ee1dbbaed';

/// The learner profile, the warm-up round and its counters (learn-warm-up-v2, ADR-0001).

@ProviderFor(learnerProfileStore)
final learnerProfileStoreProvider = LearnerProfileStoreProvider._();

/// The learner profile, the warm-up round and its counters (learn-warm-up-v2, ADR-0001).

final class LearnerProfileStoreProvider extends $FunctionalProvider<
    LearnerProfileStore,
    LearnerProfileStore,
    LearnerProfileStore> with $Provider<LearnerProfileStore> {
  /// The learner profile, the warm-up round and its counters (learn-warm-up-v2, ADR-0001).
  LearnerProfileStoreProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learnerProfileStoreProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learnerProfileStoreHash();

  @$internal
  @override
  $ProviderElement<LearnerProfileStore> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LearnerProfileStore create(Ref ref) {
    return learnerProfileStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LearnerProfileStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LearnerProfileStore>(value),
    );
  }
}

String _$learnerProfileStoreHash() =>
    r'6336aa38aa7c46799065b60e140ae8bd8e5b654c';

/// The Worker's opening picture of a Talk mission (talk-mission).

@ProviderFor(talkPictureService)
final talkPictureServiceProvider = TalkPictureServiceProvider._();

/// The Worker's opening picture of a Talk mission (talk-mission).

final class TalkPictureServiceProvider extends $FunctionalProvider<
    TalkPictureService,
    TalkPictureService,
    TalkPictureService> with $Provider<TalkPictureService> {
  /// The Worker's opening picture of a Talk mission (talk-mission).
  TalkPictureServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'talkPictureServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$talkPictureServiceHash();

  @$internal
  @override
  $ProviderElement<TalkPictureService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TalkPictureService create(Ref ref) {
    return talkPictureService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TalkPictureService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TalkPictureService>(value),
    );
  }
}

String _$talkPictureServiceHash() =>
    r'6d3f43c46b7a1387016d4138e21a683e716d632c';

/// Where Step 3 exams record each word's known / repeat result (learn-kit
/// S-23), on the session in the session store.

@ProviderFor(examResultSink)
final examResultSinkProvider = ExamResultSinkProvider._();

/// Where Step 3 exams record each word's known / repeat result (learn-kit
/// S-23), on the session in the session store.

final class ExamResultSinkProvider
    extends $FunctionalProvider<ExamResultSink, ExamResultSink, ExamResultSink>
    with $Provider<ExamResultSink> {
  /// Where Step 3 exams record each word's known / repeat result (learn-kit
  /// S-23), on the session in the session store.
  ExamResultSinkProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'examResultSinkProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$examResultSinkHash();

  @$internal
  @override
  $ProviderElement<ExamResultSink> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ExamResultSink create(Ref ref) {
    return examResultSink(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExamResultSink value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExamResultSink>(value),
    );
  }
}

String _$examResultSinkHash() => r'48e41297d46cc66488d89b803bb61380316ddf96';

/// The AIs on the Worker's offered list. Fetched on first use and cached in
/// preferences; when the fetch fails, the cached list is used, and when there is
/// none either, the built-in defaults (AC-13). Never throws.

@ProviderFor(offeredAis)
final offeredAisProvider = OfferedAisProvider._();

/// The AIs on the Worker's offered list. Fetched on first use and cached in
/// preferences; when the fetch fails, the cached list is used, and when there is
/// none either, the built-in defaults (AC-13). Never throws.

final class OfferedAisProvider extends $FunctionalProvider<
        AsyncValue<OfferedAiList>, OfferedAiList, FutureOr<OfferedAiList>>
    with $FutureModifier<OfferedAiList>, $FutureProvider<OfferedAiList> {
  /// The AIs on the Worker's offered list. Fetched on first use and cached in
  /// preferences; when the fetch fails, the cached list is used, and when there is
  /// none either, the built-in defaults (AC-13). Never throws.
  OfferedAisProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'offeredAisProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$offeredAisHash();

  @$internal
  @override
  $FutureProviderElement<OfferedAiList> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<OfferedAiList> create(Ref ref) {
    return offeredAis(ref);
  }
}

String _$offeredAisHash() => r'5a7c2096143ae6f5c0db6e33b3300caccad2a625';

/// The learner's saved AI for each step of a story run (AC-12). Persisted like
/// the word detail mode; check it with [resolveAiChoice] against [offeredAisProvider]
/// before showing or using it, so a withdrawn AI falls back to the default (AC-13).

@ProviderFor(AiChoiceNotifier)
final aiChoiceProvider = AiChoiceNotifierProvider._();

/// The learner's saved AI for each step of a story run (AC-12). Persisted like
/// the word detail mode; check it with [resolveAiChoice] against [offeredAisProvider]
/// before showing or using it, so a withdrawn AI falls back to the default (AC-13).
final class AiChoiceNotifierProvider
    extends $NotifierProvider<AiChoiceNotifier, StoredAiChoice> {
  /// The learner's saved AI for each step of a story run (AC-12). Persisted like
  /// the word detail mode; check it with [resolveAiChoice] against [offeredAisProvider]
  /// before showing or using it, so a withdrawn AI falls back to the default (AC-13).
  AiChoiceNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'aiChoiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$aiChoiceNotifierHash();

  @$internal
  @override
  AiChoiceNotifier create() => AiChoiceNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoredAiChoice value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoredAiChoice>(value),
    );
  }
}

String _$aiChoiceNotifierHash() => r'56fb292859c4632c546aa2450c049a959ad528bc';

/// The learner's saved AI for each step of a story run (AC-12). Persisted like
/// the word detail mode; check it with [resolveAiChoice] against [offeredAisProvider]
/// before showing or using it, so a withdrawn AI falls back to the default (AC-13).

abstract class _$AiChoiceNotifier extends $Notifier<StoredAiChoice> {
  StoredAiChoice build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<StoredAiChoice, StoredAiChoice>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<StoredAiChoice, StoredAiChoice>,
        StoredAiChoice,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(collectionPublishService)
final collectionPublishServiceProvider = CollectionPublishServiceProvider._();

final class CollectionPublishServiceProvider extends $FunctionalProvider<
    CollectionPublishService,
    CollectionPublishService,
    CollectionPublishService> with $Provider<CollectionPublishService> {
  CollectionPublishServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'collectionPublishServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionPublishServiceHash();

  @$internal
  @override
  $ProviderElement<CollectionPublishService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CollectionPublishService create(Ref ref) {
    return collectionPublishService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CollectionPublishService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CollectionPublishService>(value),
    );
  }
}

String _$collectionPublishServiceHash() =>
    r'782c4e1830d4068a7ccce88ceaf477de7cc026d4';

/// Word picking from a subtitle file's lines, via the Worker (words-from-subtitles).

@ProviderFor(subtitleWordsService)
final subtitleWordsServiceProvider = SubtitleWordsServiceProvider._();

/// Word picking from a subtitle file's lines, via the Worker (words-from-subtitles).

final class SubtitleWordsServiceProvider extends $FunctionalProvider<
    SubtitleWordsService,
    SubtitleWordsService,
    SubtitleWordsService> with $Provider<SubtitleWordsService> {
  /// Word picking from a subtitle file's lines, via the Worker (words-from-subtitles).
  SubtitleWordsServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'subtitleWordsServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$subtitleWordsServiceHash();

  @$internal
  @override
  $ProviderElement<SubtitleWordsService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SubtitleWordsService create(Ref ref) {
    return subtitleWordsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubtitleWordsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubtitleWordsService>(value),
    );
  }
}

String _$subtitleWordsServiceHash() =>
    r'56f13395451925ab40ca0224660f990ec0cd6ce7';

/// Word picking from a PDF's page text and highlights, via the Worker (words-from-pdf).

@ProviderFor(pdfWordsService)
final pdfWordsServiceProvider = PdfWordsServiceProvider._();

/// Word picking from a PDF's page text and highlights, via the Worker (words-from-pdf).

final class PdfWordsServiceProvider extends $FunctionalProvider<PdfWordsService,
    PdfWordsService, PdfWordsService> with $Provider<PdfWordsService> {
  /// Word picking from a PDF's page text and highlights, via the Worker (words-from-pdf).
  PdfWordsServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'pdfWordsServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$pdfWordsServiceHash();

  @$internal
  @override
  $ProviderElement<PdfWordsService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PdfWordsService create(Ref ref) {
    return pdfWordsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PdfWordsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PdfWordsService>(value),
    );
  }
}

String _$pdfWordsServiceHash() => r'52f26476bfc4a405ccbf2abdb473a124e3e9587e';

/// Words on a topic from the AI, via the Worker (words-from-ai).

@ProviderFor(aiWordsService)
final aiWordsServiceProvider = AiWordsServiceProvider._();

/// Words on a topic from the AI, via the Worker (words-from-ai).

final class AiWordsServiceProvider
    extends $FunctionalProvider<AiWordsService, AiWordsService, AiWordsService>
    with $Provider<AiWordsService> {
  /// Words on a topic from the AI, via the Worker (words-from-ai).
  AiWordsServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'aiWordsServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$aiWordsServiceHash();

  @$internal
  @override
  $ProviderElement<AiWordsService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AiWordsService create(Ref ref) {
    return aiWordsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AiWordsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AiWordsService>(value),
    );
  }
}

String _$aiWordsServiceHash() => r'374dcdb3c9968dadc56879128f7e8e625d41809c';

/// The checked HTTP probe for a pasted web link (words-from-link L2) and for
/// opening a link PDF from Notes again (AC-14). Kept alive: a probe read with
/// `ref.read` must not lose its client mid-download; the client is closed
/// when the container goes.

@ProviderFor(linkFetcher)
final linkFetcherProvider = LinkFetcherProvider._();

/// The checked HTTP probe for a pasted web link (words-from-link L2) and for
/// opening a link PDF from Notes again (AC-14). Kept alive: a probe read with
/// `ref.read` must not lose its client mid-download; the client is closed
/// when the container goes.

final class LinkFetcherProvider
    extends $FunctionalProvider<LinkFetcher, LinkFetcher, LinkFetcher>
    with $Provider<LinkFetcher> {
  /// The checked HTTP probe for a pasted web link (words-from-link L2) and for
  /// opening a link PDF from Notes again (AC-14). Kept alive: a probe read with
  /// `ref.read` must not lose its client mid-download; the client is closed
  /// when the container goes.
  LinkFetcherProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'linkFetcherProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$linkFetcherHash();

  @$internal
  @override
  $ProviderElement<LinkFetcher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LinkFetcher create(Ref ref) {
    return linkFetcher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LinkFetcher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LinkFetcher>(value),
    );
  }
}

String _$linkFetcherHash() => r'63c6a97d8098cf033393e44f0beff4b147eedda1';

/// Reads a web page's visible main text in a hidden WebView (words-from-link L3).

@ProviderFor(linkPageReader)
final linkPageReaderProvider = LinkPageReaderProvider._();

/// Reads a web page's visible main text in a hidden WebView (words-from-link L3).

final class LinkPageReaderProvider
    extends $FunctionalProvider<LinkPageReader, LinkPageReader, LinkPageReader>
    with $Provider<LinkPageReader> {
  /// Reads a web page's visible main text in a hidden WebView (words-from-link L3).
  LinkPageReaderProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'linkPageReaderProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$linkPageReaderHash();

  @$internal
  @override
  $ProviderElement<LinkPageReader> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LinkPageReader create(Ref ref) {
    return linkPageReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LinkPageReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LinkPageReader>(value),
    );
  }
}

String _$linkPageReaderHash() => r'0dcc057919cea6a77a6a66125e7f9cef76e82dd3';

/// Subtitle files found by film name, through the Worker (OpenSubtitles).

@ProviderFor(subtitleSearchService)
final subtitleSearchServiceProvider = SubtitleSearchServiceProvider._();

/// Subtitle files found by film name, through the Worker (OpenSubtitles).

final class SubtitleSearchServiceProvider extends $FunctionalProvider<
    SubtitleSearchService,
    SubtitleSearchService,
    SubtitleSearchService> with $Provider<SubtitleSearchService> {
  /// Subtitle files found by film name, through the Worker (OpenSubtitles).
  SubtitleSearchServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'subtitleSearchServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$subtitleSearchServiceHash();

  @$internal
  @override
  $ProviderElement<SubtitleSearchService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SubtitleSearchService create(Ref ref) {
    return subtitleSearchService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubtitleSearchService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubtitleSearchService>(value),
    );
  }
}

String _$subtitleSearchServiceHash() =>
    r'cc2abc44e30d06312b788e733574cf0709c3fcdd';

/// Subtitle words translated on the phone with Google Translate.

@ProviderFor(subtitleGoogleWords)
final subtitleGoogleWordsProvider = SubtitleGoogleWordsProvider._();

/// Subtitle words translated on the phone with Google Translate.

final class SubtitleGoogleWordsProvider extends $FunctionalProvider<
    SubtitleGoogleWords,
    SubtitleGoogleWords,
    SubtitleGoogleWords> with $Provider<SubtitleGoogleWords> {
  /// Subtitle words translated on the phone with Google Translate.
  SubtitleGoogleWordsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'subtitleGoogleWordsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$subtitleGoogleWordsHash();

  @$internal
  @override
  $ProviderElement<SubtitleGoogleWords> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SubtitleGoogleWords create(Ref ref) {
    return subtitleGoogleWords(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubtitleGoogleWords value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubtitleGoogleWords>(value),
    );
  }
}

String _$subtitleGoogleWordsHash() =>
    r'fca5efe9d5a66d33861f0cc0b336f3b1a60f873b';

/// Background upload of the photos a publish declared (good-looking-web T18).
/// keepAlive, so uploads outlive the words table (sad §8).

@ProviderFor(photoUploadService)
final photoUploadServiceProvider = PhotoUploadServiceProvider._();

/// Background upload of the photos a publish declared (good-looking-web T18).
/// keepAlive, so uploads outlive the words table (sad §8).

final class PhotoUploadServiceProvider extends $FunctionalProvider<
    PhotoUploadService,
    PhotoUploadService,
    PhotoUploadService> with $Provider<PhotoUploadService> {
  /// Background upload of the photos a publish declared (good-looking-web T18).
  /// keepAlive, so uploads outlive the words table (sad §8).
  PhotoUploadServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'photoUploadServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$photoUploadServiceHash();

  @$internal
  @override
  $ProviderElement<PhotoUploadService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PhotoUploadService create(Ref ref) {
    return photoUploadService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhotoUploadService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhotoUploadService>(value),
    );
  }
}

String _$photoUploadServiceHash() =>
    r'8c9008e9902f73f6fe215aff73ac7796edf87107';

@ProviderFor(collectionById)
final collectionByIdProvider = CollectionByIdFamily._();

final class CollectionByIdProvider extends $FunctionalProvider<
        AsyncValue<WordCollection?>, WordCollection?, FutureOr<WordCollection?>>
    with $FutureModifier<WordCollection?>, $FutureProvider<WordCollection?> {
  CollectionByIdProvider._(
      {required CollectionByIdFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'collectionByIdProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionByIdHash();

  @override
  String toString() {
    return r'collectionByIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<WordCollection?> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<WordCollection?> create(Ref ref) {
    final argument = this.argument as String;
    return collectionById(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CollectionByIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$collectionByIdHash() => r'ad2b3bf6ef382c136b9269914067acfeafcd7c90';

final class CollectionByIdFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<WordCollection?>, String> {
  CollectionByIdFamily._()
      : super(
          retry: null,
          name: r'collectionByIdProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  CollectionByIdProvider call(
    String collectionId,
  ) =>
      CollectionByIdProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'collectionByIdProvider';
}

/// One level of the Collections screen (collections-screen T8): the folders
/// and collections in [folderId], null being the top level, that are not in
/// the bin, by order, re-emitted after every write.

@ProviderFor(collectionLevel)
final collectionLevelProvider = CollectionLevelFamily._();

/// One level of the Collections screen (collections-screen T8): the folders
/// and collections in [folderId], null being the top level, that are not in
/// the bin, by order, re-emitted after every write.

final class CollectionLevelProvider extends $FunctionalProvider<
        AsyncValue<List<LevelItem>>, List<LevelItem>, Stream<List<LevelItem>>>
    with $FutureModifier<List<LevelItem>>, $StreamProvider<List<LevelItem>> {
  /// One level of the Collections screen (collections-screen T8): the folders
  /// and collections in [folderId], null being the top level, that are not in
  /// the bin, by order, re-emitted after every write.
  CollectionLevelProvider._(
      {required CollectionLevelFamily super.from,
      required String? super.argument})
      : super(
          retry: null,
          name: r'collectionLevelProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionLevelHash();

  @override
  String toString() {
    return r'collectionLevelProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<LevelItem>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<LevelItem>> create(Ref ref) {
    final argument = this.argument as String?;
    return collectionLevel(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CollectionLevelProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$collectionLevelHash() => r'35c09f3e0dc5b9ca13c5d35021e6ce1ef3d65d15';

/// One level of the Collections screen (collections-screen T8): the folders
/// and collections in [folderId], null being the top level, that are not in
/// the bin, by order, re-emitted after every write.

final class CollectionLevelFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<LevelItem>>, String?> {
  CollectionLevelFamily._()
      : super(
          retry: null,
          name: r'collectionLevelProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// One level of the Collections screen (collections-screen T8): the folders
  /// and collections in [folderId], null being the top level, that are not in
  /// the bin, by order, re-emitted after every write.

  CollectionLevelProvider call(
    String? folderId,
  ) =>
      CollectionLevelProvider._(argument: folderId, from: this);

  @override
  String toString() => r'collectionLevelProvider';
}

/// Every collection that is not in the bin, empty ones too, for the
/// Collections search and the tag counts (collection-tags ADR-0006); one
/// emission per burst of writes.

@ProviderFor(collectionSummaries)
final collectionSummariesProvider = CollectionSummariesProvider._();

/// Every collection that is not in the bin, empty ones too, for the
/// Collections search and the tag counts (collection-tags ADR-0006); one
/// emission per burst of writes.

final class CollectionSummariesProvider extends $FunctionalProvider<
        AsyncValue<List<CollectionSummary>>,
        List<CollectionSummary>,
        Stream<List<CollectionSummary>>>
    with
        $FutureModifier<List<CollectionSummary>>,
        $StreamProvider<List<CollectionSummary>> {
  /// Every collection that is not in the bin, empty ones too, for the
  /// Collections search and the tag counts (collection-tags ADR-0006); one
  /// emission per burst of writes.
  CollectionSummariesProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'collectionSummariesProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionSummariesHash();

  @$internal
  @override
  $StreamProviderElement<List<CollectionSummary>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<CollectionSummary>> create(Ref ref) {
    return collectionSummaries(ref);
  }
}

String _$collectionSummariesHash() =>
    r'e728a8708419084d7a2350ad47bd8d86dc8fb691';

/// Every collection and folder outside the bin with their words and boxes,
/// for the learning-progress pages (owner 2026-11-26).

@ProviderFor(learningData)
final learningDataProvider = LearningDataProvider._();

/// Every collection and folder outside the bin with their words and boxes,
/// for the learning-progress pages (owner 2026-11-26).

final class LearningDataProvider extends $FunctionalProvider<
        AsyncValue<
            ({
              List<WordCollection> collections,
              List<CollectionFolder> folders,
            })>,
        ({
          List<WordCollection> collections,
          List<CollectionFolder> folders,
        }),
        Stream<
            ({
              List<WordCollection> collections,
              List<CollectionFolder> folders,
            })>>
    with
        $FutureModifier<
            ({
              List<WordCollection> collections,
              List<CollectionFolder> folders,
            })>,
        $StreamProvider<
            ({
              List<WordCollection> collections,
              List<CollectionFolder> folders,
            })> {
  /// Every collection and folder outside the bin with their words and boxes,
  /// for the learning-progress pages (owner 2026-11-26).
  LearningDataProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learningDataProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learningDataHash();

  @$internal
  @override
  $StreamProviderElement<
      ({
        List<WordCollection> collections,
        List<CollectionFolder> folders,
      })> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<
      ({
        List<WordCollection> collections,
        List<CollectionFolder> folders,
      })> create(Ref ref) {
    return learningData(ref);
  }
}

String _$learningDataHash() => r'ade3413ddaf7abe0330f9b728679fa324696bba2';

/// The whole tag library, forgotten entries included (collection-tags
/// ADR-0009).

@ProviderFor(tagLibrary)
final tagLibraryProvider = TagLibraryProvider._();

/// The whole tag library, forgotten entries included (collection-tags
/// ADR-0009).

final class TagLibraryProvider extends $FunctionalProvider<
        AsyncValue<List<TagLibraryEntry>>,
        List<TagLibraryEntry>,
        Stream<List<TagLibraryEntry>>>
    with
        $FutureModifier<List<TagLibraryEntry>>,
        $StreamProvider<List<TagLibraryEntry>> {
  /// The whole tag library, forgotten entries included (collection-tags
  /// ADR-0009).
  TagLibraryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'tagLibraryProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$tagLibraryHash();

  @$internal
  @override
  $StreamProviderElement<List<TagLibraryEntry>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<TagLibraryEntry>> create(Ref ref) {
    return tagLibrary(ref);
  }
}

String _$tagLibraryHash() => r'fa2e6b23b96de113752f004b78bf4e3279e69bc7';

/// The stored name of one collection (collections-screen T14): the main
/// screen's title. Null before the backfill; callers show the date name.

@ProviderFor(collectionName)
final collectionNameProvider = CollectionNameFamily._();

/// The stored name of one collection (collections-screen T14): the main
/// screen's title. Null before the backfill; callers show the date name.

final class CollectionNameProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, Stream<String?>>
    with $FutureModifier<String?>, $StreamProvider<String?> {
  /// The stored name of one collection (collections-screen T14): the main
  /// screen's title. Null before the backfill; callers show the date name.
  CollectionNameProvider._(
      {required CollectionNameFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'collectionNameProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionNameHash();

  @override
  String toString() {
    return r'collectionNameProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<String?> create(Ref ref) {
    final argument = this.argument as String;
    return collectionName(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CollectionNameProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$collectionNameHash() => r'8a07f2bd9b41c3855b426acf2b30592f9ccd9978';

/// The stored name of one collection (collections-screen T14): the main
/// screen's title. Null before the backfill; callers show the date name.

final class CollectionNameFamily extends $Family
    with $FunctionalFamilyOverride<Stream<String?>, String> {
  CollectionNameFamily._()
      : super(
          retry: null,
          name: r'collectionNameProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// The stored name of one collection (collections-screen T14): the main
  /// screen's title. Null before the backfill; callers show the date name.

  CollectionNameProvider call(
    String collectionId,
  ) =>
      CollectionNameProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'collectionNameProvider';
}

/// The stored name of collection [collectionId] with its [NameKind], for the
/// main screen's title (collection-naming).

@ProviderFor(collectionNaming)
final collectionNamingProvider = CollectionNamingFamily._();

/// The stored name of collection [collectionId] with its [NameKind], for the
/// main screen's title (collection-naming).

final class CollectionNamingProvider extends $FunctionalProvider<
        AsyncValue<
            ({
              NameKind kind,
              String? name,
            })?>,
        ({
          NameKind kind,
          String? name,
        })?,
        Stream<
            ({
              NameKind kind,
              String? name,
            })?>>
    with
        $FutureModifier<
            ({
              NameKind kind,
              String? name,
            })?>,
        $StreamProvider<
            ({
              NameKind kind,
              String? name,
            })?> {
  /// The stored name of collection [collectionId] with its [NameKind], for the
  /// main screen's title (collection-naming).
  CollectionNamingProvider._(
      {required CollectionNamingFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'collectionNamingProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionNamingHash();

  @override
  String toString() {
    return r'collectionNamingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<
      ({
        NameKind kind,
        String? name,
      })?> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<
      ({
        NameKind kind,
        String? name,
      })?> create(Ref ref) {
    final argument = this.argument as String;
    return collectionNaming(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CollectionNamingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$collectionNamingHash() => r'eacf5846b5e9db437f2f039634d17ff5f7715b0c';

/// The stored name of collection [collectionId] with its [NameKind], for the
/// main screen's title (collection-naming).

final class CollectionNamingFamily extends $Family
    with
        $FunctionalFamilyOverride<
            Stream<
                ({
                  NameKind kind,
                  String? name,
                })?>,
            String> {
  CollectionNamingFamily._()
      : super(
          retry: null,
          name: r'collectionNamingProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// The stored name of collection [collectionId] with its [NameKind], for the
  /// main screen's title (collection-naming).

  CollectionNamingProvider call(
    String collectionId,
  ) =>
      CollectionNamingProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'collectionNamingProvider';
}

/// Every folder, binned ones too, for the Collections path and the tree.

@ProviderFor(collectionFolders)
final collectionFoldersProvider = CollectionFoldersProvider._();

/// Every folder, binned ones too, for the Collections path and the tree.

final class CollectionFoldersProvider extends $FunctionalProvider<
        AsyncValue<List<CollectionFolder>>,
        List<CollectionFolder>,
        Stream<List<CollectionFolder>>>
    with
        $FutureModifier<List<CollectionFolder>>,
        $StreamProvider<List<CollectionFolder>> {
  /// Every folder, binned ones too, for the Collections path and the tree.
  CollectionFoldersProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'collectionFoldersProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$collectionFoldersHash();

  @$internal
  @override
  $StreamProviderElement<List<CollectionFolder>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<CollectionFolder>> create(Ref ref) {
    return collectionFolders(ref);
  }
}

String _$collectionFoldersHash() => r'0201bdb7340183c54b86017aa80dc98dee5f1df7';

/// Whether the word list is in drag-and-drop (reorder) mode. A pure display
/// preference: it lives here rather than on `WordCollection` because it is not
/// session data and must never reach Isar (task-13), and `keepAlive` because
/// the Settings screen is the only writer while the input screen is the only
/// reader -- autoDispose would drop the value when Settings is popped.

@ProviderFor(DragMode)
final dragModeProvider = DragModeProvider._();

/// Whether the word list is in drag-and-drop (reorder) mode. A pure display
/// preference: it lives here rather than on `WordCollection` because it is not
/// session data and must never reach Isar (task-13), and `keepAlive` because
/// the Settings screen is the only writer while the input screen is the only
/// reader -- autoDispose would drop the value when Settings is popped.
final class DragModeProvider extends $NotifierProvider<DragMode, bool> {
  /// Whether the word list is in drag-and-drop (reorder) mode. A pure display
  /// preference: it lives here rather than on `WordCollection` because it is not
  /// session data and must never reach Isar (task-13), and `keepAlive` because
  /// the Settings screen is the only writer while the input screen is the only
  /// reader -- autoDispose would drop the value when Settings is popped.
  DragModeProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'dragModeProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$dragModeHash();

  @$internal
  @override
  DragMode create() => DragMode();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$dragModeHash() => r'6c8be31e69381c41da06163dfa7a77cfa9c1bb89';

/// Whether the word list is in drag-and-drop (reorder) mode. A pure display
/// preference: it lives here rather than on `WordCollection` because it is not
/// session data and must never reach Isar (task-13), and `keepAlive` because
/// the Settings screen is the only writer while the input screen is the only
/// reader -- autoDispose would drop the value when Settings is popped.

abstract class _$DragMode extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<bool, bool>, bool, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The learner's word detail mode. Unlike drag mode it survives a restart, so
/// it is persisted under one preferences key; it is still a display preference
/// and never goes on `WordCollection`. Starts as [WordDetailMode.translation] and
/// switches once the stored value is read ([loaded]).

@ProviderFor(WordDetailModeNotifier)
final wordDetailModeProvider = WordDetailModeNotifierProvider._();

/// The learner's word detail mode. Unlike drag mode it survives a restart, so
/// it is persisted under one preferences key; it is still a display preference
/// and never goes on `WordCollection`. Starts as [WordDetailMode.translation] and
/// switches once the stored value is read ([loaded]).
final class WordDetailModeNotifierProvider
    extends $NotifierProvider<WordDetailModeNotifier, WordDetailMode> {
  /// The learner's word detail mode. Unlike drag mode it survives a restart, so
  /// it is persisted under one preferences key; it is still a display preference
  /// and never goes on `WordCollection`. Starts as [WordDetailMode.translation] and
  /// switches once the stored value is read ([loaded]).
  WordDetailModeNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'wordDetailModeProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$wordDetailModeNotifierHash();

  @$internal
  @override
  WordDetailModeNotifier create() => WordDetailModeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WordDetailMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WordDetailMode>(value),
    );
  }
}

String _$wordDetailModeNotifierHash() =>
    r'45973bab20f05a4640eaf6cb6cbd04bff4126d76';

/// The learner's word detail mode. Unlike drag mode it survives a restart, so
/// it is persisted under one preferences key; it is still a display preference
/// and never goes on `WordCollection`. Starts as [WordDetailMode.translation] and
/// switches once the stored value is read ([loaded]).

abstract class _$WordDetailModeNotifier extends $Notifier<WordDetailMode> {
  WordDetailMode build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<WordDetailMode, WordDetailMode>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<WordDetailMode, WordDetailMode>,
        WordDetailMode,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The learn preset, enabled exercises and words per session; persisted like
/// [WordDetailModeNotifier]. Starts as Balanced / its set / all words and
/// switches once the stored values are read ([loaded]).

@ProviderFor(LearnSettingsNotifier)
final learnSettingsProvider = LearnSettingsNotifierProvider._();

/// The learn preset, enabled exercises and words per session; persisted like
/// [WordDetailModeNotifier]. Starts as Balanced / its set / all words and
/// switches once the stored values are read ([loaded]).
final class LearnSettingsNotifierProvider
    extends $NotifierProvider<LearnSettingsNotifier, LearnSettings> {
  /// The learn preset, enabled exercises and words per session; persisted like
  /// [WordDetailModeNotifier]. Starts as Balanced / its set / all words and
  /// switches once the stored values are read ([loaded]).
  LearnSettingsNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learnSettingsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learnSettingsNotifierHash();

  @$internal
  @override
  LearnSettingsNotifier create() => LearnSettingsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LearnSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LearnSettings>(value),
    );
  }
}

String _$learnSettingsNotifierHash() =>
    r'6ba5822e47837e70ee80a57b34cf031f60e9867b';

/// The learn preset, enabled exercises and words per session; persisted like
/// [WordDetailModeNotifier]. Starts as Balanced / its set / all words and
/// switches once the stored values are read ([loaded]).

abstract class _$LearnSettingsNotifier extends $Notifier<LearnSettings> {
  LearnSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LearnSettings, LearnSettings>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<LearnSettings, LearnSettings>,
        LearnSettings,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Index of the session group a collection's learner played last, if any.

@ProviderFor(LearnLastGroupNotifier)
final learnLastGroupProvider = LearnLastGroupNotifierFamily._();

/// Index of the session group a collection's learner played last, if any.
final class LearnLastGroupNotifierProvider
    extends $NotifierProvider<LearnLastGroupNotifier, int?> {
  /// Index of the session group a collection's learner played last, if any.
  LearnLastGroupNotifierProvider._(
      {required LearnLastGroupNotifierFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'learnLastGroupProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learnLastGroupNotifierHash();

  @override
  String toString() {
    return r'learnLastGroupProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  LearnLastGroupNotifier create() => LearnLastGroupNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is LearnLastGroupNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$learnLastGroupNotifierHash() =>
    r'5915809e9d038b59f145437d0a69fa3f0a88da30';

/// Index of the session group a collection's learner played last, if any.

final class LearnLastGroupNotifierFamily extends $Family
    with
        $ClassFamilyOverride<LearnLastGroupNotifier, int?, int?, int?, String> {
  LearnLastGroupNotifierFamily._()
      : super(
          retry: null,
          name: r'learnLastGroupProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: false,
        );

  /// Index of the session group a collection's learner played last, if any.

  LearnLastGroupNotifierProvider call(
    String collectionId,
  ) =>
      LearnLastGroupNotifierProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'learnLastGroupProvider';
}

/// Index of the session group a collection's learner played last, if any.

abstract class _$LearnLastGroupNotifier extends $Notifier<int?> {
  late final _$args = ref.$arg as String;
  String get collectionId => _$args;

  int? build(
    String collectionId,
  );
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int?, int?>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<int?, int?>, int?, Object?, Object?>;
    return element.handleCreate(
        ref,
        () => build(
              _$args,
            ));
  }
}

/// The speech recognition engine for Talk with AI's hold-to-talk, picked in
/// Learn settings (learn-redesign AC-28, ADR-0009 Amendment); persisted like
/// [LearnSettingsNotifier]. Starts as [SpeechEngine.speechToText].

@ProviderFor(SpeechEngineNotifier)
final speechEngineProvider = SpeechEngineNotifierProvider._();

/// The speech recognition engine for Talk with AI's hold-to-talk, picked in
/// Learn settings (learn-redesign AC-28, ADR-0009 Amendment); persisted like
/// [LearnSettingsNotifier]. Starts as [SpeechEngine.speechToText].
final class SpeechEngineNotifierProvider
    extends $NotifierProvider<SpeechEngineNotifier, SpeechEngine> {
  /// The speech recognition engine for Talk with AI's hold-to-talk, picked in
  /// Learn settings (learn-redesign AC-28, ADR-0009 Amendment); persisted like
  /// [LearnSettingsNotifier]. Starts as [SpeechEngine.speechToText].
  SpeechEngineNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'speechEngineProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$speechEngineNotifierHash();

  @$internal
  @override
  SpeechEngineNotifier create() => SpeechEngineNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpeechEngine value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpeechEngine>(value),
    );
  }
}

String _$speechEngineNotifierHash() =>
    r'532fee4e08a2716341381dd69d0d480bf3c95031';

/// The speech recognition engine for Talk with AI's hold-to-talk, picked in
/// Learn settings (learn-redesign AC-28, ADR-0009 Amendment); persisted like
/// [LearnSettingsNotifier]. Starts as [SpeechEngine.speechToText].

abstract class _$SpeechEngineNotifier extends $Notifier<SpeechEngine> {
  SpeechEngine build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SpeechEngine, SpeechEngine>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<SpeechEngine, SpeechEngine>,
        SpeechEngine,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The hold-to-talk input of the engine picked in Learn settings (AC-25,
/// AC-28, ADR-0009); overridden with a fake in tests.

@ProviderFor(speechInput)
final speechInputProvider = SpeechInputProvider._();

/// The hold-to-talk input of the engine picked in Learn settings (AC-25,
/// AC-28, ADR-0009); overridden with a fake in tests.

final class SpeechInputProvider
    extends $FunctionalProvider<SpeechInput, SpeechInput, SpeechInput>
    with $Provider<SpeechInput> {
  /// The hold-to-talk input of the engine picked in Learn settings (AC-25,
  /// AC-28, ADR-0009); overridden with a fake in tests.
  SpeechInputProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'speechInputProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$speechInputHash();

  @$internal
  @override
  $ProviderElement<SpeechInput> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SpeechInput create(Ref ref) {
    return speechInput(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpeechInput value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpeechInput>(value),
    );
  }
}

String _$speechInputHash() => r'933b543108b8341624512d9c72c7fa768c639f3e';

/// Whether speech_to_text must recognise on the phone only (owner,
/// 2026-10-24: show and pick the recognition mode on the Talk screen). Off
/// by default: the phone's recognizer may use Apple's or Google's servers
/// when online, usually more accurate. speech_to_text_pro has no such mode.

@ProviderFor(SpeechOnDeviceNotifier)
final speechOnDeviceProvider = SpeechOnDeviceNotifierProvider._();

/// Whether speech_to_text must recognise on the phone only (owner,
/// 2026-10-24: show and pick the recognition mode on the Talk screen). Off
/// by default: the phone's recognizer may use Apple's or Google's servers
/// when online, usually more accurate. speech_to_text_pro has no such mode.
final class SpeechOnDeviceNotifierProvider
    extends $NotifierProvider<SpeechOnDeviceNotifier, bool> {
  /// Whether speech_to_text must recognise on the phone only (owner,
  /// 2026-10-24: show and pick the recognition mode on the Talk screen). Off
  /// by default: the phone's recognizer may use Apple's or Google's servers
  /// when online, usually more accurate. speech_to_text_pro has no such mode.
  SpeechOnDeviceNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'speechOnDeviceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$speechOnDeviceNotifierHash();

  @$internal
  @override
  SpeechOnDeviceNotifier create() => SpeechOnDeviceNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$speechOnDeviceNotifierHash() =>
    r'091051f2937519890dcacebe86858e9505232f39';

/// Whether speech_to_text must recognise on the phone only (owner,
/// 2026-10-24: show and pick the recognition mode on the Talk screen). Off
/// by default: the phone's recognizer may use Apple's or Google's servers
/// when online, usually more accurate. speech_to_text_pro has no such mode.

abstract class _$SpeechOnDeviceNotifier extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<bool, bool>, bool, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Whether Talk with AI is hands-free (learn-redesign AC-29, owner
/// 2026-10-24): it listens at once, a pause sends, the AI's reply is spoken
/// and then it listens again. On by default; the Talk bar's headset and
/// Learn settings switch it.

@ProviderFor(HandsFreeNotifier)
final handsFreeProvider = HandsFreeNotifierProvider._();

/// Whether Talk with AI is hands-free (learn-redesign AC-29, owner
/// 2026-10-24): it listens at once, a pause sends, the AI's reply is spoken
/// and then it listens again. On by default; the Talk bar's headset and
/// Learn settings switch it.
final class HandsFreeNotifierProvider
    extends $NotifierProvider<HandsFreeNotifier, bool> {
  /// Whether Talk with AI is hands-free (learn-redesign AC-29, owner
  /// 2026-10-24): it listens at once, a pause sends, the AI's reply is spoken
  /// and then it listens again. On by default; the Talk bar's headset and
  /// Learn settings switch it.
  HandsFreeNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'handsFreeProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$handsFreeNotifierHash();

  @$internal
  @override
  HandsFreeNotifier create() => HandsFreeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$handsFreeNotifierHash() => r'6c7169ff56ef9ad2cb5dfd45f51e490b4ea61cb4';

/// Whether Talk with AI is hands-free (learn-redesign AC-29, owner
/// 2026-10-24): it listens at once, a pause sends, the AI's reply is spoken
/// and then it listens again. On by default; the Talk bar's headset and
/// Learn settings switch it.

abstract class _$HandsFreeNotifier extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<bool, bool>, bool, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The hands-free pause in seconds, one of [talkPauseChoices]; 10 by default
/// (owner, 2026-10-24: 4 s sent replies too soon).

@ProviderFor(TalkPauseNotifier)
final talkPauseProvider = TalkPauseNotifierProvider._();

/// The hands-free pause in seconds, one of [talkPauseChoices]; 10 by default
/// (owner, 2026-10-24: 4 s sent replies too soon).
final class TalkPauseNotifierProvider
    extends $NotifierProvider<TalkPauseNotifier, int> {
  /// The hands-free pause in seconds, one of [talkPauseChoices]; 10 by default
  /// (owner, 2026-10-24: 4 s sent replies too soon).
  TalkPauseNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'talkPauseProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$talkPauseNotifierHash();

  @$internal
  @override
  TalkPauseNotifier create() => TalkPauseNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$talkPauseNotifierHash() => r'fd2145d6a99593fa4a6b0a155e32127ff709cd66';

/// The hands-free pause in seconds, one of [talkPauseChoices]; 10 by default
/// (owner, 2026-10-24: 4 s sent replies too soon).

abstract class _$TalkPauseNotifier extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element = ref.element
        as $ClassProviderElement<AnyNotifier<int, int>, int, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The voice Talk with AI speaks with, picked in Learn settings (AC-30);
/// null for the best installed voice.

@ProviderFor(TtsVoiceNotifier)
final ttsVoiceProvider = TtsVoiceNotifierProvider._();

/// The voice Talk with AI speaks with, picked in Learn settings (AC-30);
/// null for the best installed voice.
final class TtsVoiceNotifierProvider
    extends $NotifierProvider<TtsVoiceNotifier, VoiceId?> {
  /// The voice Talk with AI speaks with, picked in Learn settings (AC-30);
  /// null for the best installed voice.
  TtsVoiceNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'ttsVoiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$ttsVoiceNotifierHash();

  @$internal
  @override
  TtsVoiceNotifier create() => TtsVoiceNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoiceId? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoiceId?>(value),
    );
  }
}

String _$ttsVoiceNotifierHash() => r'0309563bfd386ef1122d953f92dd6b21affc32ef';

/// The voice Talk with AI speaks with, picked in Learn settings (AC-30);
/// null for the best installed voice.

abstract class _$TtsVoiceNotifier extends $Notifier<VoiceId?> {
  VoiceId? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VoiceId?, VoiceId?>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<VoiceId?, VoiceId?>, VoiceId?, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Who speaks Talk with AI's lines, picked in Learn settings (openai-voice,
/// owner 2026-10-24; AC-31): OpenAI's natural voice by default.

@ProviderFor(VoiceSourceNotifier)
final voiceSourceProvider = VoiceSourceNotifierProvider._();

/// Who speaks Talk with AI's lines, picked in Learn settings (openai-voice,
/// owner 2026-10-24; AC-31): OpenAI's natural voice by default.
final class VoiceSourceNotifierProvider
    extends $NotifierProvider<VoiceSourceNotifier, VoiceSource> {
  /// Who speaks Talk with AI's lines, picked in Learn settings (openai-voice,
  /// owner 2026-10-24; AC-31): OpenAI's natural voice by default.
  VoiceSourceNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'voiceSourceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$voiceSourceNotifierHash();

  @$internal
  @override
  VoiceSourceNotifier create() => VoiceSourceNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoiceSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoiceSource>(value),
    );
  }
}

String _$voiceSourceNotifierHash() =>
    r'8150f284af34427fbd5997c4c037239d4966da7a';

/// Who speaks Talk with AI's lines, picked in Learn settings (openai-voice,
/// owner 2026-10-24; AC-31): OpenAI's natural voice by default.

abstract class _$VoiceSourceNotifier extends $Notifier<VoiceSource> {
  VoiceSource build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VoiceSource, VoiceSource>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<VoiceSource, VoiceSource>, VoiceSource, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The Learn flow's practice after the cards, picked in Learn settings
/// (gap-read, owner 2026-11-25): the exercises by default.

@ProviderFor(LearnPracticeNotifier)
final learnPracticeProvider = LearnPracticeNotifierProvider._();

/// The Learn flow's practice after the cards, picked in Learn settings
/// (gap-read, owner 2026-11-25): the exercises by default.
final class LearnPracticeNotifierProvider
    extends $NotifierProvider<LearnPracticeNotifier, LearnPractice> {
  /// The Learn flow's practice after the cards, picked in Learn settings
  /// (gap-read, owner 2026-11-25): the exercises by default.
  LearnPracticeNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learnPracticeProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learnPracticeNotifierHash();

  @$internal
  @override
  LearnPracticeNotifier create() => LearnPracticeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LearnPractice value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LearnPractice>(value),
    );
  }
}

String _$learnPracticeNotifierHash() =>
    r'5f3623362e8af7539ec04220b0dcd611d930730a';

/// The Learn flow's practice after the cards, picked in Learn settings
/// (gap-read, owner 2026-11-25): the exercises by default.

abstract class _$LearnPracticeNotifier extends $Notifier<LearnPractice> {
  LearnPractice build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LearnPractice, LearnPractice>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<LearnPractice, LearnPractice>,
        LearnPractice,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The side the exercises' recall cards show first (learn-session, owner
/// 2026-11-26): `'uk'` (see the Ukrainian, recall the English; the default)
/// or `'en'`. The direction button sets it for every later card, and it is
/// kept for the next session.

@ProviderFor(RecallSideNotifier)
final recallSideProvider = RecallSideNotifierProvider._();

/// The side the exercises' recall cards show first (learn-session, owner
/// 2026-11-26): `'uk'` (see the Ukrainian, recall the English; the default)
/// or `'en'`. The direction button sets it for every later card, and it is
/// kept for the next session.
final class RecallSideNotifierProvider
    extends $NotifierProvider<RecallSideNotifier, String> {
  /// The side the exercises' recall cards show first (learn-session, owner
  /// 2026-11-26): `'uk'` (see the Ukrainian, recall the English; the default)
  /// or `'en'`. The direction button sets it for every later card, and it is
  /// kept for the next session.
  RecallSideNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'recallSideProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$recallSideNotifierHash();

  @$internal
  @override
  RecallSideNotifier create() => RecallSideNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$recallSideNotifierHash() =>
    r'fbb6ecb58f24f018a82aa3886ac11c5f2a14e286';

/// The side the exercises' recall cards show first (learn-session, owner
/// 2026-11-26): `'uk'` (see the Ukrainian, recall the English; the default)
/// or `'en'`. The direction button sets it for every later card, and it is
/// kept for the next session.

abstract class _$RecallSideNotifier extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<String, String>, String, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(learnShareStore)
final learnShareStoreProvider = LearnShareStoreProvider._();

final class LearnShareStoreProvider extends $FunctionalProvider<LearnShareStore,
    LearnShareStore, LearnShareStore> with $Provider<LearnShareStore> {
  LearnShareStoreProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learnShareStoreProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learnShareStoreHash();

  @$internal
  @override
  $ProviderElement<LearnShareStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LearnShareStore create(Ref ref) {
    return learnShareStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LearnShareStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LearnShareStore>(value),
    );
  }
}

String _$learnShareStoreHash() => r'd4f8f0137ba4a004f4a982138c483c922b69767b';

/// "Learning now": the collections learned at least once and which are
/// unchecked (learning-progress, owner 2026-11-26). A checked one may send its
/// due words into other collections' sessions.

@ProviderFor(LearningNowNotifier)
final learningNowProvider = LearningNowNotifierProvider._();

/// "Learning now": the collections learned at least once and which are
/// unchecked (learning-progress, owner 2026-11-26). A checked one may send its
/// due words into other collections' sessions.
final class LearningNowNotifierProvider
    extends $NotifierProvider<LearningNowNotifier, LearningNow> {
  /// "Learning now": the collections learned at least once and which are
  /// unchecked (learning-progress, owner 2026-11-26). A checked one may send its
  /// due words into other collections' sessions.
  LearningNowNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'learningNowProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$learningNowNotifierHash();

  @$internal
  @override
  LearningNowNotifier create() => LearningNowNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LearningNow value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LearningNow>(value),
    );
  }
}

String _$learningNowNotifierHash() =>
    r'02d1258de5119f1439d0ab69737f511047641fa6';

/// "Learning now": the collections learned at least once and which are
/// unchecked (learning-progress, owner 2026-11-26). A checked one may send its
/// due words into other collections' sessions.

abstract class _$LearningNowNotifier extends $Notifier<LearningNow> {
  LearningNow build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LearningNow, LearningNow>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<LearningNow, LearningNow>, LearningNow, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Collections settings' "Show learning progress" (learning-progress, owner
/// 2026-11-26): a thin progress line under every tile's picture and under the
/// Words screen's title. Off by default.

@ProviderFor(ShowLearningProgressNotifier)
final showLearningProgressProvider = ShowLearningProgressNotifierProvider._();

/// Collections settings' "Show learning progress" (learning-progress, owner
/// 2026-11-26): a thin progress line under every tile's picture and under the
/// Words screen's title. Off by default.
final class ShowLearningProgressNotifierProvider
    extends $NotifierProvider<ShowLearningProgressNotifier, bool> {
  /// Collections settings' "Show learning progress" (learning-progress, owner
  /// 2026-11-26): a thin progress line under every tile's picture and under the
  /// Words screen's title. Off by default.
  ShowLearningProgressNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'showLearningProgressProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$showLearningProgressNotifierHash();

  @$internal
  @override
  ShowLearningProgressNotifier create() => ShowLearningProgressNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$showLearningProgressNotifierHash() =>
    r'0529ef7749826f65e9e5eed490abc4aafa7a63f2';

/// Collections settings' "Show learning progress" (learning-progress, owner
/// 2026-11-26): a thin progress line under every tile's picture and under the
/// Words screen's title. Off by default.

abstract class _$ShowLearningProgressNotifier extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<bool, bool>, bool, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The OpenAI voice Talk with AI speaks with, one of [openAiVoices]; coral
/// by default (AC-31).

@ProviderFor(OpenAiVoiceNotifier)
final openAiVoiceProvider = OpenAiVoiceNotifierProvider._();

/// The OpenAI voice Talk with AI speaks with, one of [openAiVoices]; coral
/// by default (AC-31).
final class OpenAiVoiceNotifierProvider
    extends $NotifierProvider<OpenAiVoiceNotifier, String> {
  /// The OpenAI voice Talk with AI speaks with, one of [openAiVoices]; coral
  /// by default (AC-31).
  OpenAiVoiceNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'openAiVoiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$openAiVoiceNotifierHash();

  @$internal
  @override
  OpenAiVoiceNotifier create() => OpenAiVoiceNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$openAiVoiceNotifierHash() =>
    r'ae0fce8cd4ec1a066baa0f7867a128da6ea573d8';

/// The OpenAI voice Talk with AI speaks with, one of [openAiVoices]; coral
/// by default (AC-31).

abstract class _$OpenAiVoiceNotifier extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<String, String>, String, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The installed English voices, best first, for the AI voice picker (AC-30).

@ProviderFor(englishVoices)
final englishVoicesProvider = EnglishVoicesProvider._();

/// The installed English voices, best first, for the AI voice picker (AC-30).

final class EnglishVoicesProvider extends $FunctionalProvider<
        AsyncValue<List<TtsVoice>>, List<TtsVoice>, FutureOr<List<TtsVoice>>>
    with $FutureModifier<List<TtsVoice>>, $FutureProvider<List<TtsVoice>> {
  /// The installed English voices, best first, for the AI voice picker (AC-30).
  EnglishVoicesProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'englishVoicesProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$englishVoicesHash();

  @$internal
  @override
  $FutureProviderElement<List<TtsVoice>> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<TtsVoice>> create(Ref ref) {
    return englishVoices(ref);
  }
}

String _$englishVoicesHash() => r'1fdaa43a1eb49d82b3fedfc9069205e72bf851aa';

/// The app's theme, picked on the App settings page (app-themes, owner
/// 2026-10-17); persisted like [WordDetailModeNotifier]. Starts as
/// [AppThemeId.classic] and switches once the stored value is read.

@ProviderFor(AppThemeNotifier)
final appThemeProvider = AppThemeNotifierProvider._();

/// The app's theme, picked on the App settings page (app-themes, owner
/// 2026-10-17); persisted like [WordDetailModeNotifier]. Starts as
/// [AppThemeId.classic] and switches once the stored value is read.
final class AppThemeNotifierProvider
    extends $NotifierProvider<AppThemeNotifier, AppThemeId> {
  /// The app's theme, picked on the App settings page (app-themes, owner
  /// 2026-10-17); persisted like [WordDetailModeNotifier]. Starts as
  /// [AppThemeId.classic] and switches once the stored value is read.
  AppThemeNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'appThemeProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$appThemeNotifierHash();

  @$internal
  @override
  AppThemeNotifier create() => AppThemeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppThemeId value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppThemeId>(value),
    );
  }
}

String _$appThemeNotifierHash() => r'6224233ff14b800d30acbad8a25b501db5c323f0';

/// The app's theme, picked on the App settings page (app-themes, owner
/// 2026-10-17); persisted like [WordDetailModeNotifier]. Starts as
/// [AppThemeId.classic] and switches once the stored value is read.

abstract class _$AppThemeNotifier extends $Notifier<AppThemeId> {
  AppThemeId build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppThemeId, AppThemeId>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AppThemeId, AppThemeId>, AppThemeId, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Adds an import's rows and dialogues, and scene pictures, to a published
/// session (get-words-from-subtitles-improvment ADR-0005); the outbox that
/// uses it is `dialoguePushProvider`.

@ProviderFor(dialoguePushService)
final dialoguePushServiceProvider = DialoguePushServiceProvider._();

/// Adds an import's rows and dialogues, and scene pictures, to a published
/// session (get-words-from-subtitles-improvment ADR-0005); the outbox that
/// uses it is `dialoguePushProvider`.

final class DialoguePushServiceProvider extends $FunctionalProvider<
    DialoguePushService,
    DialoguePushService,
    DialoguePushService> with $Provider<DialoguePushService> {
  /// Adds an import's rows and dialogues, and scene pictures, to a published
  /// session (get-words-from-subtitles-improvment ADR-0005); the outbox that
  /// uses it is `dialoguePushProvider`.
  DialoguePushServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'dialoguePushServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$dialoguePushServiceHash();

  @$internal
  @override
  $ProviderElement<DialoguePushService> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DialoguePushService create(Ref ref) {
    return dialoguePushService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DialoguePushService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DialoguePushService>(value),
    );
  }
}

String _$dialoguePushServiceHash() =>
    r'9bb797404de35c446b3c7b4c3ae6d59018005bba';

/// The "Get dialogues from subtitles" switch in Settings
/// (get-words-from-subtitles-improvment, SCR-03): whether a subtitle import
/// also asks for film dialogues. Persisted like the word detail mode; off
/// until the stored value is read ([loaded]).

@ProviderFor(DialoguesSettingNotifier)
final dialoguesSettingProvider = DialoguesSettingNotifierProvider._();

/// The "Get dialogues from subtitles" switch in Settings
/// (get-words-from-subtitles-improvment, SCR-03): whether a subtitle import
/// also asks for film dialogues. Persisted like the word detail mode; off
/// until the stored value is read ([loaded]).
final class DialoguesSettingNotifierProvider
    extends $NotifierProvider<DialoguesSettingNotifier, bool> {
  /// The "Get dialogues from subtitles" switch in Settings
  /// (get-words-from-subtitles-improvment, SCR-03): whether a subtitle import
  /// also asks for film dialogues. Persisted like the word detail mode; off
  /// until the stored value is read ([loaded]).
  DialoguesSettingNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'dialoguesSettingProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$dialoguesSettingNotifierHash();

  @$internal
  @override
  DialoguesSettingNotifier create() => DialoguesSettingNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$dialoguesSettingNotifierHash() =>
    r'79a0b0141cc70e6d14eb3a468af48a9fb1300bb6';

/// The "Get dialogues from subtitles" switch in Settings
/// (get-words-from-subtitles-improvment, SCR-03): whether a subtitle import
/// also asks for film dialogues. Persisted like the word detail mode; off
/// until the stored value is read ([loaded]).

abstract class _$DialoguesSettingNotifier extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<bool, bool>, bool, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The subtitle import values in Settings (words-from-subtitles, data-model.md
/// Device preferences): one set of level and maximum, the "Update with
/// each import" switch, the translator and the model. Persisted like the word detail mode;
/// starts at [SubtitleImportPrefs.firstLaunch] and switches once the stored
/// values are read ([loaded]). A missing or unknown value keeps its default.

@ProviderFor(SubtitleImportPrefsNotifier)
final subtitleImportPrefsProvider = SubtitleImportPrefsNotifierProvider._();

/// The subtitle import values in Settings (words-from-subtitles, data-model.md
/// Device preferences): one set of level and maximum, the "Update with
/// each import" switch, the translator and the model. Persisted like the word detail mode;
/// starts at [SubtitleImportPrefs.firstLaunch] and switches once the stored
/// values are read ([loaded]). A missing or unknown value keeps its default.
final class SubtitleImportPrefsNotifierProvider extends $NotifierProvider<
    SubtitleImportPrefsNotifier, SubtitleImportPrefs> {
  /// The subtitle import values in Settings (words-from-subtitles, data-model.md
  /// Device preferences): one set of level and maximum, the "Update with
  /// each import" switch, the translator and the model. Persisted like the word detail mode;
  /// starts at [SubtitleImportPrefs.firstLaunch] and switches once the stored
  /// values are read ([loaded]). A missing or unknown value keeps its default.
  SubtitleImportPrefsNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'subtitleImportPrefsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$subtitleImportPrefsNotifierHash();

  @$internal
  @override
  SubtitleImportPrefsNotifier create() => SubtitleImportPrefsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubtitleImportPrefs value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubtitleImportPrefs>(value),
    );
  }
}

String _$subtitleImportPrefsNotifierHash() =>
    r'62a46bccde782750c8ef15315e616046294235bb';

/// The subtitle import values in Settings (words-from-subtitles, data-model.md
/// Device preferences): one set of level and maximum, the "Update with
/// each import" switch, the translator and the model. Persisted like the word detail mode;
/// starts at [SubtitleImportPrefs.firstLaunch] and switches once the stored
/// values are read ([loaded]). A missing or unknown value keeps its default.

abstract class _$SubtitleImportPrefsNotifier
    extends $Notifier<SubtitleImportPrefs> {
  SubtitleImportPrefs build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SubtitleImportPrefs, SubtitleImportPrefs>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<SubtitleImportPrefs, SubtitleImportPrefs>,
        SubtitleImportPrefs,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The PDF import's own maximum, level and Rules: starts at 20, the subtitle
/// import's level and [pdfDefaultRules], and keeps what each import used.
/// Never writes the subtitle keys.

@ProviderFor(PdfImportPrefsNotifier)
final pdfImportPrefsProvider = PdfImportPrefsNotifierProvider._();

/// The PDF import's own maximum, level and Rules: starts at 20, the subtitle
/// import's level and [pdfDefaultRules], and keeps what each import used.
/// Never writes the subtitle keys.
final class PdfImportPrefsNotifierProvider
    extends $NotifierProvider<PdfImportPrefsNotifier, PdfImportPrefs> {
  /// The PDF import's own maximum, level and Rules: starts at 20, the subtitle
  /// import's level and [pdfDefaultRules], and keeps what each import used.
  /// Never writes the subtitle keys.
  PdfImportPrefsNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'pdfImportPrefsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$pdfImportPrefsNotifierHash();

  @$internal
  @override
  PdfImportPrefsNotifier create() => PdfImportPrefsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PdfImportPrefs value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PdfImportPrefs>(value),
    );
  }
}

String _$pdfImportPrefsNotifierHash() =>
    r'baf4f9c4a18f765bb201969706277d63c7fde1a0';

/// The PDF import's own maximum, level and Rules: starts at 20, the subtitle
/// import's level and [pdfDefaultRules], and keeps what each import used.
/// Never writes the subtitle keys.

abstract class _$PdfImportPrefsNotifier extends $Notifier<PdfImportPrefs> {
  PdfImportPrefs build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PdfImportPrefs, PdfImportPrefs>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<PdfImportPrefs, PdfImportPrefs>,
        PdfImportPrefs,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// How many imports showed the highlight coach card ("Mark the words you must
/// learn (it is optional)") over the PDF / web-page highlight view. The card
/// shows on the first [shows] imports, once per import (owner, 2026-11-23).

@ProviderFor(HighlightCoachSeenNotifier)
final highlightCoachSeenProvider = HighlightCoachSeenNotifierProvider._();

/// How many imports showed the highlight coach card ("Mark the words you must
/// learn (it is optional)") over the PDF / web-page highlight view. The card
/// shows on the first [shows] imports, once per import (owner, 2026-11-23).
final class HighlightCoachSeenNotifierProvider
    extends $NotifierProvider<HighlightCoachSeenNotifier, int> {
  /// How many imports showed the highlight coach card ("Mark the words you must
  /// learn (it is optional)") over the PDF / web-page highlight view. The card
  /// shows on the first [shows] imports, once per import (owner, 2026-11-23).
  HighlightCoachSeenNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'highlightCoachSeenProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$highlightCoachSeenNotifierHash();

  @$internal
  @override
  HighlightCoachSeenNotifier create() => HighlightCoachSeenNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$highlightCoachSeenNotifierHash() =>
    r'fc4de22754cc7a2f5fdc5cf6422d2005a6578073';

/// How many imports showed the highlight coach card ("Mark the words you must
/// learn (it is optional)") over the PDF / web-page highlight view. The card
/// shows on the first [shows] imports, once per import (owner, 2026-11-23).

abstract class _$HighlightCoachSeenNotifier extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element = ref.element
        as $ClassProviderElement<AnyNotifier<int, int>, int, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The photo tab's top, in logical pixels from the top of the main screen's
/// words page (side-bar-for-main-screen, sad §4). The learner drags the tab
/// up or down and the height is kept across restarts (spec AC-14). A display
/// preference: never on `WordCollection`. Clamped on use by the tab ([clamp]).

@ProviderFor(PhotoTabTopNotifier)
final photoTabTopProvider = PhotoTabTopNotifierProvider._();

/// The photo tab's top, in logical pixels from the top of the main screen's
/// words page (side-bar-for-main-screen, sad §4). The learner drags the tab
/// up or down and the height is kept across restarts (spec AC-14). A display
/// preference: never on `WordCollection`. Clamped on use by the tab ([clamp]).
final class PhotoTabTopNotifierProvider
    extends $NotifierProvider<PhotoTabTopNotifier, double> {
  /// The photo tab's top, in logical pixels from the top of the main screen's
  /// words page (side-bar-for-main-screen, sad §4). The learner drags the tab
  /// up or down and the height is kept across restarts (spec AC-14). A display
  /// preference: never on `WordCollection`. Clamped on use by the tab ([clamp]).
  PhotoTabTopNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'photoTabTopProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$photoTabTopNotifierHash();

  @$internal
  @override
  PhotoTabTopNotifier create() => PhotoTabTopNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$photoTabTopNotifierHash() =>
    r'64d44d57f4fa1cfe9a9043c6528efcacf16be923';

/// The photo tab's top, in logical pixels from the top of the main screen's
/// words page (side-bar-for-main-screen, sad §4). The learner drags the tab
/// up or down and the height is kept across restarts (spec AC-14). A display
/// preference: never on `WordCollection`. Clamped on use by the tab ([clamp]).

abstract class _$PhotoTabTopNotifier extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<double, double>, double, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The Words settings' Liquid glass sliders (liquid-glass-tuning, owner
/// 2026-10-19), for the photo tab and the half-open panel. Persisted like
/// [WordDetailModeNotifier], one preferences key per slider; a display
/// preference, never on `WordCollection`. Starts at 100% and switches once
/// the stored values are read ([loaded]).

@ProviderFor(LiquidGlassTuningNotifier)
final liquidGlassTuningProvider = LiquidGlassTuningNotifierProvider._();

/// The Words settings' Liquid glass sliders (liquid-glass-tuning, owner
/// 2026-10-19), for the photo tab and the half-open panel. Persisted like
/// [WordDetailModeNotifier], one preferences key per slider; a display
/// preference, never on `WordCollection`. Starts at 100% and switches once
/// the stored values are read ([loaded]).
final class LiquidGlassTuningNotifierProvider
    extends $NotifierProvider<LiquidGlassTuningNotifier, LiquidGlassTuning> {
  /// The Words settings' Liquid glass sliders (liquid-glass-tuning, owner
  /// 2026-10-19), for the photo tab and the half-open panel. Persisted like
  /// [WordDetailModeNotifier], one preferences key per slider; a display
  /// preference, never on `WordCollection`. Starts at 100% and switches once
  /// the stored values are read ([loaded]).
  LiquidGlassTuningNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'liquidGlassTuningProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$liquidGlassTuningNotifierHash();

  @$internal
  @override
  LiquidGlassTuningNotifier create() => LiquidGlassTuningNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiquidGlassTuning value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiquidGlassTuning>(value),
    );
  }
}

String _$liquidGlassTuningNotifierHash() =>
    r'e3ec385b28a7cd33dd2c48d21cc9669fe6cae99a';

/// The Words settings' Liquid glass sliders (liquid-glass-tuning, owner
/// 2026-10-19), for the photo tab and the half-open panel. Persisted like
/// [WordDetailModeNotifier], one preferences key per slider; a display
/// preference, never on `WordCollection`. Starts at 100% and switches once
/// the stored values are read ([loaded]).

abstract class _$LiquidGlassTuningNotifier
    extends $Notifier<LiquidGlassTuning> {
  LiquidGlassTuning build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LiquidGlassTuning, LiquidGlassTuning>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<LiquidGlassTuning, LiquidGlassTuning>,
        LiquidGlassTuning,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The tags the learner applied from the Collections filter sheet, newest
/// first, at most [keep] (filter-sheet-pills, owner 2026-10-18). Persisted
/// like [WordDetailModeNotifier] under one preferences key, each entry
/// `kind|text`; they feed the sheet's Popular line ([quickTags]).

@ProviderFor(RecentFilterTagsNotifier)
final recentFilterTagsProvider = RecentFilterTagsNotifierProvider._();

/// The tags the learner applied from the Collections filter sheet, newest
/// first, at most [keep] (filter-sheet-pills, owner 2026-10-18). Persisted
/// like [WordDetailModeNotifier] under one preferences key, each entry
/// `kind|text`; they feed the sheet's Popular line ([quickTags]).
final class RecentFilterTagsNotifierProvider
    extends $NotifierProvider<RecentFilterTagsNotifier, List<QuickTag>> {
  /// The tags the learner applied from the Collections filter sheet, newest
  /// first, at most [keep] (filter-sheet-pills, owner 2026-10-18). Persisted
  /// like [WordDetailModeNotifier] under one preferences key, each entry
  /// `kind|text`; they feed the sheet's Popular line ([quickTags]).
  RecentFilterTagsNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'recentFilterTagsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$recentFilterTagsNotifierHash();

  @$internal
  @override
  RecentFilterTagsNotifier create() => RecentFilterTagsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<QuickTag> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<QuickTag>>(value),
    );
  }
}

String _$recentFilterTagsNotifierHash() =>
    r'77536d2475125cb27b9f63ec9d2caef380839c1d';

/// The tags the learner applied from the Collections filter sheet, newest
/// first, at most [keep] (filter-sheet-pills, owner 2026-10-18). Persisted
/// like [WordDetailModeNotifier] under one preferences key, each entry
/// `kind|text`; they feed the sheet's Popular line ([quickTags]).

abstract class _$RecentFilterTagsNotifier extends $Notifier<List<QuickTag>> {
  List<QuickTag> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<QuickTag>, List<QuickTag>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<List<QuickTag>, List<QuickTag>>,
        List<QuickTag>,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}
