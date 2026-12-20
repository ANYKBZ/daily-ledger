import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/localization_extensions.dart';
import '../services/device_features.dart';

/// Wrap the navigator so that sheets and pushed routes are protected too.
class PrivacyGate extends StatefulWidget {
  const PrivacyGate({super.key, required this.enabled, required this.child});
  final bool enabled;
  final Widget child;

  @override
  State<PrivacyGate> createState() => _PrivacyGateState();
}

class _PrivacyGateState extends State<PrivacyGate> with WidgetsBindingObserver {
  late bool _locked;
  bool _obscured = false;
  bool _verifying = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _locked = widget.enabled;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(PrivacyGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _locked = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enabled) return;
    if (state != AppLifecycleState.resumed) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    setState(() {
      _obscured = state != AppLifecycleState.resumed;
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden) {
        _generation++;
        _locked = true;
      }
    });
  }

  Future<void> _verify() async {
    final generation = _generation;
    setState(() => _verifying = true);
    try {
      final verified = await DeviceFeatures.authenticate(
        context.l10n.lockReason,
      );
      if (mounted && verified && generation == _generation) {
        setState(() => _locked = false);
      }
    } on PlatformException {
      // A cancelled or unavailable system prompt must never unlock the ledger.
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hide = widget.enabled && (_locked || _obscured);
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: hide,
          child: ExcludeFocus(
            excluding: hide,
            child: TickerMode(enabled: !hide, child: widget.child),
          ),
        ),
        if (hide)
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: Center(
              child: FilledButton.icon(
                onPressed: _verifying || _obscured ? null : _verify,
                icon: const Icon(Icons.lock_outline),
                label: Text(context.l10n.unlock),
              ),
            ),
          ),
      ],
    );
  }
}
