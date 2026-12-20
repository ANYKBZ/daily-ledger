import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoSwitch;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../l10n/localization_extensions.dart';
import '../services/device_features.dart';
import '../services/ledger_archive.dart';
import '../state/app_preferences.dart';
import '../state/ledger_controller.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.preferences,
    required this.controller,
  });

  final AppPreferences preferences;
  final LedgerController controller;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _busy = false;

  AppPreferences get _prefs => widget.preferences;
  bool get _ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  ColorScheme get _colors => Theme.of(context).colorScheme;

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _perform(AsyncCallback action) async {
    if (_busy || !_ios) return;
    setState(() => _busy = true);
    try {
      await action();
    } on PlatformException catch (error) {
      if (!mounted) return;
      final strings = context.l10n;
      _message(switch (error.code) {
        'too_large' => strings.prefLimit,
        'invalid_file' => strings.prefInvalid,
        'unavailable' => strings.prefUnavailable,
        _ => strings.prefError,
      });
    } on Exception {
      if (mounted) _message(context.l10n.prefError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changeLock(bool enabled) async {
    final verified = await DeviceFeatures.authenticate(context.l10n.prefVerify);
    if (verified && mounted) _prefs.lockEnabled = enabled;
  }

  TimeOfDay get _reminderTime {
    final minutes = _prefs.reminder ?? 20 * 60;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  Future<void> _changeReminder(bool enabled) async {
    final time = enabled
        ? await showTimePicker(context: context, initialTime: _reminderTime)
        : _reminderTime;
    if (!mounted || time == null) return;
    final scheduled = await DeviceFeatures.setReminder(
      enabled: enabled,
      hour: time.hour,
      minute: time.minute,
      title: context.l10n.appName,
      body: context.l10n.prefNotification,
    );
    if (!mounted) return;
    if (!scheduled) {
      _message(context.l10n.prefDenied);
      return;
    }
    _prefs.reminder = enabled ? time.hour * 60 + time.minute : null;
  }

  Future<void> _export({required bool backup}) async {
    final rows = await widget.controller.repository.allTransactions();
    if (!mounted) return;
    final saved = await DeviceFeatures.saveFile(
      backup ? LedgerArchive.toJson(rows) : LedgerArchive.toCsv(rows),
      backup ? 'Daily-Ledger.json' : 'Daily-Ledger.csv',
    );
    if (mounted && saved) _message(context.l10n.prefSaved);
  }

  Future<void> _restore() async {
    final controller = widget.controller;
    final existing = await controller.repository.allTransactions();
    if (!mounted) return;
    if (existing.isNotEmpty) {
      _message(context.l10n.prefNotEmpty);
      return;
    }
    final file = await DeviceFeatures.pickBackup();
    if (!mounted || file == null) return;
    final strings = context.l10n;
    try {
      final rows = LedgerArchive.parse(file);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(strings.prefRestore),
          content: Text(strings.prefConfirm(rows.length)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              key: const Key('pref-confirm-restore'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.prefRestore),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      final imported = await controller.repository.importIntoEmptyLedger(rows);
      if (!imported) {
        if (mounted) _message(strings.prefNotEmpty);
        return;
      }
    } on FormatException {
      if (mounted) _message(strings.prefInvalid);
      return;
    }
    try {
      await controller.load(propagateError: true);
      if (mounted) _message(strings.prefRestored);
    } on Exception {
      if (mounted) _message(strings.prefRefresh);
    }
  }

  Widget _choice<T extends Object>(
    String name,
    IconData icon,
    String title,
    T value,
    Map<T, String> options,
    ValueChanged<T> onChanged,
  ) {
    return _tile(
      name,
      icon,
      title,
      value: options[value],
      onTap: () async {
        final choice = await showModalBottomSheet<T>(
          context: context,
          showDragHandle: true,
          builder: (context) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final option in options.entries)
                  ListTile(
                    key: Key('pref-$name-${option.key}'),
                    title: Text(option.value),
                    selected: option.key == value,
                    trailing: option.key == value
                        ? const Icon(CupertinoIcons.checkmark)
                        : null,
                    onTap: () => Navigator.pop(context, option.key),
                  ),
              ],
            ),
          ),
        );
        if (mounted && choice != null) onChanged(choice);
      },
    );
  }

  Widget _tile(
    String name,
    IconData icon,
    String title, {
    String? value,
    bool enabled = true,
    Widget? control,
    required VoidCallback onTap,
  }) {
    return ListTile(
      key: Key('pref-$name'),
      enabled: enabled,
      leading: Icon(icon, size: 23),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(title)),
          if (value != null)
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    if (name == 'accent')
                      Icon(
                        CupertinoIcons.circle_fill,
                        size: 22,
                        color: _colors.primary,
                      ),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 16,
                        color: _colors.onSurfaceVariant,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      trailing: control ?? const Icon(CupertinoIcons.chevron_forward, size: 16),
      onTap: enabled ? onTap : null,
    );
  }

  Widget _toggle(
    String name,
    IconData icon,
    String label,
    bool value,
    ValueChanged<bool> change, {
    bool enabled = true,
  }) {
    return MergeSemantics(
      child: _tile(
        name,
        icon,
        label,
        enabled: enabled,
        onTap: () => change(!value),
        control: CupertinoSwitch(
          value: value,
          onChanged: enabled ? change : null,
        ),
      ),
    );
  }

  Widget _scale() {
    return ListTile(
      key: const Key('pref-scale'),
      leading: const Icon(CupertinoIcons.textformat_size, size: 23),
      title: Row(
        children: [
          Expanded(child: Text(context.l10n.prefScale)),
          const SizedBox(width: 12),
          const Text('A', style: TextStyle(fontSize: 13)),
          Expanded(
            flex: 2,
            child: Slider.adaptive(
              key: const Key('pref-scale-slider'),
              value: _prefs.scale,
              min: 0.85,
              max: 1.3,
              divisions: 9,
              activeColor: _colors.primary,
              label: '${(_prefs.scale * 100).round()}%',
              onChanged: (scale) => _prefs.scale = scale,
            ),
          ),
          const Text('A', style: TextStyle(fontSize: 21)),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> rows, {String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 22, 14, 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _colors.onSurfaceVariant,
            ),
          ),
        ),
        Material(
          color: _colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final row in rows) ...[
                if (row != rows.first)
                  const Divider(height: 0.5, thickness: 0.5, indent: 56),
                row,
              ],
            ],
          ),
        ),
        if (hint != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Text(
              hint,
              style: TextStyle(fontSize: 13, color: _colors.onSurfaceVariant),
            ),
          ),
      ],
    );
  }

  Widget _appearance() {
    final strings = context.l10n;
    return _section(strings.prefAppearance, [
      _choice('mode', CupertinoIcons.moon, strings.prefMode, _prefs.mode, {
        ThemeMode.system: strings.prefSystem,
        ThemeMode.light: strings.prefLight,
        ThemeMode.dark: strings.prefDark,
      }, (value) => _prefs.mode = value),
      _choice(
        'accent',
        CupertinoIcons.paintbrush,
        strings.prefAccent,
        _prefs.accent,
        {
          Accent.blue: strings.prefBlue,
          Accent.teal: strings.prefTeal,
          Accent.graphite: strings.prefGraphite,
        },
        (value) => _prefs.accent = value,
      ),
      _choice(
        'font',
        CupertinoIcons.textformat,
        strings.prefFont,
        _prefs.font,
        {AppFont.system: strings.prefDefault, AppFont.serif: strings.prefSerif},
        (value) => _prefs.font = value,
      ),
      _scale(),
    ]);
  }

  Widget _general() {
    final strings = context.l10n;
    return _section(strings.prefGeneral, [
      _choice(
        'language',
        CupertinoIcons.globe,
        strings.prefLanguage,
        _prefs.language,
        {
          'system': strings.prefSystem,
          'zh': strings.prefChinese,
          'en': strings.prefEnglish,
        },
        (value) => _prefs.language = value,
      ),
      _choice(
        'currency',
        CupertinoIcons.money_dollar_circle,
        strings.prefCurrency,
        _prefs.preferCny,
        {false: strings.prefUsd, true: strings.prefCny},
        (value) => _prefs.preferCny = value,
      ),
      _toggle(
        'reminder',
        CupertinoIcons.bell,
        strings.prefReminder,
        _prefs.reminder != null,
        (enabled) => _perform(() => _changeReminder(enabled)),
        enabled: _ios,
      ),
      if (_prefs.reminder != null)
        _tile(
          'time',
          CupertinoIcons.time,
          strings.prefTime,
          value: _reminderTime.format(context),
          enabled: _ios,
          onTap: () => _perform(() => _changeReminder(true)),
        ),
    ], hint: _prefs.preferCny ? strings.prefCurrencyHint : null);
  }

  Widget _privacy() {
    final strings = context.l10n;
    return _section(
      strings.prefPrivacy,
      [
        _toggle(
          'lock',
          CupertinoIcons.lock,
          strings.prefLock,
          _prefs.lockEnabled,
          (enabled) => _perform(() => _changeLock(enabled)),
          enabled: _ios,
        ),
        _toggle(
          'summary',
          CupertinoIcons.bubble_left,
          strings.prefSummary,
          _prefs.allowSummary,
          (enabled) => _prefs.allowSummary = enabled,
        ),
        _tile(
          'export',
          CupertinoIcons.square_arrow_up,
          strings.prefExport,
          value: 'CSV',
          enabled: _ios,
          onTap: () => _perform(() => _export(backup: false)),
        ),
        _tile(
          'backup',
          CupertinoIcons.doc_on_doc,
          strings.prefBackup,
          value: 'JSON',
          enabled: _ios,
          onTap: () => _perform(() => _export(backup: true)),
        ),
        _tile(
          'restore',
          CupertinoIcons.arrow_counterclockwise,
          strings.prefRestore,
          enabled: _ios,
          onTap: () => _perform(_restore),
        ),
      ],
      hint: [
        strings.prefSummaryHint,
        _ios ? strings.prefFilesHint : strings.prefIos,
      ].join('\n'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _prefs,
      builder: (context, _) {
        final strings = context.l10n;
        final background = _colors.brightness == Brightness.dark
            ? _colors.surface
            : _colors.surfaceContainer;
        return PopScope(
          canPop: !_busy,
          child: Scaffold(
            backgroundColor: background,
            appBar: AppBar(
              backgroundColor: background,
              leading: const BackButton(),
              titleSpacing: 0,
              title: Text(
                strings.settings,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            body: SafeArea(
              top: false,
              child: AbsorbPointer(
                absorbing: _busy,
                child: ListTileTheme(
                  data: ListTileThemeData(
                    minTileHeight: 48,
                    minLeadingWidth: 24,
                    horizontalTitleGap: 12,
                    iconColor: _colors.onSurface,
                    textColor: _colors.onSurface,
                    titleTextStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    child: Column(
                      children: [_appearance(), _general(), _privacy()],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
