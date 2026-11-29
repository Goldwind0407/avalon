part of 'bot_voice.dart';

/// Bringing up earlier games with the human player. Only ever words: a
/// memory never changes a vote or a suspicion, and never says anything about
/// the roles dealt this time.
extension BotVoiceMemory on BotVoice {
  /// Before the first quest there is nothing in this game to talk about, so
  /// this is when a bot may mention the last one. At most once a game, and
  /// not everyone at the table at once.
  DiscussionStatement? recall(BotObservation o, bool approve) {
    final m = memory;
    if (m == null ||
        o.phase != GamePhase.discussion ||
        o.history.isNotEmpty ||
        o.seat == m.humanSeat ||
        _recalledGeneration == o.generation) {
      return null;
    }
    if (_thisRound(o).where((s) => s.intent == 'recall').length >= 2) {
      return null;
    }
    _recalledGeneration = o.generation;
    final entry = m.entries.first;
    if (entry.ago >= 5 || entry.kinds.isEmpty) return null;
    final personal = entry.kinds.where((k) => k.personal).toList();
    // the game just played is worth a word; an older one, or a plain
    // "we won", only now and then
    final chance = (entry.ago == 0 ? .7 : .3) * (personal.isEmpty ? .5 : 1);
    if (random.nextDouble() > chance) return null;
    final kind = personal.isEmpty
        ? entry.kinds.first
        : personal[random.nextInt(personal.length)];
    // never say word for word what someone at the table just said
    final said = {for (final s in _thisRound(o)) s.text};
    final options = memoryLines(kind, memoryWhen(entry.ago), _n(m.humanSeat))
        .where((l) => !said.any((t) => t.startsWith(l)))
        .toList();
    if (options.isEmpty) return null;
    final line = _pick(options);
    return DiscussionStatement(
        speaker: o.seat,
        quest: o.quest,
        generation: o.generation,
        attempt: o.proposalId.attempt,
        text: '$line${firstQuest(o, approve).text}',
        team: o.team,
        supportsTeam: approve,
        switched: o.switched,
        intent: 'recall',
        topic: 'recall/${kind.name}',
        target: m.humanSeat);
  }

  /// A word about last time when the human accuses this bot ([accusedBy]) or
  /// this bot accuses the human ([accusing]). Once a game.
  /// Once a game, and only if no one else at the table has already brought
  /// up an old game in this one.
  String _aside(BotObservation o, {int? accusedBy, int? accusing}) {
    final m = memory;
    if (m == null || _asideUsed) return '';
    final round = o.statements.where((s) =>
        s.generation == o.generation &&
        s.speaker != o.seat &&
        !(s.topic?.startsWith('recall/') ?? false));
    if (round.any((s) => s.text.contains('上一局') || s.text.contains('前幾局'))) {
      return '';
    }
    String? said;
    if (accusedBy == m.humanSeat) {
      if (m.latest(EpisodeKind.accusedByYou, within: 3) case final e?) {
        said = _pick([
          '${memoryWhen(e.ago)}你也說我有問題，結果我是好人。',
          '${memoryWhen(e.ago)}你也是這樣點我，後來證明你錯了。',
          '你${memoryWhen(e.ago)}就懷疑過我，結果我是好人，這次也一樣。',
          '${memoryWhen(e.ago)}你冤枉過我一次了，這次先看紀錄好嗎？',
        ]);
      } else if (m.latest(EpisodeKind.caughtByYou, within: 3) case final e?) {
        said = _pick([
          '${memoryWhen(e.ago)}被你說中，不代表這次也是。',
          '你${memoryWhen(e.ago)}抓到我一次，不能每次都算在我頭上。',
          '${memoryWhen(e.ago)}是你猜對，這局可不一樣。',
          '別因為${memoryWhen(e.ago)}的事就先認定我，這局請看這局的紀錄。',
        ]);
      }
    } else if (accusing == m.humanSeat) {
      final who = '${m.humanSeat + 1}號';
      if (m.latest(EpisodeKind.fooled, within: 3) case final e?) {
        said = _pick([
          '${memoryWhen(e.ago)}我就是太相信$who。',
          '${memoryWhen(e.ago)}被$who騙過一次，這次我不會再放過。',
          '$who，${memoryWhen(e.ago)}我信了你，結果吃了虧，這次我會看仔細。',
          '${memoryWhen(e.ago)}我放過$who，後來才知道錯了，這局我不會再讓。',
        ]);
      } else if (m.latest(EpisodeKind.wronged, within: 3) case final e?) {
        said = _pick([
          '${memoryWhen(e.ago)}我錯怪過$who，所以這次我是對過紀錄才說的。',
          '我知道${memoryWhen(e.ago)}冤枉過$who，這次不是憑印象，是看紀錄。',
          '${memoryWhen(e.ago)}我看錯過$who一次，這次我是有根據才說。',
          '$who，${memoryWhen(e.ago)}我錯怪你，所以這回我特別把紀錄對過了。',
        ]);
      }
    }
    if (said == null) return '';
    _asideUsed = true;
    return said;
  }
}
