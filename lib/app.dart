import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'data/ledger_repository.dart';
import 'l10n/generated/app_localizations.dart';
import 'pages/home_shell.dart';
import 'services/exchange_rate_service.dart';
import 'state/ledger_controller.dart';
import 'state/app_preferences.dart';
import 'widgets/privacy_gate.dart';
import 'l10n/localization_extensions.dart';

class DailyLedgerApp extends StatefulWidget {
  const DailyLedgerApp({
    super.key,
    required this.repository,
    this.locale,
    this.exchangeRateProvider,
  });

  final LedgerRepository repository;
  final Locale? locale;
  final ExchangeRateProvider? exchangeRateProvider;

  @override
  State<DailyLedgerApp> createState() => _DailyLedgerAppState();
}

class _DailyLedgerAppState extends State<DailyLedgerApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final AppPreferences _prefs;
  late Future<void> _ready;
  late final LedgerController _controller;
  Future<void> _start() async {
    await _prefs.load();
    if (mounted) await _controller.load(propagateError: true);
  }

  late final ExchangeRateProvider _exchangeRateProvider;
  FrankfurterExchangeRateService? _ownedExchangeRateService;

  @override
  void initState() {
    super.initState();
    _controller = LedgerController(widget.repository);
    _prefs = AppPreferences(
      widget.repository,
      onError: () {
        final state = _messenger.currentState;
        if (state != null && mounted) {
          state.showSnackBar(
            SnackBar(content: Text(state.context.l10n.prefsError)),
          );
        }
      },
    );
    _ready = _start();
    final providedExchangeRateProvider = widget.exchangeRateProvider;
    if (providedExchangeRateProvider != null) {
      _exchangeRateProvider = providedExchangeRateProvider;
    } else {
      final service = FrankfurterExchangeRateService();
      _ownedExchangeRateService = service;
      _exchangeRateProvider = service;
    }
  }

  @override
  void dispose() {
    _prefs.dispose();
    _controller.dispose();
    _ownedExchangeRateService?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, result) {
        if (result.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        return ListenableBuilder(
          listenable: _prefs,
          builder: (context, _) {
            final locale = _prefs.language == 'system'
                ? widget.locale
                : Locale(_prefs.language);
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: _messenger,
              locale: locale,
              onGenerateTitle: (context) => context.l10n.appName,
              theme: AppTheme.build(
                Brightness.light,
                _prefs.accent,
                _prefs.font,
              ),
              darkTheme: AppTheme.build(
                Brightness.dark,
                _prefs.accent,
                _prefs.font,
              ),
              themeMode: _prefs.mode,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) {
                final media = MediaQuery.of(context);
                return MediaQuery(
                  data: _prefs.scale == 1
                      ? media
                      : media.copyWith(
                          textScaler: TextScaler.linear(
                            media.textScaler.scale(16) / 16 * _prefs.scale,
                          ),
                        ),
                  child: PrivacyGate(
                    enabled: _prefs.lockEnabled,
                    child: child!,
                  ),
                );
              },
              home: result.hasError
                  ? Builder(
                      builder: (context) => Scaffold(
                        body: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(context.l10n.openError),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _ready = _start()),
                                child: Text(context.l10n.retry),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : HomeShell(
                      controller: _controller,
                      exchangeRateProvider: _exchangeRateProvider,
                      preferences: _prefs,
                    ),
            );
          },
        );
      },
    );
  }
}
