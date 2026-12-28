// Host side of flutter drive: writes the reported result document to
// $M1_OUT (default build/m1-results.json).

import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
      timeout: const Duration(minutes: 100),
      responseDataCallback: (data) async {
        final out = Platform.environment['M1_OUT'] ?? 'build/m1-results.json';
        final file = File(out);
        await file.parent.create(recursive: true);
        await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
        stdout.writeln('M1 results written to $out');
      },
    );
