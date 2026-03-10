import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/application/providers/wallet_providers.dart';
import 'src/core/router/app_router.dart';
import 'src/core/theme/app_theme.dart';

/// Root application widget.
///
/// Wraps the app in [ProviderScope] with SharedPreferences override,
/// resolves initial route based on wallet existence, and applies
/// the dark theme with go_router navigation.
class App extends StatelessWidget {
  const App({super.key, required this.sharedPreferences});

  final SharedPreferences sharedPreferences;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const _AppContent(),
    );
  }
}

/// Inner widget that consumes Riverpod providers.
class _AppContent extends ConsumerWidget {
  const _AppContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasWalletAsync = ref.watch(hasExistingWalletProvider);

    return hasWalletAsync.when(
      data: (hasWallet) {
        final router = createAppRouter(hasExistingWallet: hasWallet);
        return MaterialApp.router(
          title: 'ClaWallet',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          routerConfig: router,
        );
      },
      loading: () => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      error: (e, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: Scaffold(
          body: Center(
            child: Text('启动失败: $e'),
          ),
        ),
      ),
    );
  }
}
