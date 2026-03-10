import 'package:freezed_annotation/freezed_annotation.dart';

part 'wallet.freezed.dart';

/// Source of wallet creation.
enum WalletSource {
  /// Wallet was freshly created with a new mnemonic.
  created,

  /// Wallet was imported from an existing mnemonic.
  imported,
}

/// Immutable wallet entity.
@freezed
class Wallet with _$Wallet {
  const factory Wallet({
    required String id,
    required String name,
    required List<int> encryptedSeed,
    required DateTime createdAt,
    required WalletSource source,
  }) = _Wallet;
}
