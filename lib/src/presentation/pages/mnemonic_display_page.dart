import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/notifiers/wallet_creation_notifier.dart';
import '../../core/constants/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../widgets/mnemonic_grid.dart';
import '../widgets/primary_button.dart';
import '../widgets/secure_scaffold.dart';
import '../widgets/security_warning_banner.dart';

/// Displays the generated 12-word mnemonic for user to write down.
///
/// Security measures:
/// - Wrapped in [SecureScaffold] (FLAG_SECURE + background mask)
/// - No back button (AC-007): system back gesture intercepted
/// - Footer warning against screenshots
/// - ExcludeSemantics on mnemonic chips (via MnemonicGrid)
class MnemonicDisplayPage extends ConsumerWidget {
  const MnemonicDisplayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final creationState = ref.watch(walletCreationNotifierProvider);

    // Extract words from current state.
    final words = switch (creationState) {
      WalletCreationMnemonicDisplay(:final words) => words,
      _ => <String>[],
    };

    return PopScope(
      canPop: false,
      child: SecureScaffold(
        appBar: AppBar(
          title: const Text('备份助记词'),
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.onSurface,
          elevation: 0,
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageHorizontal,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.lg),
                const SecurityWarningBanner(
                  title: '请妥善保管你的助记词',
                  message:
                      '请将以下 12 个助记词按顺序抄写到纸上。'
                      '离开此页后将无法再次查看。'
                      '任何获得你助记词的人都可以完全控制你的资产。',
                ),
                const SizedBox(height: AppSpacing.xxl),
                if (words.isNotEmpty) MnemonicGrid(words: words),
                const SizedBox(height: AppSpacing.xl),
                Center(
                  child: Text(
                    '请勿截图、拍照或以电子方式存储助记词',
                    style: AppTypography.bodySmall,
                  ),
                ),
                const Spacer(),
                PrimaryButton(
                  label: '已抄写，继续',
                  onPressed: () => _onContinue(context, ref),
                ),
                const SizedBox(height: AppSpacing.pageVerticalBottom),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onContinue(BuildContext context, WidgetRef ref) async {
    await ref
        .read(walletCreationNotifierProvider.notifier)
        .confirmMnemonicViewed();

    final state = ref.read(walletCreationNotifierProvider);
    if (state is WalletCreationMnemonicVerification && context.mounted) {
      context.go(Routes.mnemonicVerify);
    }
  }
}
