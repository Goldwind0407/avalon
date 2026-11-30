import 'package:material_ui/material_ui.dart';
import 'bot_voices.dart';
import 'theme.dart';
import 'game_sounds.dart';
import 'toast.dart';

class SoundSettingsButton extends StatelessWidget {
  const SoundSettingsButton({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: GameSounds.instance,
      builder: (context, _) => IconButton(
          tooltip: '音效設定',
          constraints: const BoxConstraints.tightFor(width: 34, height: 34),
          padding: EdgeInsets.zero,
          iconSize: 20,
          icon: Icon(
              GameSounds.instance.enabled && GameSounds.instance.volume > 0
                  ? Icons.volume_up_outlined
                  : Icons.volume_off_outlined),
          onPressed: () => showSoundSettings(context)));
}

/// Whose voice was tried last, so the next try is someone else.
String? _lastSample;

Future<void> showSoundSettings(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => ListenableBuilder(
        listenable: Listenable.merge([GameSounds.instance, BotVoices.instance]),
        builder: (context, _) {
          final sound = GameSounds.instance;
          final voices = BotVoices.instance;
          final effects = Column(mainAxisSize: MainAxisSize.min, children: [
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('開啟音效'),
                subtitle: const Text('只影響遊戲音效，不會關閉多人語音。',
                    style: TextStyle(fontSize: 12)),
                value: sound.enabled,
                onChanged: sound.setEnabled),
            Row(children: [
              const Icon(Icons.volume_down_outlined),
              Expanded(
                  child: Slider(
                      value: sound.volume,
                      onChanged: sound.enabled ? sound.setVolume : null,
                      onChangeEnd: (_) => sound.play(GameSound.turn))),
              Text('${(sound.volume * 100).round()}%'),
              IconButton(
                  tooltip: '試聽音效',
                  icon: const Icon(Icons.play_circle_outline),
                  color: AvalonTheme.gold,
                  onPressed:
                      sound.enabled ? () => sound.play(GameSound.turn) : null),
            ]),
          ]);
          final speech = Column(mainAxisSize: MainAxisSize.min, children: [
            SwitchListTile(
                key: const ValueKey('botVoices'),
                contentPadding: EdgeInsets.zero,
                title: const Text('電腦玩家語音'),
                subtitle: const Text('電腦的台詞會念出來。聲音由 AI 生成，不是真人錄音',
                    style: TextStyle(fontSize: 12)),
                value: voices.enabled,
                onChanged: voices.setEnabled),
            Row(children: [
              const Icon(Icons.record_voice_over_outlined),
              Expanded(
                  child: Slider(
                      value: voices.volume,
                      onChanged: voices.enabled ? voices.setVolume : null)),
              Text('${(voices.volume * 100).round()}%'),
              IconButton(
                  key: const ValueKey('tryBotVoice'),
                  tooltip: '試聽電腦語音',
                  icon: const Icon(Icons.play_circle_outline),
                  color: AvalonTheme.gold,
                  onPressed: voices.enabled
                      ? () async {
                          final who =
                              await voices.trySample(after: _lastSample);
                          _lastSample = who ?? _lastSample;
                          if (who == null && context.mounted) {
                            showToast(context, '還沒有錄好的電腦語音');
                          }
                        }
                      : null),
            ]),
          ]);
          // phones are held sideways: the two parts sit side by side so
          // the voice settings are not hidden below the fold
          final wide = MediaQuery.sizeOf(context).width >= 700;
          return AlertDialog(
              title: const Text('遊戲音效'),
              scrollable: true,
              clipBehavior: Clip.antiAlias,
              content: wide
                  ? SizedBox(
                      width: 640,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: effects),
                            const SizedBox(width: 32),
                            Expanded(child: speech),
                          ]))
                  : SizedBox(
                      width: 340,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        effects,
                        const Divider(height: 24),
                        speech,
                      ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('完成'))
              ]);
        }));
