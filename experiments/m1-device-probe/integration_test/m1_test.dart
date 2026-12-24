// Runs the M1 probes on a device or simulator through sqflite and hands the
// result document to the host through integration_test's reportData.
//
// Run with flutter drive (see README.md); CI does this in
// .github/workflows/m1-probes.yml.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:m1_probe/m1_probe.dart';
import 'package:sqflite/sqflite.dart';

const _suites = String.fromEnvironment('M1_SUITES');
const _label = String.fromEnvironment('M1_LABEL', defaultValue: 'local');
const _options = String.fromEnvironment('M1_OPTIONS');

Map<String, String> _parseOptions(String raw) => {
      for (final kv in raw.split(',').where((s) => s.contains('=')))
        kv.split('=')[0].trim(): kv.split('=')[1].trim(),
    };

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M1 probes', (tester) async {
    final ctx = ProbeContext(databaseFactory,
        options: _parseOptions(_options),
        androidWalOptions: Platform.isAndroid
            ? ({onConfigure, singleInstance = true}) => OpenDatabaseOptionsSqflitePlugin(
                onConfigure: onConfigure,
                singleInstance: singleInstance,
                androidWalEnabled: true)
            : null);
    final doc = await runSuites(ctx, parseSuites(_suites),
        adapter: 'sqflite', labels: {'label': _label, 'options': _options});
    binding.reportData = doc;
  }, timeout: const Timeout(Duration(minutes: 90)));
}
