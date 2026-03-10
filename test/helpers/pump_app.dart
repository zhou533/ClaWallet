import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:clawallet/src/core/theme/app_theme.dart';

/// Pumps [widget] inside a MaterialApp with Riverpod, go_router, and theme.
///
/// [overrides] allows injecting mock providers.
/// [initialRoute] sets the initial route (defaults to '/').
/// [routes] allows adding extra GoRoutes (e.g., for navigation targets).
Future<void> pumpApp(
  WidgetTester tester,
  Widget widget, {
  List<Override> overrides = const [],
  String initialRoute = '/',
  List<GoRoute> routes = const [],
  Size surfaceSize = const Size(390, 844),
}) async {
  // Set phone-sized surface to avoid overflow in tests.
  await tester.binding.setSurfaceSize(surfaceSize);
  final router = GoRouter(
    initialLocation: initialRoute,
    routes: [
      GoRoute(
        path: initialRoute,
        builder: (context, state) => widget,
      ),
      ...routes,
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: AppTheme.dark,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
