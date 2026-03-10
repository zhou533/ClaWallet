import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:clawallet/src/core/constants/routes.dart';
import 'package:clawallet/src/presentation/pages/welcome_page.dart';

import '../../helpers/pump_app.dart';

void main() {
  // FW-046
  testWidgets('shows create and import buttons', (tester) async {
    await pumpApp(tester, const WelcomePage());

    expect(find.text('创建新钱包'), findsOneWidget);
    expect(find.text('导入已有钱包'), findsOneWidget);
  });

  testWidgets('shows app name and subtitle', (tester) async {
    await pumpApp(tester, const WelcomePage());

    expect(find.text('ClaWallet'), findsOneWidget);
    expect(find.text('安全的以太坊钱包'), findsOneWidget);
    expect(find.text('v1.0.0'), findsOneWidget);
  });

  // FW-047
  testWidgets('tapping create navigates to pin setup', (tester) async {
    String? navigatedTo;

    await pumpApp(
      tester,
      const WelcomePage(),
      routes: [
        GoRoute(
          path: Routes.pinSetup,
          builder: (context, state) {
            navigatedTo = Routes.pinSetup;
            return const Scaffold(body: Text('PIN Setup'));
          },
        ),
      ],
    );

    await tester.tap(find.text('创建新钱包'));
    await tester.pumpAndSettle();

    expect(navigatedTo, Routes.pinSetup);
  });

  // FW-048
  testWidgets('tapping import navigates to mnemonic import', (tester) async {
    String? navigatedTo;

    await pumpApp(
      tester,
      const WelcomePage(),
      routes: [
        GoRoute(
          path: Routes.mnemonicImport,
          builder: (context, state) {
            navigatedTo = Routes.mnemonicImport;
            return const Scaffold(body: Text('Import'));
          },
        ),
      ],
    );

    await tester.tap(find.text('导入已有钱包'));
    await tester.pumpAndSettle();

    expect(navigatedTo, Routes.mnemonicImport);
  });
}
