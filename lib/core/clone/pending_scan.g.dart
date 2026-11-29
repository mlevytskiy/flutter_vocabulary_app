// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_scan.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The shared page id a link or a scan handed in, until the notice host has
/// shown it (clone-shared-collection ADR-0005, sad §5). The camera path and
/// the scanner path end here.

@ProviderFor(PendingScan)
final pendingScanProvider = PendingScanProvider._();

/// The shared page id a link or a scan handed in, until the notice host has
/// shown it (clone-shared-collection ADR-0005, sad §5). The camera path and
/// the scanner path end here.
final class PendingScanProvider
    extends $NotifierProvider<PendingScan, String?> {
  /// The shared page id a link or a scan handed in, until the notice host has
  /// shown it (clone-shared-collection ADR-0005, sad §5). The camera path and
  /// the scanner path end here.
  PendingScanProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'pendingScanProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$pendingScanHash();

  @$internal
  @override
  PendingScan create() => PendingScan();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$pendingScanHash() => r'12e3d4b3fb748a1639f46e819407a9da80c5a6a2';

/// The shared page id a link or a scan handed in, until the notice host has
/// shown it (clone-shared-collection ADR-0005, sad §5). The camera path and
/// the scanner path end here.

abstract class _$PendingScan extends $Notifier<String?> {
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
