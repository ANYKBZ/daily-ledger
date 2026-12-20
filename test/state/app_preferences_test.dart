import 'package:flutter_test/flutter_test.dart';
import 'package:shou_zhi_ben/state/app_preferences.dart';

import '../support/in_memory_repository.dart';

class _PreferencesStore extends InMemoryLedgerRepository {
  bool writable = true;
  @override
  Future<void> writePreferences(String value) async {
    if (!writable) throw Exception('No space');
    await super.writePreferences(value);
  }
}

void main() {
  test(
    'privacy switches revert to the last saved settings on write failure',
    () async {
      final repository = _PreferencesStore();
      var errors = 0;
      final prefs = AppPreferences(repository, onError: () => errors++);
      addTearDown(prefs.dispose);
      prefs.language = 'zh';
      await prefs.saved;
      repository.writable = false;
      prefs.lockEnabled = true;
      prefs.allowSummary = true;
      await prefs.saved;
      expect(errors, 1);
      expect(prefs.lockEnabled, isFalse);
      expect(prefs.allowSummary, isFalse);
      expect(prefs.language, 'zh');
      repository.writable = true;
      prefs.lockEnabled = true;
      await prefs.saved;
      final reopened = AppPreferences(repository);
      addTearDown(reopened.dispose);
      await reopened.load();
      expect(reopened.lockEnabled, isTrue);
      expect(reopened.allowSummary, isFalse);
    },
  );
}
