import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../l10n/localization_extensions.dart';
import '../services/muse_client.dart';
import '../services/muse_totals.dart';
import '../state/app_preferences.dart';
import '../state/ledger_controller.dart';
import '../widgets/page_header.dart';

class MusePage extends StatefulWidget {
  const MusePage({
    super.key,
    required this.controller,
    required this.onSettings,
    required this.allowSummary,
    this.preferences,
    this.client = const MuseClient(),
  });

  final LedgerController controller;
  final VoidCallback onSettings;
  final bool allowSummary;
  final AppPreferences? preferences;
  final MuseClient client;

  @override
  State<MusePage> createState() => _MusePageState();
}

class _MessagePair {
  _MessagePair(this.question, this.localQuery);

  final DateTime time = DateTime.now();
  final String question;
  final MuseTotals? localQuery;
  String? answer;
  MuseFailure? failure;
  bool permissionNeeded = false;

  bool get waiting => answer == null && failure == null && !permissionNeeded;
}

class _MusePageState extends State<MusePage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _chat = <_MessagePair>[];
  String? _token;
  bool _sendingOnline = false;
  late String _proxyUrl = widget.preferences?.museProxyUrl ?? widget.client.url;

  MuseClient get _client =>
      MuseClient(url: _proxyUrl, createClient: widget.client.createClient);

  bool get _waiting => _sendingOnline || (_chat.lastOrNull?.waiting ?? false);

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(MusePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _clear();
      _proxyUrl = widget.preferences?.museProxyUrl ?? widget.client.url;
    } else if (oldWidget.allowSummary && !widget.allowSummary) {
      _chat.removeWhere((pair) => pair.localQuery != null);
    }
    if (widget.preferences != null ||
        oldWidget.client.url != widget.client.url) {
      _switchProxy(widget.preferences?.museProxyUrl ?? widget.client.url);
    }
  }

  void _switchProxy(String url) {
    if (_proxyUrl == url) return;
    _proxyUrl = url;
    _token = null;
    _chat.removeWhere((pair) => pair.localQuery == null);
  }

  Future<void> _configureProxy() async {
    if (_sendingOnline) return;
    final l = context.l10n;
    final field = GlobalKey<FormFieldState<String>>();
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l.museProxy),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.museProxyHint),
            const SizedBox(height: 12),
            TextFormField(
              key: field,
              initialValue: _client.endpoint?.toString(),
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                hintText: 'https://proxy.example.org/chat',
                errorMaxLines: 4,
              ),
              validator: (value) =>
                  MuseClient(url: value?.trim() ?? '').endpoint == null
                  ? l.museProxyInvalid
                  : null,
            ),
          ],
        ),
        actions: [
          if (_proxyUrl.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, ''),
              child: Text(l.museProxyRemove),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () {
              if (field.currentState!.validate()) {
                Navigator.pop(context, field.currentState!.value!.trim());
              }
            },
            child: Text(l.saveChanges),
          ),
        ],
      ),
    );
    if (!mounted || url == null || _sendingOnline || url == _proxyUrl) return;
    setState(() => _switchProxy(url));
    widget.preferences?.museProxyUrl = url;
  }

  void _clear() {
    _input.clear();
    _chat.clear();
    _token = null;
  }

  Future<void> _confirmClear() async {
    final l = context.l10n;
    final clear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.museClear),
        content: Text(l.museClearPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(l.museClear),
          ),
        ],
      ),
    );
    if (clear == true && mounted) setState(_clear);
  }

  Future<String?> _connect(Uri endpoint) {
    final l = context.l10n;
    var token = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l.museConnect),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.museConsent(endpoint.authority)),
            const SizedBox(height: 12),
            TextField(
              autofocus: true,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(labelText: l.museToken),
              onChanged: (value) => token = value.trim(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, token),
            child: Text(l.museSend),
          ),
        ],
      ),
    );
  }

  Future<void> _send({_MessagePair? retry}) async {
    final question = retry?.question ?? _input.text.trim();
    if (question.isEmpty || _waiting) return;
    final previous = _chat.lastOrNull;
    final query = retry == null
        ? MuseTotals.parse(
            question,
            followUpTo: previous?.answer == null ? null : previous?.localQuery,
          )
        : retry.localQuery;
    final client = _client;
    final endpoint = client.endpoint;
    if (query == null && endpoint != null && _token == null) {
      final token = await _connect(endpoint);
      if (!mounted ||
          _client.endpoint != endpoint ||
          token == null ||
          token.isEmpty) {
        return;
      }
      _token = token;
    }

    final pair = _MessagePair(question, query);
    final l = context.l10n;
    setState(() {
      if (retry != null) {
        _chat.remove(retry);
      } else {
        _input.clear();
      }
      _chat.add(pair);
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    try {
      if (query != null) {
        if (!widget.allowSummary) {
          pair.permissionNeeded = true;
        } else {
          pair.answer = await query.answer(
            widget.controller.repository,
            l,
            pair.time,
          );
        }
      } else {
        _sendingOnline = true;
        pair.answer = await client.ask(
          question: question,
          token: _token ?? '',
          onlineHistory: [
            for (final item in _chat)
              if (item.localQuery == null && item.answer != null)
                (question: item.question, answer: item.answer!),
          ],
        );
      }
    } on MuseFailure catch (error) {
      pair.failure = error;
      if (error == MuseFailure.unauthorized && _chat.contains(pair)) {
        _token = null;
      }
    } catch (_) {
      pair.failure = MuseFailure.network;
    } finally {
      if (query == null) _sendingOnline = false;
    }
    // Cleared chats or revoked permissions must not be repopulated by late replies.
    if (mounted) setState(() {});
  }

  void _suggest(String question) {
    _input.value = TextEditingValue(
      text: question,
      selection: TextSelection.collapsed(offset: question.length),
    );
  }

  Future<void> _actions() async {
    final l = context.l10n;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.allowSummary) ...[
                ListTile(
                  leading: const Icon(CupertinoIcons.chart_pie),
                  title: Text(l.museExample),
                  onTap: () => Navigator.pop(context, 'example'),
                ),
                if (_chat.lastOrNull?.localQuery != null)
                  ListTile(
                    leading: const Icon(CupertinoIcons.calendar),
                    title: Text(l.museCompareExample),
                    onTap: () => Navigator.pop(context, 'compare'),
                  ),
              ] else
                ListTile(
                  leading: const Icon(CupertinoIcons.lock),
                  title: Text(l.musePrivateHint),
                  onTap: () => Navigator.pop(context, 'settings'),
                ),
              ListTile(
                leading: const Icon(Icons.link),
                title: Text(l.museProxy),
                enabled: !_sendingOnline,
                onTap: () => Navigator.pop(context, 'proxy'),
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.trash),
                title: Text(l.museClear),
                onTap: () => Navigator.pop(context, 'clear'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'example':
        _suggest(l.museExample);
      case 'compare':
        _suggest(l.museCompareExample);
      case 'clear':
        await _confirmClear();
      case 'proxy':
        await _configureProxy();
      case 'settings':
        widget.onSettings();
    }
  }

  Widget _empty() {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
        child: Column(
          children: [
            Icon(
              CupertinoIcons.chat_bubble_text,
              color: colors.primary,
              size: 42,
            ),
            const SizedBox(height: 14),
            Text(
              l.museWelcome,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              widget.allowSummary ? l.museLocalHint : l.musePrivateHint,
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.45),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (widget.allowSummary)
              TextButton(
                onPressed: () => _suggest(l.museExample),
                child: Text(l.museExample, textAlign: TextAlign.center),
              )
            else
              TextButton(
                onPressed: widget.onSettings,
                child: Text(l.museSettings),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(String text, {bool user = false}) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .78,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: user ? colors.primary : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(21).copyWith(
            bottomLeft: Radius.circular(user ? 21 : 4),
            bottomRight: Radius.circular(user ? 4 : 21),
          ),
        ),
        child: SelectableText(
          text,
          style: TextStyle(
            color: user ? colors.onPrimary : colors.onSurface,
            fontSize: 17,
            height: 1.35,
          ),
        ),
      ),
    );
  }

  Widget _turn(int index) {
    final l = context.l10n;
    final pair = _chat[index];
    final local = pair.localQuery != null;
    final stamp = DateFormat.Hm().format(pair.time);
    final today = DateUtils.isSameDay(pair.time, DateTime.now());
    final showTime =
        index == 0 ||
        pair.time.difference(_chat[index - 1].time).inMinutes >= 5;
    final showSource =
        index == 0 || local != (_chat[index - 1].localQuery != null);
    final error = switch (pair.failure) {
      MuseFailure.unconfigured => l.museOffline,
      MuseFailure.unauthorized => l.museAuthError,
      MuseFailure.rateLimited => l.museRateError,
      _ => local ? l.museLocalError : l.museNetworkError,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTime || showSource)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                [
                  if (showTime)
                    today
                        ? l.museToday(stamp)
                        : DateFormat.yMd(l.localeName)
                              .add_Hm()
                              .format(pair.time),
                  if (showSource) local ? l.museLocal : l.museOnline,
                ].join(' · '),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        _bubble(pair.question, user: true),
        if (pair.waiting)
          const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else
          _bubble(
            pair.answer ?? (pair.permissionNeeded ? l.musePrivateHint : error),
          ),
        if (pair.permissionNeeded && !widget.allowSummary)
          TextButton(onPressed: widget.onSettings, child: Text(l.museSettings))
        else if (!pair.waiting &&
            pair.answer == null &&
            index == _chat.length - 1 &&
            pair.failure != MuseFailure.unconfigured)
          TextButton.icon(
            onPressed: () => _send(retry: pair),
            icon: const Icon(CupertinoIcons.refresh, size: 16),
            label: Text(l.museRetry),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          PageHeader(title: l.museTitle, onSettings: widget.onSettings),
          Expanded(
            child: _chat.isEmpty
                ? _empty()
                : Align(
                    alignment: Alignment.topCenter,
                    child: ListView.builder(
                      controller: _scroll,
                      reverse: true,
                      shrinkWrap: true,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 4,
                      ),
                      itemCount: _chat.length,
                      itemBuilder: (context, index) =>
                          _turn(_chat.length - index - 1),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton.filledTonal(
                  tooltip: l.museActions,
                  style: IconButton.styleFrom(
                    backgroundColor: colors.surfaceContainerHighest,
                    foregroundColor: colors.onSurface,
                  ),
                  onPressed: _actions,
                  icon: const Icon(CupertinoIcons.plus),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: colors.outlineVariant),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(),
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 2000,
                            decoration:
                                InputDecoration.collapsed(hintText: l.museInput)
                                    .copyWith(
                                      counterText: '',
                                      contentPadding: const EdgeInsets.fromLTRB(
                                        16,
                                        13,
                                        4,
                                        13,
                                      ),
                                    ),
                          ),
                        ),
                        IconButton.filled(
                          tooltip: l.museSend,
                          onPressed: _waiting ? null : _send,
                          icon: const Icon(CupertinoIcons.arrow_up, size: 21),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
