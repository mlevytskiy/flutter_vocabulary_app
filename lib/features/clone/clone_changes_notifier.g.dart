// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clone_changes_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The change lines of one clone, built with `clone_merge` from its stored
/// base, page as last read, words and boxes (sad F7). The state is null when
/// the clone is erased or has no stored page state.

@ProviderFor(CloneChangesNotifier)
final cloneChangesProvider = CloneChangesNotifierFamily._();

/// The change lines of one clone, built with `clone_merge` from its stored
/// base, page as last read, words and boxes (sad F7). The state is null when
/// the clone is erased or has no stored page state.
final class CloneChangesNotifierProvider
    extends $AsyncNotifierProvider<CloneChangesNotifier, CloneChangesState?> {
  /// The change lines of one clone, built with `clone_merge` from its stored
  /// base, page as last read, words and boxes (sad F7). The state is null when
  /// the clone is erased or has no stored page state.
  CloneChangesNotifierProvider._(
      {required CloneChangesNotifierFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'cloneChangesProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$cloneChangesNotifierHash();

  @override
  String toString() {
    return r'cloneChangesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CloneChangesNotifier create() => CloneChangesNotifier();

  @override
  bool operator ==(Object other) {
    return other is CloneChangesNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cloneChangesNotifierHash() =>
    r'33c32625f2e652543fd4266394e29d9ec25ee1df';

/// The change lines of one clone, built with `clone_merge` from its stored
/// base, page as last read, words and boxes (sad F7). The state is null when
/// the clone is erased or has no stored page state.

final class CloneChangesNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
            CloneChangesNotifier,
            AsyncValue<CloneChangesState?>,
            CloneChangesState?,
            FutureOr<CloneChangesState?>,
            String> {
  CloneChangesNotifierFamily._()
      : super(
          retry: null,
          name: r'cloneChangesProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// The change lines of one clone, built with `clone_merge` from its stored
  /// base, page as last read, words and boxes (sad F7). The state is null when
  /// the clone is erased or has no stored page state.

  CloneChangesNotifierProvider call(
    String collectionId,
  ) =>
      CloneChangesNotifierProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'cloneChangesProvider';
}

/// The change lines of one clone, built with `clone_merge` from its stored
/// base, page as last read, words and boxes (sad F7). The state is null when
/// the clone is erased or has no stored page state.

abstract class _$CloneChangesNotifier
    extends $AsyncNotifier<CloneChangesState?> {
  late final _$args = ref.$arg as String;
  String get collectionId => _$args;

  FutureOr<CloneChangesState?> build(
    String collectionId,
  );
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<CloneChangesState?>, CloneChangesState?>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<CloneChangesState?>, CloneChangesState?>,
        AsyncValue<CloneChangesState?>,
        Object?,
        Object?>;
    return element.handleCreate(
        ref,
        () => build(
              _$args,
            ));
  }
}
