import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/notifiers/wallet_creation_notifier.dart';
import '../../core/constants/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../widgets/primary_button.dart';

/// Asks the user to verify 3 randomly selected mnemonic words.
///
/// - Purple circle badge with word position number
/// - TextField with "第 N 个词" label
/// - Bottom "验证" button disabled until all 3 filled
/// - Error: red border on wrong, green on correct
/// - Success → creating wallet → navigate to home
class MnemonicVerifyPage extends ConsumerStatefulWidget {
  const MnemonicVerifyPage({super.key});

  @override
  ConsumerState<MnemonicVerifyPage> createState() => _MnemonicVerifyPageState();
}

class _MnemonicVerifyPageState extends ConsumerState<MnemonicVerifyPage> {
  final List<TextEditingController> _controllers = [];
  bool _isLoading = false;

  List<int> _positions = [];
  List<bool>? _results;

  @override
  void initState() {
    super.initState();
    // Read positions from current state.
    final state = ref.read(walletCreationNotifierProvider);
    if (state is WalletCreationMnemonicVerification) {
      _positions = state.positions;
    } else if (state is WalletCreationVerificationFailed) {
      _positions = state.positions;
      _results = state.results;
    }
    for (var i = 0; i < _positions.length; i++) {
      _controllers.add(TextEditingController());
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _allFilled => _controllers.every((c) => c.text.trim().isNotEmpty);

  Future<void> _onVerify() async {
    if (!_allFilled) return;
    setState(() {
      _isLoading = true;
      _results = null;
    });

    final answers = _controllers.map((c) => c.text.trim()).toList();
    await ref
        .read(walletCreationNotifierProvider.notifier)
        .verifyBackup(answers);

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    // Listen for state changes.
    ref.listen(walletCreationNotifierProvider, (prev, next) {
      if (next is WalletCreationCompleted && context.mounted) {
        context.go(Routes.home);
      } else if (next is WalletCreationVerificationFailed) {
        setState(() => _results = next.results);
      } else if (next is WalletCreationError && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(next.message)));
      }
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('验证助记词'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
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
              Text('请输入以下词位对应的助记词，以确认你已正确备份。', style: AppTypography.bodyMedium),
              const SizedBox(height: AppSpacing.xxl),
              ..._buildFields(),
              const Spacer(),
              PrimaryButton(
                label: '验证',
                isLoading: _isLoading,
                onPressed: _allFilled ? _onVerify : null,
              ),
              const SizedBox(height: AppSpacing.pageVerticalBottom),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFields() {
    return List.generate(_positions.length, (i) {
      final position = _positions[i];
      final borderColor = _results == null
          ? AppColors.primary
          : (_results![i] ? AppColors.success : AppColors.error);

      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Row(
          children: [
            // Purple circle badge with position number.
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '$position',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.onPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            // Text field.
            Expanded(
              child: TextField(
                controller: _controllers[i],
                onChanged: (_) => setState(() {}),
                autocorrect: false,
                enableSuggestions: false,
                style: AppTypography.bodyLarge,
                decoration: InputDecoration(
                  labelText: '第 $position 个词',
                  labelStyle: AppTypography.bodyMedium,
                  filled: true,
                  fillColor: AppColors.surfaceContainer,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    borderSide: BorderSide(color: borderColor, width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
