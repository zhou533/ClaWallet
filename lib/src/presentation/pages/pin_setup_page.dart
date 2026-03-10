import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/notifiers/wallet_creation_notifier.dart';
import '../../application/notifiers/wallet_import_notifier.dart';
import '../../core/constants/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../widgets/error_message.dart';
import '../widgets/number_pad.dart';
import '../widgets/pin_input.dart';

/// PIN setup page used by both creation and import flows.
///
/// Two phases:
/// 1. "设置 PIN 码" — enter new 6-digit PIN
/// 2. "确认 PIN 码" — confirm by re-entering
///
/// Auto-advances on 6th digit. Shows shake + error on mismatch.
class PinSetupPage extends ConsumerStatefulWidget {
  const PinSetupPage({super.key});

  @override
  ConsumerState<PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends ConsumerState<PinSetupPage> {
  String _pin = '';
  bool _isConfirmPhase = false;
  bool _hasError = false;
  String? _errorMessage;

  static const _pinLength = 6;

  void _onDigit(String digit) {
    if (_pin.length >= _pinLength) return;
    setState(() {
      _pin += digit;
      _hasError = false;
      _errorMessage = null;
    });

    if (_pin.length == _pinLength) {
      _onPinComplete(_pin);
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _hasError = false;
      _errorMessage = null;
    });
  }

  void _onPinComplete(String pin) {
    if (!_isConfirmPhase) {
      // Phase 1 complete — move to confirm.
      _submitFirstPin(pin);
    } else {
      // Phase 2 complete — confirm PIN.
      _confirmPin(pin);
    }
  }

  void _submitFirstPin(String pin) {
    // Check which flow we're in and submit PIN.
    final creationState = ref.read(walletCreationNotifierProvider);
    if (creationState is WalletCreationPinSetup) {
      ref.read(walletCreationNotifierProvider.notifier).submitPin(pin);
    }

    final importState = ref.read(walletImportNotifierProvider);
    if (importState is WalletImportPinSetup) {
      ref.read(walletImportNotifierProvider.notifier).submitPin(pin);
    }

    setState(() {
      _isConfirmPhase = true;
      _pin = '';
    });
  }

  Future<void> _confirmPin(String pin) async {
    final creationState = ref.read(walletCreationNotifierProvider);
    if (creationState is WalletCreationPinConfirm) {
      if (pin != creationState.firstPin) {
        _showMismatchError();
        return;
      }
      await ref.read(walletCreationNotifierProvider.notifier).confirmPin(pin);
      return;
    }

    final importState = ref.read(walletImportNotifierProvider);
    if (importState is WalletImportPinConfirm) {
      if (pin != importState.firstPin) {
        _showMismatchError();
        return;
      }
      await ref.read(walletImportNotifierProvider.notifier).confirmPin(pin);
      return;
    }
  }

  void _showMismatchError() {
    setState(() {
      _hasError = true;
      _errorMessage = '两次输入不一致，请重新设置';
      _pin = '';
      _isConfirmPhase = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Listen for state transitions to navigate.
    _listenForNavigation();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('设置 PIN 码'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            _buildHeader(),
            const SizedBox(height: AppSpacing.xxxl),
            PinInput(
              filledCount: _pin.length,
              pinLength: _pinLength,
              hasError: _hasError,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageHorizontal,
                ),
                child: ErrorMessage(message: _errorMessage!),
              ),
            ],
            const Spacer(flex: 2),
            NumberPad(onDigit: _onDigit, onBackspace: _onBackspace),
            const SizedBox(height: AppSpacing.pageVerticalBottom),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const Icon(Icons.lock_outline, color: AppColors.primary, size: 48),
        const SizedBox(height: AppSpacing.lg),
        Text(
          _isConfirmPhase ? '确认 PIN 码' : '设置 PIN 码',
          style: AppTypography.heading2,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _isConfirmPhase ? '请再次输入相同的 PIN 码' : '请输入 6 位数字 PIN 码',
          style: AppTypography.bodyMedium,
        ),
      ],
    );
  }

  void _listenForNavigation() {
    // Creation flow: after PIN confirmed → mnemonic display.
    ref.listen(walletCreationNotifierProvider, (prev, next) {
      if (next is WalletCreationMnemonicDisplay) {
        context.go(Routes.mnemonicDisplay);
      } else if (next is WalletCreationError) {
        setState(() {
          _hasError = true;
          _errorMessage = next.message;
          _pin = '';
          _isConfirmPhase = false;
        });
      }
    });

    // Import flow: after PIN confirmed → importing → completed.
    ref.listen(walletImportNotifierProvider, (prev, next) {
      if (next is WalletImportCompleted) {
        context.go(Routes.home);
      } else if (next is WalletImportError) {
        setState(() {
          _hasError = true;
          _errorMessage = next.message;
          _pin = '';
          _isConfirmPhase = false;
        });
      }
    });
  }
}
