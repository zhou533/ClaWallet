import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import 'mnemonic_word_chip.dart';

/// 3-column grid of mnemonic word chips.
///
/// Displays words with 1-based indices in a compact grid layout.
class MnemonicGrid extends StatelessWidget {
  const MnemonicGrid({required this.words, super.key});

  final List<String> words;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: List.generate(words.length, (i) {
        return SizedBox(
          width:
              (MediaQuery.sizeOf(context).width -
                  2 * AppSpacing.pageHorizontal -
                  2 * AppSpacing.sm) /
              3,
          child: MnemonicWordChip(index: i + 1, word: words[i]),
        );
      }),
    );
  }
}
