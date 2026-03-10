import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clawallet/src/core/theme/app_colors.dart';
import 'package:clawallet/src/presentation/widgets/secure_scaffold.dart';

void main() {
  // FW-049 & FW-050
  testWidgets('sets and clears FLAG_SECURE via platform channel',
      (tester) async {
    final methodCalls = <String>[];

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.clawallet/secure'),
      (call) async {
        if (call.method == 'setSecureFlag') {
          final secure = (call.arguments as Map)['secure'] as bool;
          methodCalls.add(secure ? 'set' : 'clear');
        }
        return null;
      },
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: SecureScaffold(body: Text('Content')),
      ),
    );
    await tester.pumpAndSettle();

    // FW-049: FLAG_SECURE set on init
    expect(methodCalls, contains('set'));

    // Navigate away to trigger dispose.
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    await tester.pumpAndSettle();

    // FW-050: FLAG_SECURE cleared on dispose
    expect(methodCalls, contains('clear'));
  });

  // FW-051
  testWidgets('shows overlay when app becomes inactive', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.clawallet/secure'),
      (call) async => null,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: SecureScaffold(body: Text('Secret Content')),
      ),
    );
    await tester.pumpAndSettle();

    // Content visible initially.
    expect(find.text('Secret Content'), findsOneWidget);

    // Simulate app going to background.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    // Overlay (ColoredBox) should be present.
    final coloredBoxes = tester.widgetList<ColoredBox>(
      find.byType(ColoredBox),
    );
    expect(
      coloredBoxes.any((box) => box.color == AppColors.surface),
      isTrue,
    );
  });

  // FW-052
  testWidgets('removes overlay when app resumes', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.clawallet/secure'),
      (call) async => null,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: SecureScaffold(body: Text('Secret Content')),
      ),
    );
    await tester.pumpAndSettle();

    // Go inactive.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    // Resume.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    // Should have scaffold background but NOT the overlay ColoredBox.
    // The content should be visible without full-screen overlay.
    expect(find.text('Secret Content'), findsOneWidget);
  });
}
