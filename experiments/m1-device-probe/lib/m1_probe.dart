// Entry point of the M1 probe harness.
//
// NON-PRODUCTION EXPERIMENT CODE. See README.md in this directory.

import 'src/env.dart';
import 'src/harness.dart';
import 'src/suite_bench.dart';
import 'src/suite_compat.dart';
import 'src/suite_connection.dart';
import 'src/suite_encoding.dart';
import 'src/suite_grouping.dart';
import 'src/suite_suppression.dart';

export 'src/harness.dart' show OpenOptionsBuilder, ProbeContext;

/// Result file format version. Bump when the JSON layout changes.
const String resultSchema = 'sqlite_changefeed.m1-results/1';

/// Suites by name, with the experiment they serve.
final Map<String, Future<Recorder> Function(ProbeContext)> suites = {
  'compat': runCompatSuite, // E1, E2
  'connection': runConnectionSuite, // E3
  'suppression': runSuppressionSuite, // E4
  'encoding': runEncodingSuite, // E5
  'bench': runBenchSuite, // E6
  'grouping': runGroupingSuite, // E7
};

/// Runs the named suites and returns one JSON-serialisable result document.
Future<Map<String, Object?>> runSuites(ProbeContext ctx, List<String> names,
    {required String adapter, Map<String, String> labels = const {}}) async {
  final started = DateTime.now().toUtc();
  final env = await collectEnvironment(ctx, adapter: adapter, labels: labels);
  final results = <Object?>[];
  final skipped = <String>[];
  for (final name in names) {
    final run = suites[name];
    if (run == null) {
      // A suite requested by CI that this revision does not contain yet.
      skipped.add(name);
      continue;
    }
    results.add((await run(ctx)).toJson());
  }
  return {
    'schema': resultSchema,
    'started_utc': started.toIso8601String(),
    'finished_utc': DateTime.now().toUtc().toIso8601String(),
    'environment': env,
    'suites_run': [for (final n in names) if (!skipped.contains(n)) n],
    'suites_not_in_this_revision': skipped,
    'results': results,
  };
}

/// Parses a comma-separated suite list; empty means every suite except bench.
List<String> parseSuites(String raw) {
  final names = raw.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  return names.isEmpty ? suites.keys.where((s) => s != 'bench').toList() : names;
}
