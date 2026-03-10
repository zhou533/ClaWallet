import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/notifiers/wallet_import_notifier.dart';
import '../../application/providers/wallet_providers.dart';
import '../../core/constants/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../widgets/error_message.dart';
import '../widgets/primary_button.dart';
import '../widgets/word_input_field.dart';

/// Import wallet by entering 12 or 24 mnemonic words.
///
/// Features:
/// - Segmented control to toggle 12/24 word count
/// - 2-column grid of [WordInputField]s with auto-complete and masking
/// - "验证并导入" button → validates → navigates to PIN setup
/// - Back confirmation dialog to prevent accidental data loss
class MnemonicImportPage extends ConsumerStatefulWidget {
  const MnemonicImportPage({super.key});

  @override
  ConsumerState<MnemonicImportPage> createState() => _MnemonicImportPageState();
}

class _MnemonicImportPageState extends ConsumerState<MnemonicImportPage> {
  int _wordCount = 12;
  late List<String> _words;
  String? _errorMessage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _words = List.filled(_wordCount, '');
    // Ensure import notifier is in input state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(walletImportNotifierProvider.notifier).startImport();
    });
  }

  void _onWordCountChanged(int count) {
    if (count == _wordCount) return;
    setState(() {
      _wordCount = count;
      _words = List.filled(count, '');
      _errorMessage = null;
    });
  }

  void _onWordChanged(int index, String word) {
    _words[index] = word;
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  bool get _allFilled => _words.every((w) => w.isNotEmpty);

  Future<void> _onSubmit() async {
    if (!_allFilled) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    await ref
        .read(walletImportNotifierProvider.notifier)
        .submitMnemonic(_words);

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<bool> _onWillPop() async {
    // If any word is filled, show confirmation dialog.
    if (_words.any((w) => w.isNotEmpty)) {
      final result = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceContainer,
          title: Text('确认离开', style: AppTypography.headingSmall),
          content: Text('已输入的助记词将被清除，确定要离开吗？', style: AppTypography.bodyMedium),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('离开', style: TextStyle(color: AppColors.error)),
            ),
          ],
        ),
      );
      return result ?? false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final mnemonicService = ref.watch(mnemonicServiceProvider);

    // Listen for state transitions.
    ref.listen(walletImportNotifierProvider, (prev, next) {
      if (next is WalletImportPinSetup && context.mounted) {
        context.push(Routes.pinSetup);
      } else if (next is WalletImportMnemonicInvalid) {
        setState(() {
          _errorMessage = '助记词无效，请检查拼写和顺序';
        });
      } else if (next is WalletImportError) {
        setState(() => _errorMessage = next.message);
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final canPop = await _onWillPop();
        if (canPop && context.mounted) {
          context.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          title: const Text('导入钱包'),
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.onSurface,
          elevation: 0,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageHorizontal,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: AppSpacing.lg),
                      Text('请按顺序输入你的助记词', style: AppTypography.bodyMedium),
                      const SizedBox(height: AppSpacing.lg),
                      _buildSegmentedControl(),
                      const SizedBox(height: AppSpacing.lg),
                      _buildWordGrid(mnemonicService),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        ErrorMessage(message: _errorMessage!),
                      ],
                      const SizedBox(height: AppSpacing.xxl),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageHorizontal,
                ),
                child: PrimaryButton(
                  label: '验证并导入',
                  isLoading: _isLoading,
                  onPressed: _allFilled ? _onSubmit : null,
                ),
              ),
              const SizedBox(height: AppSpacing.pageVerticalBottom),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentedControl() {
    return Row(
      children: [
        _buildSegment(12, '12 个词'),
        const SizedBox(width: AppSpacing.sm),
        _buildSegment(24, '24 个词'),
      ],
    );
  }

  Widget _buildSegment(int count, String label) {
    final isSelected = _wordCount == count;
    return Expanded(
      child: GestureDetector(
        onTap: () => _onWordCountChanged(count),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            border: isSelected ? null : Border.all(color: AppColors.outline),
          ),
          child: Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: isSelected
                  ? AppColors.onPrimary
                  : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWordGrid(dynamic mnemonicService) {
    final halfCount = _wordCount ~/ 2;
    return Column(
      children: List.generate(halfCount, (row) {
        final leftIndex = row;
        final rightIndex = row + halfCount;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: WordInputField(
                  index: leftIndex + 1,
                  mnemonicService: mnemonicService,
                  initialWord: _words[leftIndex],
                  onWordChanged: (w) => _onWordChanged(leftIndex, w),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: WordInputField(
                  index: rightIndex + 1,
                  mnemonicService: mnemonicService,
                  initialWord: _words[rightIndex],
                  onWordChanged: (w) => _onWordChanged(rightIndex, w),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
