import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../core/formatters.dart';
import '../l10n/localization_extensions.dart';
import '../models/ledger_transaction.dart';
import '../state/ledger_controller.dart';
import '../widgets/page_header.dart';

class EntryPage extends StatefulWidget {
  const EntryPage({
    super.key,
    required this.controller,
    required this.onSettings,
    required this.onDetails,
    this.imagePicker,
  });

  final LedgerController controller;
  final VoidCallback onSettings;
  final VoidCallback onDetails;
  final ImagePicker? imagePicker;

  @override
  State<EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<EntryPage> {
  Timer? _successTimer;

  TransactionType _type = TransactionType.expense;
  ExpenseCategory _category = ExpenseCategory.food;
  DateTime _date = DateTools.dateOnly(DateTime.now());
  String _amountText = '';
  String _note = '';
  bool _saving = false;
  bool _showSuccessBanner = false;

  @override
  void dispose() {
    _successTimer?.cancel();
    super.dispose();
  }

  void _pressKey(String key) {
    setState(() {
      if (key == 'backspace') {
        if (_amountText.isNotEmpty) {
          _amountText = _amountText.substring(0, _amountText.length - 1);
        }
        return;
      }

      if (key == '.') {
        if (_amountText.contains('.')) return;
        _amountText = _amountText.isEmpty ? '0.' : '$_amountText.';
        return;
      }

      final decimalIndex = _amountText.indexOf('.');
      if (decimalIndex >= 0 && _amountText.length - decimalIndex - 1 >= 2) {
        return;
      }
      if (_amountText.length >= 10) return;
      if (_amountText == '0') {
        _amountText = key;
      } else {
        _amountText += key;
      }
    });
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTools.dateOnly(DateTime.now()),
    );
    if (mounted && selected != null) setState(() => _date = selected);
  }

