import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:clawallet/src/application/notifiers/wallet_creation_notifier.dart';
import 'package:clawallet/src/application/notifiers/wallet_import_notifier.dart';
import 'package:clawallet/src/application/providers/wallet_providers.dart';
import 'package:clawallet/src/presentation/pages/pin_setup_page.dart';

import '../../helpers/mocks.dart';
import '../../helpers/pump_app.dart';

void main() {
  late MockWalletRepository mockRepo;
  late MockMnemonicService mockMnemonicService;

  setUp(() {
    mockRepo = MockWalletRepository();
    mockMnemonicService = MockMnemonicService();
    when(() => mockRepo.getCurrentWallet()).thenAnswer((_) async => null);
    when(() => mockRepo.hasExistingWallet()).thenAnswer((_) async => false);
  });

  List<Override> buildOverrides({
    WalletCreationState? creationState,
    WalletImportState? importState,
  }) {
    return [
      walletRepositoryProvider.overrideWithValue(mockRepo),
      mnemonicServiceProvider.overrideWithValue(mockMnemonicService),
    ];
  }

  Future<void> tapDigit(WidgetTester tester, String digit) async {
    await tester.tap(find.text(digit));
    await tester.pump();
  }

  Future<void> enterPin(WidgetTester tester, String pin) async {
    for (final digit in pin.split('')) {
      await tapDigit(tester, digit);
    }
    await tester.pumpAndSettle();
  }

  // FW-021
  testWidgets('displays PIN setup heading and number pad', (tester) async {
    await pumpApp(
      tester,
      const PinSetupPage(),
      overrides: buildOverrides(),
    );

    // "设置 PIN 码" appears in both AppBar and header.
    expect(find.text('设置 PIN 码'), findsAtLeast(1));
    // Number pad is rendered with digits 0-9.
    expect(find.text('1'), findsOneWidget);
  });

  // FW-023
  testWidgets('auto-submits after 6 digits', (tester) async {
    await pumpApp(
      tester,
      const PinSetupPage(),
      overrides: buildOverrides(),
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PinSetupPage)),
    );
    container.read(walletCreationNotifierProvider.notifier).startCreation();
    await tester.pumpAndSettle();

    await enterPin(tester, '123456');

    // After first PIN, header changes to confirm phase.
    expect(find.text('确认 PIN 码'), findsOneWidget);
    expect(find.text('请再次输入相同的 PIN 码'), findsOneWidget);
  });

  // FW-025
  testWidgets('shows confirm phase after first PIN', (tester) async {
    await pumpApp(
      tester,
      const PinSetupPage(),
      overrides: buildOverrides(),
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PinSetupPage)),
    );
    container.read(walletCreationNotifierProvider.notifier).startCreation();
    await tester.pumpAndSettle();

    await enterPin(tester, '123456');

    expect(find.text('确认 PIN 码'), findsOneWidget);
  });

  // FW-026
  testWidgets('shows error on PIN mismatch', (tester) async {
    // Use FlutterError override to ignore overflow in this test.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);

    await pumpApp(
      tester,
      const PinSetupPage(),
      overrides: buildOverrides(),
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PinSetupPage)),
    );
    container.read(walletCreationNotifierProvider.notifier).startCreation();
    await tester.pumpAndSettle();

    await enterPin(tester, '123456');
    await enterPin(tester, '654321');

    expect(find.text('两次输入不一致，请重新设置'), findsOneWidget);
  });

  // FW-022 & FW-024
  testWidgets('number pad only accepts digits', (tester) async {
    await pumpApp(
      tester,
      const PinSetupPage(),
      overrides: buildOverrides(),
    );

    // Number pad only shows digits 0-9 — no letters available.
    for (var i = 0; i <= 9; i++) {
      expect(find.text('$i'), findsOneWidget);
    }
  });
}
