import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/theme.dart';
import 'voice_controller.dart';
import '../../../core/toast.dart';

class VoiceControls extends StatelessWidget {
  const VoiceControls(
      {super.key,
      required this.voice,
      this.names = const {},
      this.compact = false});
  final VoiceController voice;
  final Map<String, String> names;
  final bool compact;

  Future<void> _join(BuildContext context) async {
    await voice.join();
    if (context.mounted && voice.error != null) {
      showToast(context, voice.error!);
    }
  }

  Future<void> _microphone(BuildContext context) async {
    await voice.toggleMicrophone();
    if (!context.mounted || voice.error == null) return;
    if (voice.microphoneTrouble == MicrophoneProblem.blocked) {
      await showMicrophoneHelp(context);
    } else {
      showToast(context, voice.error!);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final connected = voice.connected;
        final speaking =
            voice.speakers.map((id) => names[id] ?? '玩家').join('、');
        final label = switch (voice.status) {
          VoiceStatus.offline => '加入語音',
          VoiceStatus.connecting => '語音連線中',
          VoiceStatus.connected => speaking.isNotEmpty
              ? '$speaking 說話中'
              : voice.participants == 0
                  ? '等待其他人加入'
                  : '語音 ${voice.connections}/${voice.participants} 人',
          VoiceStatus.reconnecting => '語音重連中',
          VoiceStatus.failed => '重試語音',
        };
        final canJoin = voice.status == VoiceStatus.offline ||
            voice.status == VoiceStatus.failed;
        Widget icon(IconData icon, String tooltip, VoidCallback? action) =>
            IconButton(
              tooltip: tooltip,
              onPressed: action,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 32, height: 34),
              iconSize: 20,
              color: AvalonTheme.gold,
              icon: Icon(icon),
            );
        if (canJoin) {
          return Tooltip(
              message: voice.error ?? label,
              child: compact
                  ? icon(Icons.headset, label, () => _join(context))
                  : TextButton.icon(
                      onPressed: () => _join(context),
                      icon: const Icon(Icons.headset, size: 18),
                      label: Text(label),
                      style: TextButton.styleFrom(minimumSize: Size.zero)));
        }
        return Row(mainAxisSize: MainAxisSize.min, children: [
          if (!compact)
            SizedBox(
                width: 110,
                child: Tooltip(
                    message: connected && voice.connections < voice.participants
                        ? '$label；部分玩家尚未連上，請離開語音再加入，或切換 Wi-Fi／行動網路後重試。'
                        : label,
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11,
                            color: speaking.isEmpty
                                ? AvalonTheme.muted
                                : AvalonTheme.green)))),
          icon(
              voice.microphone ? Icons.mic : Icons.mic_off,
              voice.microphone
                  ? '關閉麥克風'
                  : !voice.microphoneAllowed
                      ? '等待發言權'
                      : '開啟麥克風',
              connected &&
                      !voice.microphoneBusy &&
                      (voice.microphoneAllowed || voice.microphone)
                  ? () => _microphone(context)
                  : null),
          icon(Icons.call_end, '離開語音', () => voice.leave()),
        ]);
      });
}

/// Shown on the seat of a player whose phone has gone quiet.
class AwayMark extends StatelessWidget {
  const AwayMark({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(
      width: 16,
      child: Tooltip(
          message: '斷線了，暫時由電腦代理',
          child: Icon(Icons.smart_toy, size: 14, color: AvalonTheme.muted)));
}

/// Only this little indicator rebuilds on active-speaker changes.
class VoiceSpeakingMark extends StatelessWidget {
  const VoiceSpeakingMark({super.key, required this.voice, required this.uid});
  final VoiceController voice;
  final String uid;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: voice,
      builder: (context, child) => SizedBox(
          width: 16,
          child: voice.isSpeaking(uid)
              ? const Tooltip(
                  message: '說話中',
                  child:
                      Icon(Icons.volume_up, size: 14, color: AvalonTheme.green))
              : const SizedBox.shrink()));
}

/// How to let the game use the microphone again. A browser asked once and
/// was told no (or the prompt was closed) keeps that answer and no longer
/// asks; the player changes it where this device keeps it.
List<String> microphoneHelpSteps(
    {required bool web, required TargetPlatform platform}) {
  final apple =
      platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
  if (!web) {
    return [
      apple
          ? '打開 iPhone 的「設定」→「阿瓦隆」→ 打開「麥克風」。'
          : '打開手機的「設定」→「應用程式」→「阿瓦隆」→「權限」→ 麥克風選「允許」。',
      '回到遊戲，再按一次麥克風。',
    ];
  }
  if (apple && platform == TargetPlatform.iOS) {
    return const [
      'Safari：點網址列左邊的「aA」或選單圖示 →「網站設定」→「麥克風」選「允許」。',
      '加到主畫面的阿瓦隆或用 Chrome：到 iPhone「設定」→（「App」→）「Safari」或「Chrome」→「麥克風」改成允許。',
      '重新整理頁面（或關掉再開），回到房間再按一次麥克風。',
    ];
  }
  return const [
    '點網址列左邊的圖示（鎖頭或調整圖示）→「權限」或「網站設定」→「麥克風」選「允許」。',
    '加到主畫面的阿瓦隆：開啟後點右上角選單（⋮）→「網站設定」或長按圖示 →「應用程式資訊」→ 權限。',
    '還是不行的話，確認手機或電腦的系統設定裡，瀏覽器本身有麥克風權限。',
    '重新整理頁面，回到房間再按一次麥克風。',
  ];
}

Future<void> showMicrophoneHelp(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
          title: const Text('沒有麥克風權限'),
          scrollable: true,
          content: SizedBox(
            width: 460,
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('之前拒絕過麥克風，${kIsWeb ? '瀏覽器' : '手機'}會記住，不會再問。請照下面改成允許：',
                      style: TextStyle(color: AvalonTheme.muted, fontSize: 13)),
                  const SizedBox(height: 10),
                  for (final (i, step) in microphoneHelpSteps(
                          web: kIsWeb, platform: defaultTargetPlatform)
                      .indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('${i + 1}. $step'),
                    ),
                  const Text('不開麥克風也能聽別人說話。',
                      style: TextStyle(color: AvalonTheme.muted, fontSize: 12)),
                ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('知道了'))
          ],
        ));
