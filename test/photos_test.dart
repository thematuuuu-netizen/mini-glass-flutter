import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_glass/widgets/art.dart';

/// The app precaches every photo in `photoNames` and `thumbnailNames` at
/// start-up, so a photo bundled but not listed is dead weight in the APK,
/// and one listed but not bundled fails to load.
void main() {
  test('bundledPhotos_matchThePrecachedNames', () {
    final Set<String> bundled = <String>{
      for (final FileSystemEntity f in Directory('assets/photos').listSync())
        if (f.path.endsWith('.jpg'))
          f.uri.pathSegments.last.replaceAll('.jpg', ''),
    };
    expect(bundled, <String>{...photoNames, ...thumbnailNames});
  });
}
