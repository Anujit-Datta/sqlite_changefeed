// M1 probe harness host app. The experiments run as integration tests
// (see integration_test/m1_test.dart); this screen only identifies the app.
import 'package:flutter/widgets.dart';

void main() => runApp(const ProbeApp());

class ProbeApp extends StatelessWidget {
  const ProbeApp({super.key});

  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: Text('sqlite_changefeed M1 probe harness')),
      );
}
