import 'package:freezed_annotation/freezed_annotation.dart';

part 'account.freezed.dart';

/// Immutable account entity derived from HD wallet.
@freezed
class Account with _$Account {
  const factory Account({
    required String address,
    required List<int> publicKey,
    required String derivationPath,
    required int accountIndex,
  }) = _Account;
}
