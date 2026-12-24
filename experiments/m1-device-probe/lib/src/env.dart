// Environment details recorded with every result file.
//
// NON-PRODUCTION EXPERIMENT CODE.

import 'dart:io';

import 'harness.dart';

/// Versions of the packages this harness pins in pubspec.yaml. Recorded so a
/// result file says which wrapper produced it.
const Map<String, String> pinnedPackages = {
  'sqflite': '2.4.8',
  'sqflite_common_ffi': '2.4.8',
};

Future<Map<String, Object?>> collectEnvironment(ProbeContext ctx,
    {required String adapter, Map<String, String> labels = const {}}) async {
  final db = await ctx.fresh('env');
  try {
    final compileOptions = [
      for (final r in await db.rawQuery('PRAGMA compile_options')) r.values.first
    ];
    return {
      'labels': labels,
      'adapter': adapter,
      'pinned_packages': pinnedPackages,
      'dart_version': Platform.version,
      'os': Platform.operatingSystem,
      'os_version': Platform.operatingSystemVersion,
      'processors': Platform.numberOfProcessors,
      'android_sdk_int': await _androidSdkInt(),
      'sqlite_version': await scalar(db, 'SELECT sqlite_version()'),
      'sqlite_source_id': await scalar(db, 'SELECT sqlite_source_id()'),
      'compile_options': compileOptions,
      'defaults': {
        'journal_mode': await pragma(db, 'journal_mode'),
        'synchronous': await pragma(db, 'synchronous'),
        'page_size': await pragma(db, 'page_size'),
        'foreign_keys': await pragma(db, 'foreign_keys'),
        'recursive_triggers': await pragma(db, 'recursive_triggers'),
        'legacy_alter_table': await outcome(() => pragma(db, 'legacy_alter_table')),
        'busy_timeout': await outcome(() => pragma(db, 'busy_timeout')),
      },
      'databases_path': await ctx.factory.getDatabasesPath(),
    };
  } finally {
    await db.close();
  }
}

Future<Object?> _androidSdkInt() async {
  if (!Platform.isAndroid) return null;
  return outcome(() async {
    final r = await Process.run('getprop', ['ro.build.version.sdk']);
    return (r.stdout as String).trim();
  });
}
