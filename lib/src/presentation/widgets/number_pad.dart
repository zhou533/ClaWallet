import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Custom 3x4 number pad for PIN entry.
///
/// Circular keys on dark surface background. Bottom row: empty, 0, backspace.
class NumberPad extends StatelessWidget {
  const NumberPad({
    required this.onDigit,
    required this.onBackspace,
    super.key,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  static const _keySize = 72.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRow(['1', '2', '3']),
        const SizedBox(height: 16),
        _buildRow(['4', '5', '6']),
        const SizedBox(height: 16),
        _buildRow(['7', '8', '9']),
        const SizedBox(height: 16),
        _buildBottomRow(),
      ],
    );
  }

  Widget _buildRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map(_buildDigitKey).toList(),
    );
  }

  Widget _buildBottomRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Empty space on bottom-left.
        const SizedBox(width: _keySize, height: _keySize),
        _buildDigitKey('0'),
        // Backspace on bottom-right.
        SizedBox(
          width: _keySize,
          height: _keySize,
          child: IconButton(
            onPressed: onBackspace,
            icon: const Icon(
              Icons.backspace_outlined,
              color: AppColors.onSurface,
              size: 24,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDigitKey(String digit) {
    return SizedBox(
      width: _keySize,
      height: _keySize,
      child: Material(
        color: AppColors.surfaceContainer,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onDigit(digit),
          customBorder: const CircleBorder(),
          child: Center(child: Text(digit, style: AppTypography.heading2)),
        ),
      ),
    );
  }
}
