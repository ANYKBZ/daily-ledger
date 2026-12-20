import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../l10n/localization_extensions.dart';

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    required this.onSettings,
    this.action,
  });

  final String title;
  final VoidCallback onSettings;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: Padding(
        padding: const EdgeInsets.only(left: 20, right: 8),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    semanticsLabel: title,
                    style: const TextStyle(
                      fontSize: 32,
                      letterSpacing: -0.7,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            if (action != null) action!,
            IconButton(
              key: const Key('open-settings'),
              tooltip: context.l10n.settings,
              onPressed: onSettings,
              color: Theme.of(context).colorScheme.onSurface,
              icon: const Icon(CupertinoIcons.gear_alt, size: 26),
            ),
          ],
        ),
      ),
    );
  }
}