  Future<void> _editNote() async {
    var draft = _note;
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.entryNote),
        content: TextFormField(
          initialValue: _note,
          autofocus: true,
          maxLength: 100,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(hintText: context.l10n.note),
          onChanged: (value) => draft = value,
          onFieldSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, draft),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
        ],
      ),
    );
    if (mounted && value != null) setState(() => _note = value.trim());
  }

  Future<void> _openPhotoMenu() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: Text(context.l10n.takePhoto),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: Text(context.l10n.choosePhoto),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final image = await (widget.imagePicker ?? ImagePicker()).pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 1800,
        requestFullMetadata: false,
      );
      if (image == null) return;
      final preview = FileImage(File(image.path));
      try {
        if (mounted) await _showPhotoPreview(preview);
      } finally {
        PaintingBinding.instance.imageCache.evict(preview);
        _removePickerCopy(preview.file);
      }
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.cameraUnavailable)));
    }
  }

  static void _removePickerCopy(File file) {
    // iOS creates image_picker_* copies for both the camera and the library.
    // Desktop pickers can return original files, even in a shared temp folder.
    final iosCopy =
        defaultTargetPlatform == TargetPlatform.iOS &&
        p.basename(file.path).startsWith('image_picker_');
    if (!iosCopy && !Platform.isAndroid) return;
    try {
      if (FileSystemEntity.typeSync(file.path, followLinks: false) !=
          FileSystemEntityType.file) {
        return;
      }
      final temporary = Directory.systemTemp.resolveSymbolicLinksSync();
      final resolved = file.resolveSymbolicLinksSync();
      if (p.isWithin(temporary, resolved)) file.deleteSync();
    } on FileSystemException {
      // The picker may already have removed its copy.
    }
  }

  Future<void> _showPhotoPreview(FileImage image) async {
    final route = DialogRoute<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.photoPreviewTitle),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: Image(
                  image: image,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) =>
                      Text(context.l10n.cameraUnavailable),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(dialogContext.l10n.photoPreviewMessage),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.l10n.close),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.l10n.continueManually),
          ),
        ],
      ),
    );
    // Unlike showDialog's pop result, completed also resolves on disposal of
    // the whole navigator, and only after the preview stops using the file.
    unawaited(Navigator.of(context).push(route));
    await route.completed;
  }

  Future<void> _save() async {
    if (_saving) return;
    final cents = MoneyFormatter.parseCents(_amountText);
    if (cents == null || cents <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.invalidAmount)));
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.controller.add(
        type: _type,
        amountCents: cents,
        category: _category,
        date: _date,
        note: _note,
      );
    } on Exception {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.entrySaveError)));
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _type = TransactionType.expense;
      _category = ExpenseCategory.food;
      _date = DateTools.dateOnly(DateTime.now());
      _amountText = '';
      _note = '';
      _showSuccessBanner = true;
    });
    _successTimer?.cancel();
    _successTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _showSuccessBanner = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: AbsorbPointer(
                absorbing: _saving,
                child: LayoutBuilder(builder: _buildForm),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 20,
            right: 20,
            child: _SavedBanner(visible: _showSuccessBanner),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(BuildContext context, BoxConstraints constraints) {
    final compact = constraints.maxHeight < 660;
    final gap = compact ? 8.0 : 16.0;
    final saveHeight = compact ? 48.0 : 52.0;
    final bottom = compact ? 8.0 : 22.0;
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: context.l10n.entryTitle,
          onSettings: widget.onSettings,
        ),
        if (!compact) const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _TransactionTypeSelector(
            type: _type,
            onChanged: (type) => setState(() => _type = type),
          ),
        ),
        Expanded(
          child: _AmountPanel(
            amountText: _amountText,
            onPhotoPressed: _openPhotoMenu,
          ),
        ),
        _CategorySelector(
          compact: compact,
          selected: _type == TransactionType.income
              ? ExpenseCategory.income
              : _category,
          onSelected: (category) => setState(() => _category = category),
        ),
        SizedBox(height: gap),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _EntryDetailsCard(
            date: _date,
            note: _note,
            onChooseDate: _chooseDate,
            onEditNote: _editNote,
            onDetails: widget.onDetails,
          ),
        ),
        SizedBox(height: gap),
        Expanded(
          flex: compact ? 3 : 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _NumberPad(onKey: _pressKey),
          ),
        ),
      ],
    );

    // Scroll only in landscape or when the system keyboard shortens the page.
    // Keep the save action outside that area, even on the smallest phones.
    final available = constraints.maxHeight - gap - saveHeight - bottom;
    const minimumFormHeight = 500.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: available >= minimumFormHeight
              ? form
              : SingleChildScrollView(
                  child: SizedBox(height: minimumFormHeight, child: form),
                ),
        ),
        Padding(
          key: const Key('save-action-bar'),
          padding: EdgeInsets.fromLTRB(16, gap, 16, bottom),
          child: SizedBox(
            height: saveHeight,
            child: FilledButton(
              key: const Key('save-transaction'),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: _saving ? null : _save,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  context.l10n.saveTransaction,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TransactionTypeSelector extends StatelessWidget {
  const _TransactionTypeSelector({required this.type, required this.onChanged});

  final TransactionType type;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: radius,
      child: Row(
        children: [
          for (final option in [
            TransactionType.expense,
            TransactionType.income,
          ])
            Expanded(
              child: Semantics(
                selected: option == type,
                button: true,
                child: Material(
                  color: option == type ? colors.primary : Colors.transparent,
                  borderRadius: radius,
                  child: InkWell(
                    key: Key('${option.name}-type'),
                    borderRadius: radius,
                    onTap: () => onChanged(option),
                    child: SizedBox(
                      height: 44,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            option == TransactionType.expense
                                ? context.l10n.expense
                                : context.l10n.income,
                            style: TextStyle(
                              color: option == type
                                  ? colors.onPrimary
                                  : colors.onSurface,
                              fontWeight: FontWeight.w600,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AmountPanel extends StatelessWidget {
  const _AmountPanel({required this.amountText, required this.onPhotoPressed});

  final String amountText;
  final VoidCallback onPhotoPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      alignment: Alignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 74, vertical: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              MoneyFormatter.inputDisplay(amountText),
              key: const Key('amount-display'),
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 58,
                height: 1.1,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.6,
              ),
            ),
          ),
        ),
        Positioned(
          right: 20,
          child: IconButton(
            key: const Key('receipt-photo-button'),
            tooltip: context.l10n.photoRecord,
            onPressed: onPhotoPressed,
            style: IconButton.styleFrom(
              minimumSize: const Size.square(48),
              backgroundColor: colors.surfaceContainerLow,
              foregroundColor: colors.onSurface,
              side: BorderSide(color: colors.outlineVariant),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            icon: const Icon(CupertinoIcons.camera, size: 28),
          ),
        ),
      ],
    );
  }
}

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.selected,
    required this.compact,
    required this.onSelected,
  });

  final ExpenseCategory selected;
  final bool compact;
  final ValueChanged<ExpenseCategory> onSelected;

  static const _icons = {
    ExpenseCategory.food: Icons.restaurant_outlined,
    ExpenseCategory.transport: Icons.directions_bus_outlined,
    ExpenseCategory.shopping: CupertinoIcons.cart,
    ExpenseCategory.housing: CupertinoIcons.house,
    ExpenseCategory.other: CupertinoIcons.ellipsis,
    ExpenseCategory.income: CupertinoIcons.money_dollar_circle,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final income = selected == ExpenseCategory.income;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final category in _icons.keys)
            if (income == (category == ExpenseCategory.income))
              Flexible(
                child: Semantics(
                  selected: selected == category,
                  button: !income,
                  child: InkWell(
                    key: Key('category-${category.name}'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: income ? null : () => onSelected(category),
                    child: SizedBox(
                      width: double.infinity,
                      height: compact ? 68 : 84,
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: compact ? 44 : 56,
                            height: compact ? 44 : 56,
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected == category && !income
                                    ? colors.primary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              _icons[category],
                              size: compact ? 24 : 28,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                category.label(context.l10n),
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontSize: 16,
                                  fontWeight: selected == category
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _EntryDetailsCard extends StatelessWidget {
  const _EntryDetailsCard({
    required this.date,
    required this.note,
    required this.onChooseDate,
    required this.onEditNote,
    required this.onDetails,
  });

  final DateTime date;
  final String note;
  final VoidCallback onChooseDate;
  final VoidCallback onEditNote;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateLabel = DateUtils.isSameDay(date, now)
        ? context.l10n.entryToday
        : (date.year == now.year
                  ? DateFormat.Md(locale)
                  : DateFormat.yMd(locale))
              .format(date);
    const divider = VerticalDivider(indent: 13, endIndent: 13, width: 1);
    return _EntrySurface(
      radius: 16,
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            _DetailButton(
              key: const Key('entry-date'),
              icon: CupertinoIcons.calendar,
              label: dateLabel,
              onTap: onChooseDate,
            ),
            divider,
            _DetailButton(
              key: const Key('entry-note'),
              icon: CupertinoIcons.pencil,
              label: note.isEmpty ? context.l10n.entryNote : note,
              onTap: onEditNote,
              truncate: note.isNotEmpty,
            ),
            divider,
            _DetailButton(
              key: const Key('entry-details'),
              label: context.l10n.entryDetails,
              color: colors.primary,
              onTap: onDetails,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailButton extends StatelessWidget {
  const _DetailButton({
    super.key,
    this.icon,
    this.color,
    this.truncate = false,
    required this.label,
    required this.onTap,
  });

  final IconData? icon;
  final Color? color;
  final String label;
  final VoidCallback onTap;
  final bool truncate;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
      style: TextStyle(
        color: color ?? Theme.of(context).colorScheme.onSurface,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              if (icon != null)
                Icon(
                  icon,
                  size: 21,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              Flexible(
                child: truncate
                    ? text
                    : FittedBox(fit: BoxFit.scaleDown, child: text),
              ),
              if (icon == null)
                Icon(CupertinoIcons.chevron_forward, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedBanner extends StatelessWidget {
  const _SavedBanner({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedSlide(
        key: const Key('saved-banner-slide'),
        offset: visible ? Offset.zero : const Offset(0, -1.5),
        duration: const Duration(milliseconds: 180),
        curve: visible ? Curves.easeOutCubic : Curves.easeInCubic,
        child: AnimatedOpacity(
          key: const Key('saved-banner'),
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 140),
          child: Material(
            color: Theme.of(context).colorScheme.primary,
            elevation: 8,
            shadowColor: Theme.of(context).colorScheme.shadow.withAlpha(65),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      context.l10n.saved,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberPad extends StatelessWidget {
  const _NumberPad({required this.onKey});

  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', 'backspace'],
    ];
    return Column(
      spacing: 6,
      children: [
        for (final row in rows)
          Expanded(
            child: Row(
              spacing: 6,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final value in row)
                  Expanded(
                    child: _EntrySurface(
                      key: Key('keypad-$value'),
                      radius: 12,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onKey(value),
                        child: Center(
                          child: value == 'backspace'
                              ? Icon(
                                  CupertinoIcons.delete_left,
                                  semanticLabel: context.l10n.entryBackspace,
                                  color: colors.onSurface,
                                  size: 28,
                                )
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    value,
                                    style: TextStyle(
                                      color: colors.onSurface,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 29,
                                      height: 1.1,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _EntrySurface extends StatelessWidget {
  const _EntrySurface({super.key, required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withAlpha(24),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        borderRadius: borderRadius,
        color: colors.surfaceContainerLow,
        child: child,
      ),
    );
  }
}
