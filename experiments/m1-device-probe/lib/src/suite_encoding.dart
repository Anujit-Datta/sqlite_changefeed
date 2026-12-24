// E5: value encoding inside triggers, JSON versus quote() (ADR-0012,
// FR-012, risk R-19).
//
// For each candidate encoding the suite measures availability, exact
// round-trip of stored values (storage class and value), bytes per event,
// and indicative write overhead. The reference value for a round trip is the
// value the application reads back with a plain SELECT through the adapter.
//
// NON-PRODUCTION EXPERIMENT CODE.

import 'dart:math';
import 'dart:typed_data';


import 'codecs.dart';
import 'harness.dart';

/// SQL expressions under test. `v` is the column being encoded.
const Map<String, String> encodings = {
  'quote': 'quote(v)',
  'json_typed': "json_array(typeof(v), CASE typeof(v) WHEN 'blob' THEN hex(v) ELSE v END)",
  'json_untyped': 'json_array(v)',
  'printf_17g': "printf('%!.17g', v)",
};

Object? decodeWith(String encoding, String text) {
  switch (encoding) {
    case 'quote':
      return decodeQuoteLiteral(text);
    case 'json_typed':
      return decodeTypedJson(text);
    case 'json_untyped':
      return decodeUntypedJson(text);
    case 'printf_17g':
      return parseSqlNumber(text) is int ? int.parse(text) : double.parse(text);
  }
  throw ArgumentError(encoding);
}

/// The value corpus. Each entry is a label and the Dart value to bind.
List<(String, Object?)> corpus() {
  final big = Uint8List(65536);
  for (var i = 0; i < big.length; i++) {
    big[i] = (i * 31 + 7) & 0xff;
  }
  return [
    ('null', null),
    ('int_zero', 0),
    ('int_one', 1),
    ('int_minus_one', -1),
    ('int_2^31-1', 2147483647),
    ('int_2^53+1', 9007199254740993),
    ('int64_max', 9223372036854775807),
    ('int64_min', -9223372036854775808),
    ('real_zero', 0.0),
    ('real_negative_zero', -0.0),
    ('real_one', 1.0),
    ('real_0.1', 0.1),
    ('real_0.1+0.2', 0.1 + 0.2),
    ('real_one_third', 1 / 3),
    ('real_pi', pi),
    ('real_1e16', 1e16),
    ('real_2^53+1_as_real', 9007199254740993.0),
    ('real_123456789.123456789', 123456789.123456789),
    ('real_-2.5e17', -2.5e17),
    ('real_1e-300', 1e-300),
    ('real_min_normal', 2.2250738585072014e-308),
    ('real_min_subnormal', 5e-324),
    ('real_max', 1.7976931348623157e308),
    ('real_infinity', double.infinity),
    ('real_negative_infinity', double.negativeInfinity),
    ('text_empty', ''),
    ('text_digit_one', '1'),
    ('text_apostrophe', "it's"),
    ('text_json_specials', '"q" \\ / \n\t'),
    ('text_bengali', 'বাংলা'),
    ('text_emoji', 'ok 😀'),
    ('text_with_nul', 'a\u0000b'),
    ('text_64kib', 'x' * 65536),
    ('blob_empty', Uint8List(0)),
    ('blob_00', Uint8List.fromList([0])),
    ('blob_00ff', Uint8List.fromList([0, 255])),
    ('blob_64kib', big),
  ];
}

/// Deterministic pseudo-random finite doubles spread over the whole range,
/// built from random bit patterns (NaN and infinities skipped).
List<double> randomDoubles(int n, {int seed = 20261224}) {
  final rnd = Random(seed);
  final out = <double>[];
  final b = ByteData(8);
  while (out.length < n) {
    b.setUint32(0, rnd.nextInt(1 << 32));
    b.setUint32(4, rnd.nextInt(1 << 32));
    final d = b.getFloat64(0);
    if (d.isFinite) out.add(d);
  }
  return out;
}

