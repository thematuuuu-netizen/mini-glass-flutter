// Mini Glass — a showcase of the liquidum kit (Apple's Liquid Glass for
// Flutter, measured against UIKit), landscape-locked, for Android.
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquidum/liquidum.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  // As the kit's showcase does: load the glass shader ahead of time.
  await Glass.precache();
  runApp(const MiniGlassApp());
}

/// The app.
class MiniGlassApp extends StatelessWidget {
  const MiniGlassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const CupertinoApp(
      title: 'Mini Glass',
      debugShowCheckedModeBanner: false,
      home: CupertinoPageScaffold(child: Center(child: Text('Mini Glass'))),
    );
  }
}
