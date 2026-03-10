import 'package:go_router/go_router.dart';

import '../../presentation/pages/home_page.dart';
import '../../presentation/pages/mnemonic_display_page.dart';
import '../../presentation/pages/mnemonic_import_page.dart';
import '../../presentation/pages/mnemonic_verify_page.dart';
import '../../presentation/pages/pin_setup_page.dart';
import '../../presentation/pages/welcome_page.dart';
import '../constants/routes.dart';

/// Application router configuration.
///
/// All 6 M1 routes are registered with real page widgets.
GoRouter createAppRouter({required bool hasExistingWallet}) {
  return GoRouter(
    initialLocation: hasExistingWallet ? Routes.home : Routes.welcome,
    routes: [
      GoRoute(
        path: Routes.welcome,
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: Routes.pinSetup,
        builder: (context, state) => const PinSetupPage(),
      ),
      GoRoute(
        path: Routes.mnemonicDisplay,
        builder: (context, state) => const MnemonicDisplayPage(),
      ),
      GoRoute(
        path: Routes.mnemonicVerify,
        builder: (context, state) => const MnemonicVerifyPage(),
      ),
      GoRoute(
        path: Routes.mnemonicImport,
        builder: (context, state) => const MnemonicImportPage(),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomePage(),
      ),
    ],
  );
}
