import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/ledger_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(DailyLedgerApp(repository: SqfliteLedgerRepository()));
}
