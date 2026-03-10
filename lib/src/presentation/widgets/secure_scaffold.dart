import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

/// Scaffold wrapper that prevents screenshots and screen recording.
///
/// On Android: sets `FLAG_SECURE` via platform channel.
/// On all platforms: overlays an opaque screen when the app is paused
/// (backgrounded), preventing the OS app switcher from showing
/// sensitive content like mnemonic phrases.
class SecureScaffold extends StatefulWidget {
  const SecureScaffold({
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    super.key,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;

  @override
  State<SecureScaffold> createState() => _SecureScaffoldState();
}

class _SecureScaffoldState extends State<SecureScaffold>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.clawallet/secure');

  bool _obscured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setSecureFlag(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setSecureFlag(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Show overlay when app is inactive/paused (app switcher visible).
    final shouldObscure =
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused;
    if (shouldObscure != _obscured) {
      setState(() => _obscured = shouldObscure);
    }
  }

  Future<void> _setSecureFlag(bool secure) async {
    try {
      await _channel.invokeMethod<void>('setSecureFlag', {'secure': secure});
    } on MissingPluginException {
      // Platform channel not available (e.g., iOS or tests).
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.surface,
          appBar: widget.appBar,
          body: widget.body,
          bottomNavigationBar: widget.bottomNavigationBar,
        ),
        if (_obscured)
          Positioned.fill(child: ColoredBox(color: AppColors.surface)),
      ],
    );
  }
}
