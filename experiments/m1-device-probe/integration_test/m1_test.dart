// Runs the M1 probes on a device or simulator through sqflite and hands the
// result document to the host through integration_test's reportData.
//
// The document is also printed to the device console as gzip and base64
// lines between markers. flutter drive echoes the device console, so the CI
// wrapper (.github/scripts/run_drive.py) can recover the document when the
// driver connection never delivers reportData, which happened on some
// Android API 34 emulator runs: the test passed and flutter drive then waited
// until the job timed out.
//
// Run with flutter drive (see README.md); CI does this in
// .github/workflows/m1-probes.yml.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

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
    await _printToConsole(doc);
  }, timeout: const Timeout(Duration(minutes: 90)));
}

/// Prints [doc] as compact JSON, gzip-compressed and base64-encoded, in
/// lines of at most 76 characters between marker lines. The end marker
/// carries the base64 length so the reader can tell a complete block from a
/// cut one; gzip's own CRC checks the content.
Future<void> _printToConsole(Map<String, Object?> doc) async {
  final b64 = base64.encode(gzip.encode(utf8.encode(jsonEncode(doc))));
  // ignore: avoid_print
  print('===M1-DEVICE-BEGIN===');
  for (var i = 0, n = 0; i < b64.length; i += 76, n++) {
    // ignore: avoid_print
    print('M1D:${b64.substring(i, math.min(i + 76, b64.length))}');
    // Pace the output so Android's log buffer does not drop lines.
    if (n % 40 == 39) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }
  // ignore: avoid_print
  print('===M1-DEVICE-END ${b64.length}===');
}
