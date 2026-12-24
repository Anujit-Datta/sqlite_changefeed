// Runs the M1 probes on the host through sqflite_common_ffi (Linux desktop
// slice of E6, and a quick local check of every suite).
//
//   M1_SUITES=compat,bench M1_OUT=build/linux.json flutter test test/host_ffi_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:m1_probe/m1_probe.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('M1 probes on the host (sqflite_common_ffi)', () async {
    sqfliteFfiInit();
    final env = Platform.environment;
    final options = {
      for (final kv in (env['M1_OPTIONS'] ?? '').split(',').where((s) => s.contains('=')))
        kv.split('=')[0].trim(): kv.split('=')[1].trim(),
    };
    final ctx = ProbeContext(databaseFactoryFfi, options: options);
    final doc = await runSuites(ctx, parseSuites(env['M1_SUITES'] ?? ''),
        adapter: 'sqflite_common_ffi',
        labels: {'label': env['M1_LABEL'] ?? 'host', 'options': env['M1_OPTIONS'] ?? ''});
    final out = File(env['M1_OUT'] ?? 'build/m1-results-host.json');
    await out.parent.create(recursive: true);
    await out.writeAsString(const JsonEncoder.withIndent('  ').convert(doc));
  }, timeout: const Timeout(Duration(minutes: 90)));
}
