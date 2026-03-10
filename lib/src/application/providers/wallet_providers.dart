import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/local_storage_source.dart';
import '../../data/datasources/secure_storage_source.dart';
import '../../data/repositories/wallet_repository_impl.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../services/mnemonic_service.dart';
import '../../services/wallet_service.dart';

/// SharedPreferences instance — must be overridden in ProviderScope.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

/// Secure storage for encrypted seeds.
final secureStorageSourceProvider = Provider<SecureStorageSource>(
  (ref) => SecureStorageSource(),
);

/// Local storage for wallet metadata.
final localStorageSourceProvider = Provider<LocalStorageSource>(
  (ref) => LocalStorageSource(prefs: ref.watch(sharedPreferencesProvider)),
);

/// FFI wallet service.
final walletServiceProvider = Provider<WalletService>((ref) => WalletService());

/// FFI mnemonic service.
final mnemonicServiceProvider = Provider<MnemonicService>(
  (ref) => MnemonicService(),
);

/// Wallet repository.
final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => WalletRepositoryImpl(
    walletService: ref.watch(walletServiceProvider),
    mnemonicService: ref.watch(mnemonicServiceProvider),
    secureStorage: ref.watch(secureStorageSourceProvider),
    localStorage: ref.watch(localStorageSourceProvider),
  ),
);

/// Current wallet — refreshed when wallet changes.
final currentWalletProvider = FutureProvider<Wallet?>((ref) {
  return ref.watch(walletRepositoryProvider).getCurrentWallet();
});

/// Whether a wallet exists on this device.
final hasExistingWalletProvider = FutureProvider<bool>((ref) {
  return ref.watch(walletRepositoryProvider).hasExistingWallet();
});

/// Primary account for the current wallet.
final currentAccountProvider = FutureProvider<Account?>((ref) async {
  final wallet = await ref.watch(currentWalletProvider.future);
  if (wallet == null) return null;
  return ref.watch(walletRepositoryProvider).getAccount(wallet.id);
});
