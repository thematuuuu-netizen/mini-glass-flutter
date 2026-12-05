import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the Roboto that ships in the Flutter SDK as the app's text fonts.
///
/// The app's text is CupertinoSystemText / CupertinoSystemDisplay, which
/// Android draws in Roboto; tests otherwise draw it in a square test font
/// about twice as wide. Returns what the text is measured with.
Future<String> loadRoboto() async {
  final String? root = Platform.environment['FLUTTER_ROOT'];
  final Directory dir = Directory(
    '${root ?? ''}/bin/cache/artifacts/material_fonts',
  );
  if (root == null || !dir.existsSync()) {
    return 'test font';
  }
  final List<File> roboto = dir
      .listSync()
      .whereType<File>()
      .where((File f) => RegExp(r'/Roboto-\w+\.ttf$').hasMatch(f.path))
      .toList();
  if (roboto.isEmpty) {
    return 'test font';
  }
  for (final String family in <String>[
    'CupertinoSystemText',
    'CupertinoSystemDisplay',
    'Roboto',
  ]) {
    final FontLoader loader = FontLoader(family);
    for (final File f in roboto) {
      loader.addFont(
        Future<ByteData>.value(ByteData.sublistView(f.readAsBytesSync())),
      );
    }
    await loader.load();
  }
  return 'Roboto (${roboto.length} files)';
}
