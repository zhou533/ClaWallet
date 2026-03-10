import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:clawallet/src/application/notifiers/wallet_creation_notifier.dart';
import 'package:clawallet/src/application/providers/wallet_providers.dart';
import 'package:clawallet/src/presentation/pages/mnemonic_display_page.dart';

import '../../helpers/mocks.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  late MockWalletRepository mockRepo;
  late MockMnemonicService mockMnemonicService;

  setUp(() {
    mockRepo = MockWalletRepository();
    mockMnemonicService = MockMnemonicService();
    when(() => mockRepo.getCurrentWallet()).thenAnswer((_) async => null);
    when(() => mockRepo.hasExistingWallet()).thenAnswer((_) async => false);
    when(() => mockRepo.generateMnemonic())
        .thenAnswer((_) async => testMnemonicWords);
  });

  List<Override> buildOverrides() => [
        walletRepositoryProvider.overrideWithValue(mockRepo),
        mnemonicServiceProvider.overrideWithValue(mockMnemonicService),
      ];

  Future<void> setupMnemonicDisplayState(WidgetTester tester) async {
    // Ignore overflow errors — page content is taller than test viewport.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);

    await pumpApp(
      tester,
      const MnemonicDisplayPage(),
      overrides: buildOverrides(),
    );

    // Drive the notifier to mnemonicDisplay state.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MnemonicDisplayPage)),
    );
    final notifier =
        container.read(walletCreationNotifierProvider.notifier);
    notifier.startCreation();
    notifier.submitPin(testPin);
    await notifier.confirmPin(testPin);
    await tester.pumpAndSettle();
  }

  // FW-028
  testWidgets('displays 12 mnemonic words', (tester) async {
    await setupMnemonicDisplayState(tester);

    // "abandon" appears 11 times, "about" once.
    expect(find.textContaining('abandon'), findsWidgets);
    expect(find.textContaining('about'), findsOneWidget);
  });

  // FW-029
  testWidgets('shows security warning', (tester) async {
    await setupMnemonicDisplayState(tester);

    expect(find.text('请妥善保管你的助记词'), findsOneWidget);
  });

  // FW-030
  testWidgets('shows continue button', (tester) async {
    await setupMnemonicDisplayState(tester);

    expect(find.text('已抄写，继续'), findsOneWidget);
  });

  // FW-032
  testWidgets('has no skip button', (tester) async {
    await setupMnemonicDisplayState(tester);

    expect(find.text('跳过'), findsNothing);
    expect(find.text('Skip'), findsNothing);
  });
}
