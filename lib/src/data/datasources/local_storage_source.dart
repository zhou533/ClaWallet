import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/account.dart';
import '../../domain/entities/wallet.dart';

/// Local storage for non-sensitive wallet metadata.
///
/// Uses SharedPreferences for wallet metadata, active wallet ID,
/// and first-launch detection (AC-023).
class LocalStorageSource {
  LocalStorageSource({required SharedPreferences prefs}) : _prefs = prefs;

  final SharedPreferences _prefs;

  static const _walletKey = 'wallet_metadata';
  static const _accountKey = 'account_metadata';
  static const _activeWalletKey = 'active_wallet_id';

  /// Save wallet metadata.
  Future<void> saveWallet(Wallet wallet) async {
    final data = {
      'id': wallet.id,
      'name': wallet.name,
      'createdAt': wallet.createdAt.toIso8601String(),
      'source': wallet.source.name,
    };
    await _prefs.setString(_walletKey, jsonEncode(data));
  }

  /// Read wallet metadata (without encrypted seed).
  Wallet? readWallet() {
    final raw = _prefs.getString(_walletKey);
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return Wallet(
      id: data['id'] as String,
      name: data['name'] as String,
      encryptedSeed: const [],
      createdAt: DateTime.parse(data['createdAt'] as String),
      source: WalletSource.values.byName(data['source'] as String),
    );
  }

  /// Save account metadata.
  Future<void> saveAccount(Account account) async {
    final data = {
      'address': account.address,
      'publicKey': account.publicKey,
      'derivationPath': account.derivationPath,
      'accountIndex': account.accountIndex,
    };
    await _prefs.setString(_accountKey, jsonEncode(data));
  }

  /// Read account metadata.
  Account? readAccount() {
    final raw = _prefs.getString(_accountKey);
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return Account(
      address: data['address'] as String,
      publicKey: (data['publicKey'] as List<dynamic>).cast<int>(),
      derivationPath: data['derivationPath'] as String,
      accountIndex: data['accountIndex'] as int,
    );
  }

  /// Set the active wallet ID.
  Future<void> setActiveWalletId(String walletId) async {
    await _prefs.setString(_activeWalletKey, walletId);
  }

  /// Get the active wallet ID.
  String? getActiveWalletId() {
    return _prefs.getString(_activeWalletKey);
  }

  /// Check if a wallet exists.
  bool hasWallet() {
    return _prefs.containsKey(_walletKey);
  }
}
