import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../services/mnemonic_service.dart';

/// Single mnemonic word input field with auto-complete and masking.
///
/// Shows the word in plain text when focused, masks with `••••` when
/// unfocused (AC-022 security requirement). Displays a dropdown overlay
/// with BIP-39 word suggestions as the user types.
class WordInputField extends StatefulWidget {
  const WordInputField({
    required this.index,
    required this.mnemonicService,
    required this.onWordChanged,
    this.initialWord = '',
    super.key,
  });

  /// 1-based word position.
  final int index;

  /// Service for fetching BIP-39 word suggestions.
  final MnemonicService mnemonicService;

  /// Called when the word value changes (selection or manual input).
  final ValueChanged<String> onWordChanged;

  /// Pre-filled word value.
  final String initialWord;

  @override
  State<WordInputField> createState() => _WordInputFieldState();
}

class _WordInputFieldState extends State<WordInputField> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();

  OverlayEntry? _overlayEntry;
  List<WordSuggestion> _suggestions = [];
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialWord);
    _focusNode.addListener(_onFocusChanged);
    _controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(WordInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialWord != oldWidget.initialWord &&
        widget.initialWord != _controller.text) {
      _controller.text = widget.initialWord;
    }
  }

  @override
  void dispose() {
    _removeOverlay();
    _focusNode.removeListener(_onFocusChanged);
    _controller.removeListener(_onTextChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
    if (!_focusNode.hasFocus) {
      _removeOverlay();
    }
  }

  Future<void> _onTextChanged() async {
    final text = _controller.text.trim().toLowerCase();
    widget.onWordChanged(text);

    if (text.isEmpty || !_isFocused) {
      _removeOverlay();
      return;
    }

    try {
      final suggestions = await widget.mnemonicService.suggestWords(text);
      if (!mounted || !_isFocused) return;
      _suggestions = suggestions.take(5).toList();
      if (_suggestions.isEmpty) {
        _removeOverlay();
      } else {
        _showOverlay();
      }
    } on Object {
      // Suggestion fetch failed — silently ignore.
      _removeOverlay();
    }
  }

  void _selectWord(String word) {
    _controller.text = word;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: word.length),
    );
    widget.onWordChanged(word);
    _removeOverlay();
    _focusNode.unfocus();
  }

  void _showOverlay() {
    _removeOverlay();
    _overlayEntry = OverlayEntry(builder: (_) => _buildOverlay());
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  Widget _buildOverlay() {
    return Positioned(
      width: _overlayWidth,
      child: CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        offset: const Offset(0, 48),
        child: Material(
          elevation: 4,
          color: AppColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: _suggestions.map((s) {
              return InkWell(
                onTap: () => _selectWord(s.word),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(s.word, style: AppTypography.bodyLarge),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  double get _overlayWidth {
    final renderBox = context.findRenderObject() as RenderBox?;
    return renderBox?.size.width ?? 150;
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          border: _isFocused
              ? Border.all(color: AppColors.primary, width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            // Index label.
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              child: Text('${widget.index}.', style: AppTypography.bodyMedium),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Input or masked text.
            Expanded(child: _isFocused ? _buildInput() : _buildMask()),
          ],
        ),
      ),
    );
  }

  Widget _buildInput() {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      style: AppTypography.bodyLarge,
      autocorrect: false,
      enableSuggestions: false,
      decoration: const InputDecoration(
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildMask() {
    return GestureDetector(
      onTap: _focusNode.requestFocus,
      behavior: HitTestBehavior.opaque,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          _controller.text.isEmpty ? '' : '••••',
          style: AppTypography.bodyLarge.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