Future<Recorder> runEncodingSuite(ProbeContext ctx) async {
  final r = Recorder('encoding');
  final db = await ctx.fresh('e5');
  await db.execute('CREATE TABLE enc(id INTEGER PRIMARY KEY, label TEXT, v)');

  // V01: per-value round trip for every encoding.
  await r.probe('V01', 'Per-value round trip of the value corpus through each encoding',
      'ADR-0012; FR-012', () async {
    final rows = <Map<String, Object?>>[];
    var id = 0;
    for (final (label, value) in corpus()) {
      id++;
      final row = <String, Object?>{'label': label};
      final ins = await outcome(() async {
        await db.insert('enc', {'id': id, 'label': label, 'v': value});
        return 'ok';
      });
      if (ins != 'ok') {
        row['insert'] = ins;
        rows.add(row);
        continue;
      }
      final stored = (await db.rawQuery(
              'SELECT v, typeof(v) AS t, length(CAST(v AS BLOB)) AS n FROM enc WHERE id = ?',
              [id]))
          .first;
      final app = stored['v'];
      row['stored_type'] = stored['t'];
      row['stored_bytes'] = stored['n'];
      row['bound_equals_read_back'] = sameValue(value, app);
      final results = <String, Object?>{};
      for (final MapEntry(key: enc, value: expr) in encodings.entries) {
        // printf('%!.17g') is a candidate for REAL values only.
        if (enc == 'printf_17g' && stored['t'] != 'real') continue;
        final res = <String, Object?>{};
        final text = await outcome(() async {
          final rs = await db.rawQuery(
              'SELECT $expr AS e, length(CAST($expr AS BLOB)) AS n FROM enc WHERE id = ?', [id]);
          res['bytes'] = rs.first['n'];
          return rs.first['e'];
        });
        if (text is String && text.startsWith('error: ')) {
          res['encode'] = text;
        } else if (text == null) {
          res['encoded'] = null;
          res['round_trip_exact'] = app == null;
        } else {
          final s = text as String;
          res['encoded'] = s.length > 60 ? '${s.substring(0, 60)}... (${s.length} chars)' : s;
          final dec = await outcome(() async => decodeWith(enc, s));
          if (dec is String && dec.startsWith('error: ') && !(app is String && app == dec)) {
            res['decode'] = dec;
            res['round_trip_exact'] = false;
          } else {
            res['round_trip_exact'] = sameValue(app, dec);
            if (!sameValue(app, dec)) res['decoded'] = describeValue(dec);
          }
          if (enc == 'quote') {
            // Does SQLite itself parse the literal back to the stored value?
            res['sqlite_reparse_is_equal'] = await outcome(() => scalar(
                db, 'SELECT ($s) IS v FROM enc WHERE id = ?', [id]));
          }
        }
        results[enc] = res;
      }
      row['encodings'] = results;
      row['app_value'] = describeValue(app);
      rows.add(row);
    }
    return rows;
  });

  // V02: bulk REAL exactness over random bit patterns.
  await r.probe('V02', 'REAL exactness over 2,000 pseudo-random finite doubles (whole range)',
      'ADR-0012; risk R-19', () async {
    await db.execute('CREATE TABLE reals(id INTEGER PRIMARY KEY, v REAL)');
    final values = randomDoubles(2000);
    await db.transaction((txn) async {
      final b = txn.batch();
      for (var i = 0; i < values.length; i++) {
        b.insert('reals', {'id': i, 'v': values[i]});
      }
      await b.commit(noResult: true);
    });
    final out = <String, Object?>{};
    for (final enc in ['quote', 'json_typed', 'json_untyped', 'printf_17g']) {
      final expr = encodings[enc]!;
      final res = await outcome(() async {
        final rs = await db.rawQuery('SELECT id, v, $expr AS e FROM reals ORDER BY id');
        var exact = 0;
        final bad = <Object?>[];
        for (final row in rs) {
          final app = row['v'];
          final dec = await outcome(() async => decodeWith(enc, row['e'] as String));
          if (sameValue(app, dec)) {
            exact++;
          } else if (bad.length < 5) {
            bad.add({'app': describeValue(app), 'encoded': row['e'], 'decoded': describeValue(dec)});
          }
        }
        return {'exact': exact, 'total': rs.length, 'examples_not_exact': bad};
      });
      out[enc] = res;
    }
    out['quote_sqlite_reparse_equal'] = await outcome(() => scalar(db,
        'SELECT sum(CASE WHEN v = CAST(quote(v) AS REAL) THEN 1 ELSE 0 END) FROM reals'));
    out['app_read_equals_bound'] = await outcome(() async {
      final rs = await db.rawQuery('SELECT id, v FROM reals ORDER BY id');
      return rs.where((row) => sameValue(row['v'], values[row['id'] as int])).length;
    });
    return out;
  });
  await db.close();

  // V03: row encodings in triggers: bytes per event and write overhead.
  await r.probe('V03', 'Row images in triggers: bytes per event and write time, quote() versus JSON',
      'ADR-0012; NFR-005 (indicative; benchmarks are in E6)', () async {
    final rows = ctx.intOption('E5_ROWS', 5000);
    final runs = ctx.intOption('E5_RUNS', 7);
    const cols = ['id', 'name', 'qty', 'price', 'note', 'img'];
    final rowExprs = <String, String?>{
      'none': null,
      'quote': cols.map((c) => 'quote(NEW."$c")').join(" || ',' || "),
      'json_object': "json_object('id', NEW.id, 'name', NEW.name, 'qty', NEW.qty, "
          "'price', NEW.price, 'note', NEW.note, 'img', hex(NEW.img))",
      'json_array': 'json_array(NEW.id, NEW.name, NEW.qty, NEW.price, NEW.note, hex(NEW.img))',
    };
    final out = <String, Object?>{'rows_per_run': rows, 'runs': runs};
    for (final MapEntry(key: name, value: expr) in rowExprs.entries) {
      out[name] = await outcome(() async {
        final times = <int>[];
        Object? bytesPerEvent;
        for (var run = 0; run < runs; run++) {
          final d = await ctx.fresh('e5_v03_${name}_$run');
          await d.execute(changeLogDdl);
          await d.execute('CREATE TABLE r(id INTEGER PRIMARY KEY, name TEXT, qty INTEGER, '
              'price REAL, note TEXT, img BLOB)');
          if (expr != null) {
            await d.execute('CREATE TRIGGER r_ai AFTER INSERT ON r BEGIN '
                "INSERT INTO _cf_changes(tbl, op, pk, new_row) VALUES ('r', 'I', quote(NEW.id), $expr); END");
          }
          final sw = Stopwatch()..start();
          await d.transaction((txn) async {
            final b = txn.batch();
            for (var k = 0; k < rows; k++) {
              b.rawInsert('INSERT INTO r VALUES (?, ?, ?, ?, ?, ?)', [
                k,
                'item $k',
                k * 3,
                k / 7,
                k.isEven ? null : 'note for row $k',
                Uint8List.fromList([k & 0xff, (k >> 8) & 0xff, 1, 2]),
              ]);
            }
            await b.commit(noResult: true);
          });
          sw.stop();
          times.add(sw.elapsedMicroseconds);
          if (run == 0 && expr != null) {
            bytesPerEvent = await scalar(d,
                'SELECT avg(length(CAST(new_row AS BLOB))) FROM _cf_changes');
          }
          await d.close();
        }
        final sorted = List.of(times)..sort();
        return {
          'median_us': sorted[sorted.length ~/ 2],
          'raw_us': times,
          'avg_new_row_bytes': bytesPerEvent,
        };
      });
    }
    return out;
  });

  return r;
}
