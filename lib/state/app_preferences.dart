import 'dart:convert';
import 'package:flutter/foundation.dart' show mapEquals;

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../data/ledger_repository.dart';

class AppPreferences extends ChangeNotifier {
  AppPreferences(this.repository, {this.onError});
  final LedgerRepository repository;
  final VoidCallback? onError;
  Map<String, dynamic> _data = {};
  Map<String, dynamic> _persisted = {};
  bool _disposed = false;
  Future<void> _pending = Future.value();
  Future<void> get saved => _pending;

  Future<void> load() async {
    final text = await repository.readPreferences();
    if (text != null) _data = jsonDecode(text) as Map<String, dynamic>;
    _persisted = Map.of(_data);
  }

  void _set(String key, Object? value) {
    if (_data[key] == value) return;
    _data[key] = value;
    final snapshot = Map.of(_data);
    _pending = _pending.then((_) async {
      try {
        await repository.writePreferences(jsonEncode(snapshot));
        _persisted = snapshot;
      } catch (_) {
        if (_disposed) return;
        // A queued full snapshot can still persist these changes. Only roll
        // back when the visible state is the snapshot that failed.
        if (mapEquals(_data, snapshot)) {
          _data = Map.of(_persisted);
          notifyListeners();
          onError?.call();
        }
      }
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  ThemeMode get mode =>
      ThemeMode.values.asNameMap()[_data['mode']] ?? ThemeMode.system;
  set mode(ThemeMode value) => _set('mode', value.name);
  Accent get accent =>
      Accent.values.asNameMap()[_data['accent']] ?? Accent.blue;
  set accent(Accent value) => _set('accent', value.name);
  AppFont get font =>
      AppFont.values.asNameMap()[_data['font']] ?? AppFont.system;
  set font(AppFont value) => _set('font', value.name);
  double get scale =>
      ((_data['scale'] as num?) ?? 1).clamp(.85, 1.3).toDouble();
  set scale(double value) => _set('scale', value);
  String get language => _data['language'] as String? ?? 'system';
  set language(String value) => _set('language', value);
  bool get preferCny => _data['preferCny'] == true;
  set preferCny(bool value) => _set('preferCny', value);
  bool get lockEnabled => _data['lockEnabled'] == true;
  set lockEnabled(bool value) => _set('lockEnabled', value);
  bool get allowSummary => _data['allowSummary'] == true;
  set allowSummary(bool value) => _set('allowSummary', value);
  String? get museProxyUrl => _data['museProxyUrl'] as String?;
  set museProxyUrl(String value) => _set('museProxyUrl', value);
  int? get reminder => _data['reminder'] as int?;
  set reminder(int? value) => _set('reminder', value);
}
