import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../widgets/primary_button.dart';
import '../widgets/secondary_button.dart';

/// Landing screen with Create / Import wallet actions.
///
/// Matches the WelcomePage prototype:
/// - Centered wallet icon (purple gradient rounded square)
/// - "ClaWallet" heading + "安全的以太坊钱包" subtitle
/// - Primary "创建新钱包" + Secondary "导入已有钱包" buttons
/// - "v1.0.0" version text at bottom
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageHorizontal,
          ),
          child: Column(
            children: [
              const Spacer(flex: 2),
              _buildLogo(),
              const SizedBox(height: AppSpacing.xl),
              Text('ClaWallet', style: AppTypography.heading1),
              const SizedBox(height: AppSpacing.sm),
              Text('安全的以太坊钱包', style: AppTypography.bodyMedium),
              const Spacer(flex: 3),
              _buildActions(context),
              const SizedBox(height: AppSpacing.lg),
              Text('v1.0.0', style: AppTypography.bodySmall),
              const SizedBox(height: AppSpacing.pageVerticalBottom),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.secondary],
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: const Icon(
        Icons.account_balance_wallet_outlined,
        size: 40,
        color: AppColors.onPrimary,
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return Column(
      children: [
        PrimaryButton(
          label: '创建新钱包',
          onPressed: () => context.push(Routes.pinSetup),
        ),
        const SizedBox(height: AppSpacing.md),
        SecondaryButton(
          label: '导入已有钱包',
          onPressed: () => context.push(Routes.mnemonicImport),
        ),
      ],
    );
  }
}
