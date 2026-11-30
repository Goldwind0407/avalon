import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Flutter's list of every asset holds twenty thousand voice clips; reading
/// it held a phone's browser still for half a second. An image given its
/// scale (Image.asset(scale: …), ExactAssetImage) is read as it is, without
/// that list; the voices have their own small index (BotVoices.indexAsset).
void main() {
  test('nothing reads the list of every asset', () {
    final offenders = <String>[];
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final text = file.readAsStringSync();
      if (text.contains('AssetManifest')) offenders.add('${file.path}: AssetManifest');
      for (final m in RegExp(r'(?<!Exact)AssetImage\(').allMatches(text)) {
        offenders.add('${file.path}@${m.start}: AssetImage');
      }
      for (final m in RegExp(r'Image\.asset\(').allMatches(text)) {
        // the arguments, up to the call's closing parenthesis
        var depth = 0, end = m.end - 1;
        for (; end < text.length; end++) {
          if (text[end] == '(') depth++;
          if (text[end] == ')' && --depth == 0) break;
        }
        if (!text.substring(m.start, end).contains('scale:')) {
          offenders.add('${file.path}@${m.start}: Image.asset without scale');
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
