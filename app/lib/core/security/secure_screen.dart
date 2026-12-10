import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SecureScreen {
  SecureScreen._();

  static const MethodChannel _channel = MethodChannel('catat/secure_screen');

  static Future<void> setEnabled(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('setEnabled', enabled);
    } catch (_) {
      // Platform channel tidak tersedia di test/desktop.
    }
  }
}

class SecureScreenScope extends StatefulWidget {
  const SecureScreenScope({
    super.key,
    required this.enabled,
    required this.child,
  });

  final bool enabled;
  final Widget child;

  @override
  State<SecureScreenScope> createState() => _SecureScreenScopeState();
}

class _SecureScreenScopeState extends State<SecureScreenScope> {
  @override
  void initState() {
    super.initState();
    if (widget.enabled) SecureScreen.setEnabled(true);
  }

  @override
  void didUpdateWidget(covariant SecureScreenScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) {
      SecureScreen.setEnabled(widget.enabled);
    }
  }

  @override
  void dispose() {
    if (widget.enabled) SecureScreen.setEnabled(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
