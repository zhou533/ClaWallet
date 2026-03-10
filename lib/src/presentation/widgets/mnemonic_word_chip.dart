import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Single mnemonic word chip showing "N word" format.
///
/// Dark surfaceContainer background, rounded corners.
/// Uses [excludeFromSemantics] to prevent screen readers
/// from reading mnemonic words aloud.
class MnemonicWordChip extends StatelessWidget {
  const MnemonicWordChip({required this.index, required this.word, super.key});

  /// 1-based word position.
  final int index;
  final String word;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: Text(
          '$index  $word',
          style: AppTypography.mono,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
