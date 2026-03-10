import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:clawallet/src/application/notifiers/wallet_creation_notifier.dart';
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

  WalletCreationState readState() =>
      container.read(walletCreationNotifierProvider);

  WalletCreationNotifier readNotifier() =>
      container.read(walletCreationNotifierProvider.notifier);

  // FW-001
  test('initial state is WalletCreationInitial', () {
    expect(readState(), isA<WalletCreationInitial>());
  });

  // FW-002
  test('startCreation transitions to pinSetup', () {
    readNotifier().startCreation();
    expect(readState(), isA<WalletCreationPinSetup>());
  });

  // FW-003
  test('submitPin transitions to pinConfirm', () {
    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    final state = readState();
    expect(state, isA<WalletCreationPinConfirm>());
    expect((state as WalletCreationPinConfirm).firstPin, testPin);
  });

  // FW-004
  test('confirmPin matching transitions to generatingMnemonic then mnemonicDisplay', () async {
    when(() => mockRepo.generateMnemonic())
        .thenAnswer((_) async => testMnemonicWords);

    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);

    expect(readState(), isA<WalletCreationMnemonicDisplay>());
    final state = readState() as WalletCreationMnemonicDisplay;
    expect(state.words, testMnemonicWords);
  });

  // FW-005
  test('confirmPin mismatching transitions back to pinSetup', () async {
    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin('654321');

    expect(readState(), isA<WalletCreationPinSetup>());
  });

  // FW-006
  test('generateMnemonic returns 12 words in mnemonicDisplay', () async {
    when(() => mockRepo.generateMnemonic())
        .thenAnswer((_) async => testMnemonicWords);

    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);

    final state = readState() as WalletCreationMnemonicDisplay;
    expect(state.words.length, 12);
  });

  // FW-007
  test('confirmMnemonicViewed transitions to mnemonicVerification', () async {
    when(() => mockRepo.generateMnemonic())
        .thenAnswer((_) async => testMnemonicWords);
    when(() => mockMnemonicService.pickVerificationPositions(12))
        .thenAnswer((_) async => [2, 5, 9]);

    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);
    await readNotifier().confirmMnemonicViewed();

    final state = readState();
    expect(state, isA<WalletCreationMnemonicVerification>());
    final verification = state as WalletCreationMnemonicVerification;
    expect(verification.positions, [2, 5, 9]);
    expect(verification.words, testMnemonicWords);
  });

  // FW-008
  test('verifyBackup all correct transitions to completed', () async {
    when(() => mockRepo.generateMnemonic())
        .thenAnswer((_) async => testMnemonicWords);
    when(() => mockMnemonicService.pickVerificationPositions(12))
        .thenAnswer((_) async => [2, 5, 9]);
    when(
      () => mockMnemonicService.verifyBackup(
        mnemonicWords: any(named: 'mnemonicWords'),
        positions: any(named: 'positions'),
        answers: any(named: 'answers'),
      ),
    ).thenAnswer((_) async => [true, true, true]);
    when(
      () => mockRepo.createWallet(
        mnemonicWords: any(named: 'mnemonicWords'),
        pin: any(named: 'pin'),
        walletName: any(named: 'walletName'),
      ),
    ).thenAnswer((_) async => (testWallet, testAccount));

    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);
    await readNotifier().confirmMnemonicViewed();
    await readNotifier().verifyBackup(['abandon', 'abandon', 'abandon']);

    final state = readState();
    expect(state, isA<WalletCreationCompleted>());
    expect((state as WalletCreationCompleted).account.address, testAddress);
  });

  // FW-009
  test('verifyBackup with errors transitions to verificationFailed', () async {
    when(() => mockRepo.generateMnemonic())
        .thenAnswer((_) async => testMnemonicWords);
    when(() => mockMnemonicService.pickVerificationPositions(12))
        .thenAnswer((_) async => [2, 5, 9]);
    when(
      () => mockMnemonicService.verifyBackup(
        mnemonicWords: any(named: 'mnemonicWords'),
        positions: any(named: 'positions'),
        answers: any(named: 'answers'),
      ),
    ).thenAnswer((_) async => [true, false, true]);

    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);
    await readNotifier().confirmMnemonicViewed();
    await readNotifier().verifyBackup(['abandon', 'wrong', 'abandon']);

    final state = readState();
    expect(state, isA<WalletCreationVerificationFailed>());
    final failed = state as WalletCreationVerificationFailed;
    expect(failed.results, [true, false, true]);
  });

  // FW-010
  test('retryVerification transitions back to mnemonicVerification', () async {
    when(() => mockRepo.generateMnemonic())
        .thenAnswer((_) async => testMnemonicWords);
    when(() => mockMnemonicService.pickVerificationPositions(12))
        .thenAnswer((_) async => [2, 5, 9]);
    when(
      () => mockMnemonicService.verifyBackup(
        mnemonicWords: any(named: 'mnemonicWords'),
        positions: any(named: 'positions'),
        answers: any(named: 'answers'),
      ),
    ).thenAnswer((_) async => [true, false, true]);

    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);
    await readNotifier().confirmMnemonicViewed();
    await readNotifier().verifyBackup(['abandon', 'wrong', 'abandon']);
    readNotifier().retryVerification();

    expect(readState(), isA<WalletCreationMnemonicVerification>());
  });

  // FW-011
  test('generateMnemonic failure transitions to error', () async {
    when(() => mockRepo.generateMnemonic())
        .thenThrow(Exception('FFI failed'));

    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);

    final state = readState();
    expect(state, isA<WalletCreationError>());
    expect(
      (state as WalletCreationError).message,
      contains('FFI failed'),
    );
  });

  // FW-012
  test('finalizeCreation failure transitions to error', () async {
    when(() => mockRepo.generateMnemonic())
        .thenAnswer((_) async => testMnemonicWords);
    when(() => mockMnemonicService.pickVerificationPositions(12))
        .thenAnswer((_) async => [2, 5, 9]);
    when(
      () => mockMnemonicService.verifyBackup(
        mnemonicWords: any(named: 'mnemonicWords'),
        positions: any(named: 'positions'),
        answers: any(named: 'answers'),
      ),
    ).thenAnswer((_) async => [true, true, true]);
    when(
      () => mockRepo.createWallet(
        mnemonicWords: any(named: 'mnemonicWords'),
        pin: any(named: 'pin'),
        walletName: any(named: 'walletName'),
      ),
    ).thenThrow(Exception('Storage full'));

    readNotifier().startCreation();
    readNotifier().submitPin(testPin);
    await readNotifier().confirmPin(testPin);
    await readNotifier().confirmMnemonicViewed();
    await readNotifier().verifyBackup(['abandon', 'abandon', 'abandon']);

    final state = readState();
    expect(state, isA<WalletCreationError>());
    expect(
      (state as WalletCreationError).message,
      contains('Storage full'),
    );
  });
}
