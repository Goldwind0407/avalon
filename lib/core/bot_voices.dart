import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/solo/voice_lines.dart';
import 'perf_stage.dart';
import 'web_audio.dart';

/// Plays a computer player's line in their own voice, joined from the
/// recorded pieces in `assets/voice/<persona>/` (see voice_lines.dart). A
/// line with any piece not recorded yet is not spoken at all: it is read
/// on screen as before.
class BotVoices extends ChangeNotifier with WidgetsBindingObserver {
  BotVoices({AssetBundle? bundle, this.persist = true})
      : _bundle = bundle ?? rootBundle;
  static final instance = BotVoices();
  final AssetBundle _bundle;
  final bool persist;

  bool enabled = true;
  double volume = .9;
  bool _foreground = true, _disposed = false;
  Future<Map<String, Set<String>>>? _recorded;
  AudioPlayer? _player;
  int _line = 0;

  /// The pieces of each voice that have a recording, by voice.
  Future<Map<String, Set<String>>> get recorded => _recorded ??= _list();

  /// Written by tool/voice/index_voices.py. Not Flutter's list of every
  /// asset: with twenty thousand clips in it, reading that held a phone's
  /// browser for half a second when the first line was spoken.
  static const indexAsset = 'assets/voice/recorded.txt';

  Future<Map<String, Set<String>>> _list() async {
    try {
      final text = await _bundle.loadString(indexAsset, cache: false);
      return {
        for (final line in text.split('\n'))
          if (line.trim().split(' ') case [final voice, ...final ids])
            voice: ids.toSet()
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> initialize() async {
    if (_disposed) return;
    WidgetsBinding.instance.addObserver(this);
    if (!persist) return;
    try {
      final preferences = SharedPreferencesAsync();
      enabled = await preferences.getBool('avalon.voice.enabled') ?? true;
      volume = (await preferences.getDouble('avalon.voice.volume') ?? .9)
          .clamp(0, 1);
    } catch (_) {/* Voices still work without saved settings. */}
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    enabled = value;
    if (!value) await stop();
    notifyListeners();
    if (persist) {
      try {
        await SharedPreferencesAsync().setBool('avalon.voice.enabled', value);
      } catch (_) {}
    }
  }

  Future<void> setVolume(double value) async {
    volume = value.clamp(0, 1);
    unawaited(_player?.setVolume(volume));
    if (kIsWeb) WebAudio.instance.setVoiceVolume(volume);
    notifyListeners();
    if (persist) {
      try {
        await SharedPreferencesAsync().setDouble('avalon.voice.volume', volume);
      } catch (_) {}
    }
  }

  /// The recordings [line] is said with in [persona]'s voice; null when one
  /// of them is missing (or the line has no words to say).
  Future<List<(String, int)>?> recordingsFor(
      String persona, String line) async {
    final pieces = voicePieces(line);
    if (pieces.isEmpty) return null;
    final have = (await recorded)[persona];
    if (have == null || !pieces.every((p) => have.contains(p.id))) return null;
    return [for (final piece in pieces) (voiceAsset(persona, piece), piece.pause)];
  }

  /// Lines the computers often say, for trying the voices out.
  static const samples = [
    '現在講什麼都是猜，先出任務。',
    '我沒特別想法，這隊可以。',
    '第一隊大家都是白的，讓它走吧。',
    '過吧，回來再聊。',
    '3號第1次出失敗時在隊上，這次我反對。',
  ];

  /// Plays one of [samples] in the first voice that has it all recorded,
  /// starting after [after] (the persona tried last); returns who spoke,
  /// or null when no voice has a whole sample yet.
  Future<String?> trySample({String? after}) async {
    const order = [
      'chen',
      'yu',
      'pei',
      'zhe',
      'mia',
      'kai',
      'rong',
      'wei',
      'hu'
    ];
    final start = after == null ? 0 : order.indexOf(after) + 1;
    for (var i = 0; i < order.length; i++) {
      final persona = order[(start + i) % order.length];
      for (final line in samples) {
        if (await recordingsFor(persona, line) != null) {
          unawaited(speak(persona, line));
          return persona;
        }
      }
    }
    return null;
  }

  /// The silence recorded for a pause of [ms] milliseconds (voice_lines.dart
  /// uses 180 and 350).
  static String _silence(int ms) =>
      'assets/voice/pause${ms >= 300 ? 350 : 180}.mp3';

  Completer<void> _lineChanged = Completer<void>();

  /// A new line (or silence) from now on: whatever waited on the last one
  /// lets go.
  int _nextLine() {
    if (!_lineChanged.isCompleted) _lineChanged.complete();
    _lineChanged = Completer<void>();
    return ++_line;
  }

  /// Says [line] in [persona]'s voice, cutting off whatever was being said.
  /// Completes with true once it has been said to the end; false when it
  /// was not said, or was cut off.
  Future<bool> speak(String? persona, String line) async {
    final turn = _nextLine();
    if (persona == null || !enabled || volume == 0 || !_foreground) {
      return false;
    }
    final assets = await recordingsFor(persona, line);
    if (assets == null || turn != _line || _disposed) return false;
    if (kIsWeb) {
      // On the web the line goes to an element the player's first touch
      // has unlocked (Safari on the iPhone plays nothing otherwise; see
      // web_audio_web.dart), joined into one sound.
      perfNote('voice');
      final ended = await WebAudio.instance.playVoice([
        for (final (asset, pause) in assets) ...[
          Uri.base.resolve('assets/$asset').toString(),
          if (pause > 0) Uri.base.resolve('assets/${_silence(pause)}').toString(),
        ]
      ], volume);
      perfNote(ended ? 'voiceEnd' : 'voiceCut');
      return ended && turn == _line && !_disposed;
    }
    try {
      // Never take the audio session: online, people are talking over WebRTC.
      final player =
          _player ??= AudioPlayer(handleAudioSessionActivation: false);
      await player.setVolume(volume);
      // the whole line at once, played back to back; the pauses at the
      // punctuation are short silent recordings of their own
      await player.setAudioSources([
        for (final (asset, pause) in assets) ...[
          AudioSource.asset(asset),
          if (pause > 0) AudioSource.asset(_silence(pause)),
        ]
      ]);
      if (turn != _line || _disposed) return false;
      // play() also returns when the line is cut off (paused or stopped for
      // the next one): then this line is done with the shared player, and
      // must not wait on, or stop, whatever plays next
      final cutOff = _lineChanged.future;
      await player.play();
      if (turn != _line || _disposed) return false;
      await Future.any([
        player.processingStateStream
            .firstWhere((s) => s == ProcessingState.completed),
        cutOff,
      ]);
      if (turn != _line || _disposed) return false;
      await player.stop();
      return true;
    } catch (_) {
      // A voice that cannot play must never hold up the game.
      return false;
    }
  }

  Future<void> stop() async {
    _nextLine();
    if (kIsWeb) WebAudio.instance.stopVoice();
    try {
      await _player?.stop();
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) unawaited(stop());
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_player?.dispose());
    super.dispose();
  }
}
