import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// The browser-drawn table shows its cards, role cards and tokens from
/// copies at its own size (assets/images/table/, made by
/// tool/make_table_images.py): every picture has one.
void main() {
  test('every table picture has its copy at the table size', () {
    final missing = <String>[];
    for (final folder in ['cards', 'roles', 'tokens']) {
      for (final source in Directory('assets/images/$folder')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.webp'))) {
        final name = source.uri.pathSegments.last;
        final copy = File('assets/images/table/$folder/$name');
        // (not compared by date: a checkout gives every file a new one)
        if (!copy.existsSync()) missing.add('$folder/$name');
      }
    }
    expect(missing, isEmpty, reason: 'run python tool/make_table_images.py');
  });
}
