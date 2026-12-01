// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The signed-in account, or null (account-login, owner 2026-11-30). The
/// token and the last known account are kept in the preferences; on launch
/// the stored account shows at once and is then refreshed from the Worker
/// (a refused token signs out; no connection keeps the stored one).
///
/// Every action throws [AccountApiException] for the screen to show.

@ProviderFor(AccountNotifier)
final accountProvider = AccountNotifierProvider._();

/// The signed-in account, or null (account-login, owner 2026-11-30). The
/// token and the last known account are kept in the preferences; on launch
/// the stored account shows at once and is then refreshed from the Worker
/// (a refused token signs out; no connection keeps the stored one).
///
/// Every action throws [AccountApiException] for the screen to show.
final class AccountNotifierProvider
    extends $AsyncNotifierProvider<AccountNotifier, Account?> {
  /// The signed-in account, or null (account-login, owner 2026-11-30). The
  /// token and the last known account are kept in the preferences; on launch
  /// the stored account shows at once and is then refreshed from the Worker
  /// (a refused token signs out; no connection keeps the stored one).
  ///
  /// Every action throws [AccountApiException] for the screen to show.
  AccountNotifierProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'accountProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$accountNotifierHash();

  @$internal
  @override
  AccountNotifier create() => AccountNotifier();
}

String _$accountNotifierHash() => r'6542114dec17bb7520ff6ef5f8acbbe5182ac802';

/// The signed-in account, or null (account-login, owner 2026-11-30). The
/// token and the last known account are kept in the preferences; on launch
/// the stored account shows at once and is then refreshed from the Worker
/// (a refused token signs out; no connection keeps the stored one).
///
/// Every action throws [AccountApiException] for the screen to show.

abstract class _$AccountNotifier extends $AsyncNotifier<Account?> {
  FutureOr<Account?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Account?>, Account?>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<Account?>, Account?>,
        AsyncValue<Account?>,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}
