import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:avalon_shadow_council/core/bot_voices.dart';
import 'package:avalon_shadow_council/features/solo/voice_lines.dart';

/// An asset bundle that has recordings of [pieces] in chen's voice only.
class Recorded extends CachingAssetBundle {
  Recorded(Iterable<String> pieces)
      : index = 'chen ${[for (final p in pieces) VoicePiece(p).id].join(' ')}\n'
            'yu\n';
  final String index;
  @override
  Future<ByteData> load(String key) async {
    if (key == BotVoices.indexAsset) {
      return ByteData.sublistView(utf8.encode(index));
    }
    throw StateError('no asset $key');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a line is spoken only when every piece of it is recorded', () async {
    final voices = BotVoices(
        bundle: Recorded(['3號', '第1次', '出失敗時在隊上', '這次我反對']), persist: false);
    final line = '3號第1次出失敗時在隊上，這次我反對。';
    final assets = await voices.recordingsFor('chen', line);
    expect([for (final a in assets!) a.$2], [0, 0, 180, 350]);
    expect(assets.first.$1, 'assets/voice/chen/${voicePieceId('3號')}.mp3');
    // one piece not recorded: the whole line is left to be read
    expect(await voices.recordingsFor('chen', '4號第1次出失敗時在隊上，這次我反對。'), isNull);
    // another voice has nothing recorded yet
    expect(await voices.recordingsFor('yu', line), isNull);
    expect(await voices.recordingsFor('chen', '……'), isNull);
  });

  test('the list of recordings matches the files', () {
    final folder = Directory('assets/voice');
    final onDisk = {
      for (final dir in folder.listSync().whereType<Directory>())
        dir.uri.pathSegments[dir.uri.pathSegments.length - 2]: {
          for (final f in dir.listSync().whereType<File>())
            if (f.path.endsWith('.mp3'))
              f.uri.pathSegments.last.replaceAll('.mp3', '')
        }
    }..removeWhere((_, ids) => ids.isEmpty);
    // the recordings are not in git (see .gitignore): a checkout without
    // them (CI) has nothing to compare the list with
    if (onDisk.isEmpty) {
      markTestSkipped('no recordings on this machine');
      return;
    }
    final listed = {
      for (final line in File(BotVoices.indexAsset).readAsLinesSync())
        if (line.split(' ') case [final voice, ...final ids]) voice: ids.toSet()
    };
    expect(listed.keys.toSet(), onDisk.keys.toSet(),
        reason: 'run python tool/voice/index_voices.py');
    for (final voice in onDisk.keys) {
      expect(listed[voice], onDisk[voice],
          reason: 'run python tool/voice/index_voices.py');
    }
  });
}
