import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers/wallet_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Main home screen showing wallet info after creation/import.
///
/// Displays a wallet card with:
/// - Wallet icon + "我的钱包" heading
/// - Truncated address with copy action
/// - Derivation path in monospace
/// - "更多功能即将推出" placeholder text
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountAsync = ref.watch(currentAccountProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('ClaWallet'),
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
          child: accountAsync.when(
            data: (account) {
              if (account == null) {
                return const Center(child: Text('No wallet found'));
              }
              return Column(
                children: [
                  const SizedBox(height: AppSpacing.lg),
                  _WalletCard(
                    address: account.address,
                    derivationPath: account.derivationPath,
                    onCopy: () => _copyAddress(context, account.address),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text('更多功能即将推出', style: AppTypography.bodyMedium),
                ],
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (e, _) => Center(
              child: Text(
                '加载失败',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.error,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _copyAddress(BuildContext context, String address) {
    Clipboard.setData(ClipboardData(text: address));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('地址已复制')));
  }
}

/// Rounded card showing wallet address and derivation path.
class _WalletCard extends StatelessWidget {
  const _WalletCard({
    required this.address,
    required this.derivationPath,
    required this.onCopy,
  });

  final String address;
  final String derivationPath;
  final VoidCallback onCopy;

  String get _truncatedAddress {
    if (address.length <= 14) return address;
    return '${address.substring(0, 8)}...'
        '${address.substring(address.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.primary,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('我的钱包', style: AppTypography.headingSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('地址', style: AppTypography.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Text(_truncatedAddress, style: AppTypography.mono),
              const Spacer(),
              GestureDetector(
                onTap: onCopy,
                child: const Icon(
                  Icons.copy_outlined,
                  color: AppColors.onSurfaceVariant,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('派生路径', style: AppTypography.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          Text(derivationPath, style: AppTypography.mono),
        ],
      ),
    );
  }
}
