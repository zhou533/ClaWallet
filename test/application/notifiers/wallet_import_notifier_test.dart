import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:clawallet/src/application/notifiers/wallet_import_notifier.dart';
import 'package:clawallet/src/application/providers/wallet_providers.dart';

import '../../helpers/mocks.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  late MockWalletRepository mockRepo;
  late MockMnemonicService mockMnemonicService;
  late ProviderContainer container;

  setUp(() {
    mockRepo = MockWalletRepository();
    mockMnemonicService = MockMnemonicService();

    // Default stubs for providers that may be invalidated.
    when(() => mockRepo.getCurrentWallet()).thenAnswer((_) async => null);
    when(() => mockRepo.hasExistingWallet()).thenAnswer((_) async => false);

    container = ProviderContainer(
      overrides: [
        walletRepositoryProvider.overrideWithValue(mockRepo),
        mnemonicServiceProvider.overrideWithValue(mockMnemonicService),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  WalletImportState readState() =>
      container.read(walletImportNotifierProvider);

  WalletImportNotifier readNotifier() =>
      container.read(walletImportNotifierProvider.notifier);

  // FW-013
  test('initial state is WalletImportInitial', () {
    expect(readState(), isA<WalletImportInitial>());
  });

  // FW-014
  test('startImport transitions to mnemonicInput', () {
    readNotifier().startImport();
    expect(readState(), isA<WalletImportMnemonicInput>());
  });

  // FW-015
  test('submitMnemonic valid transitions to pinSetup', () async {
    when(() => mockMnemonicService.validateMnemonic(any()))
        .thenAnswer((_) async => true);

    readNotifier().startImport();
    await readNotifier().submitMnemonic(testMnemonicWords);

    expect(readState(), isA<WalletImportPinSetup>());
  });

  // FW-016
  test('submitMnemonic invalid transitions to mnemonicInvalid', () async {
    when(() => mockMnemonicService.validateMnemonic(any()))
        .thenAnswer((_) async => false);

    readNotifier().startImport();
    await readNotifier().submitMnemonic(['bad', 'words', 'list']);

    expect(readState(), isA<WalletImportMnemonicInvalid>());
  });

  // FW-017
  test('confirmPin matching transitions to completed', () async {
    when(() => mockMnemonicService.validateMnemonic(any()))
        .thenAnswer((_) async => true);
    when(
      () => mockRepo.importWallet(
        mnemonicWords: any(named: 'mnemonicWords'),
        pin: any(named: 'pin'),
        walletName: any(named: 'walletName'),
      ),
    ).thenAnswer((_) async => (testWallet, testAccount));

    readNotifier().startImport();
    await readNotifier().submitMnemonic(testMnemonicWords);
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);

    final state = readState();
    expect(state, isA<WalletImportCompleted>());
    expect((state as WalletImportCompleted).account.address, testAddress);
  });

  // FW-018
  test('confirmPin mismatching transitions back to pinSetup', () async {
    when(() => mockMnemonicService.validateMnemonic(any()))
        .thenAnswer((_) async => true);

    readNotifier().startImport();
    await readNotifier().submitMnemonic(testMnemonicWords);
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin('654321');

    expect(readState(), isA<WalletImportPinSetup>());
  });

  // FW-019
  test('import failure transitions to error', () async {
    when(() => mockMnemonicService.validateMnemonic(any()))
        .thenAnswer((_) async => true);
    when(
      () => mockRepo.importWallet(
        mnemonicWords: any(named: 'mnemonicWords'),
        pin: any(named: 'pin'),
        walletName: any(named: 'walletName'),
      ),
    ).thenThrow(Exception('Import failed'));

    readNotifier().startImport();
    await readNotifier().submitMnemonic(testMnemonicWords);
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);

    final state = readState();
    expect(state, isA<WalletImportError>());
    expect(
      (state as WalletImportError).message,
      contains('Import failed'),
    );
  });

  // FW-020
  test('retryMnemonic transitions back to mnemonicInput', () async {
    when(() => mockMnemonicService.validateMnemonic(any()))
        .thenAnswer((_) async => false);

    readNotifier().startImport();
    await readNotifier().submitMnemonic(['bad', 'words', 'list']);
    expect(readState(), isA<WalletImportMnemonicInvalid>());

    readNotifier().retryMnemonic();
    expect(readState(), isA<WalletImportMnemonicInput>());
  });
}
