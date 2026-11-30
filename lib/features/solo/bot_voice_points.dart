part of 'bot_voice.dart';

/// One thing a bot can say about this proposal or the public record.
class _Point {
  _Point(this.key, this.text,
      {this.intent = 'opinion',
      this.target,
      this.position,
      this.questionTo,
      this.stance = false,
      this.once = false,
      this.brief,
      this.weight = 1,
      this.ownCardQuest,
      this.quests = const []});

  /// What it is about; two speakers with the same key make the same point.
  final String key;
  final String text, intent;
  final int? target, questionTo, ownCardQuest;
  final DiscussionPosition? position;

  /// The text already says which way this bot votes.
  final bool stance;

  /// Worth saying only once in a game.
  final bool once;

  /// A later speaker can say "same as N" and repeat it.
  final String? brief;
  bool get agreeable => brief != null;
  final double weight;
  final List<int> quests;
}

/// Lines that cite what actually happened: who was on which quest, who voted
/// how, who was dropped or left out. Every fact comes from the public record;
/// private knowledge only decides whom a bot leaves out of its remarks.
extension BotVoicePoints on BotVoice {
  String _n(int seat) => '${seat + 1}號';
  String _ns(Iterable<int> seats) => seats.map(_n).join('、');

  bool _hasRecord(BotObservation o, int s) =>
      o.history.any((q) => q.team.contains(s));
  bool _clean(BotObservation o, int s) =>
      _failedWith(o, s).isEmpty && _cleanWith(o, s).isNotEmpty;

  /// Failed quests whose team [s] voted against from outside it.
  List<int> _opposedFailures(BotObservation o, int s) => [
        for (var q = 0; q < o.history.length; q++)
          if (o.history[q].fails > 0 &&
              o.history[q].excaliburTarget == null &&
              !o.history[q].team.contains(s))
            for (final p in o.proposals)
              if (p.quest == q + 1 &&
                  p.approved &&
                  p.attempt < 5 &&
                  !p.votes[s])
                q + 1
      ];

  /// The team this proposal is naturally compared with: the one just voted
  /// down, or the last quest's.
  List<int> _previousTeam(BotObservation o) {
    final earlier = [
      for (final p in o.proposals)
        if (p.quest == o.quest && p.attempt < o.proposalId.attempt) p
    ];
    if (earlier.isNotEmpty) return earlier.last.team;
    return o.history.isEmpty ? const [] : o.history.last.team;
  }

  String _stance(bool approve) => _closing(approve);

  /// One of [shared], or (most of the time) this regular's own wording of
  /// the same [kind] of remark (persona_points.dart) with [fill] put in.
  String _say(String kind, List<String> shared,
          [Map<String, String> fill = const {}]) =>
      _pick(_own(shared, persona?.points[kind], fill));

  /// Why the leader picked these people.
  _Point? _leaderPoint(BotObservation o, Set<int> allies) {
    final me = o.seat;
    final others = [
      for (final s in o.team)
        if (s != me) s
    ];
    if (others.isEmpty || o.history.isEmpty) return null;
    final parts = <String>[];
    final cited = <int>{};
    final cleanBy = <String, List<int>>{};
    for (final s in others) {
      if (_clean(o, s)) {
        cleanBy.putIfAbsent(_quests(_cleanWith(o, s)), () => []).add(s);
        cited.addAll(_cleanWith(o, s));
      }
    }
    cleanBy
        .forEach((quests, seats) => parts.add('${_ns(seats)}$quests出任務沒有失敗牌'));
    final opposedBy = <String, List<int>>{};
    for (final s in others) {
      final opposed = _opposedFailures(o, s);
      if (opposed.isNotEmpty && !_clean(o, s) && _failedWith(o, s).isEmpty) {
        opposedBy.putIfAbsent(_quests(opposed), () => []).add(s);
        cited.addAll(opposed);
      }
    }
    opposedBy.forEach(
        (quests, seats) => parts.add('${_ns(seats)}當時反對了$quests那支出失敗牌的隊'));
    final fresh = [
      for (final s in others)
        if (!_hasRecord(o, s) && _opposedFailures(o, s).isEmpty) s
    ];
    if (fresh.isNotEmpty) parts.add('${_ns(fresh)}還沒出過任務，我想看看結果');
    final tainted = [
      for (final s in others)
        if (_failedWith(o, s).isNotEmpty) s
    ];
    if (tainted.length == 1) {
      parts.add('${_ns(tainted)}雖然待過出失敗牌的隊，那隊不只他一個，我想再確認一次');
    } else if (tainted.isNotEmpty) {
      parts.add('${_ns(tainted)}都待過出失敗牌的隊，但不會每個人都有問題，我想再分一次');
    }
    final dropped = [
      for (final s in _previousTeam(o))
        if (!o.team.contains(s) &&
            s != me &&
            !allies.contains(s) &&
            _failedWith(o, s).isNotEmpty)
          s
    ];
    if (dropped.isNotEmpty) {
      final quests = {for (final s in dropped) ..._failedWith(o, s)}.toList()
        ..sort();
      final alsoMe =
          o.team.contains(me) && _failedWith(o, me).any(quests.contains);
      parts.add('${_ns(dropped)}在${_quests(quests)}出失敗牌的隊上，這次先不帶'
          '${alsoMe ? '（我也在那隊，但我那張是成功）' : ''}');
      cited.addAll(quests);
    }
    if (parts.isEmpty) return null;
    final head = o.team.contains(me)
        ? _pick([
            '我帶自己和${_ns(others)}',
            '這次我和${_ns(others)}去',
            '我自己加上${_ns(others)}',
            '我跟${_ns(others)}一起出任務',
          ])
        : _pick([
            '我選${_ns(others)}',
            '這次我派${_ns(others)}',
            '我排的是${_ns(others)}',
            '這次讓${_ns(others)}出任務',
          ]);
    return _Point('leader', '$head：${parts.take(3).join('；')}。',
        intent: 'explainTeam', stance: true, weight: 4, quests: cited.toList());
  }

  /// Everything this bot could say right now, best first is decided later.
  List<_Point> _points(BotObservation o, bool approve, Set<int> allies,
      [List<double>? belief]) {
    final me = o.seat, team = o.team;
    // A good player does not speak against someone he is all but sure is
    // good (Merlin knows; the cards can clear anyone).
    bool mine(int s) =>
        s == me ||
        allies.contains(s) ||
        (!o.evil && belief != null && belief[s] < BotVoice.clearedBelow);
    final others = [
      for (final s in team)
        if (s != me) s
    ];
    final points = <_Point>[];
    if (o.history.isEmpty) return points;
    if (me == o.leader) {
      if (approve) {
        if (_leaderPoint(o, allies) case final point?) points.add(point);
      }
    } else if (approve) {
      final tainted = [
        for (final s in others)
          if (_failedWith(o, s).isNotEmpty) s
      ];
      final dropped = [
        for (final s in _previousTeam(o))
          if (!team.contains(s) && !mine(s) && _failedWith(o, s).isNotEmpty) s
      ];
      if (dropped.isNotEmpty && tainted.isEmpty) {
        final quests = {for (final s in dropped) ..._failedWith(o, s)}.toList()
          ..sort();
        final him = dropped.length > 1 ? '他們' : '他';
        points.add(_Point(
            'dropped/${dropped.join(',')}',
            _say('dropped', [
              '這次把${_ns(dropped)}換掉了，${_quests(quests)}出失敗牌時$him在隊上；現在這幾位我沒有具體的反對理由，可以過。',
              '${_ns(dropped)}待過${_quests(quests)}出失敗牌的隊，這次沒帶$him，我比較放心，這隊我贊成。',
              '少了${_ns(dropped)}我就能接受，${_quests(quests)}那張失敗牌還沒算清楚。這隊我支持。',
              '${_quests(quests)}出失敗牌時${_ns(dropped)}在隊上，這次名單沒有$him，這隊我願意讓它過。',
            ], {
              'who': _ns(dropped),
              'quests': _quests(quests),
              'him': him
            }),
            intent: 'supportTeam',
            stance: true,
            brief: _pick([
              '換掉${_ns(dropped)}之後我也能接受，贊成。',
              '少了${_ns(dropped)}，我也贊成。',
              '沒有${_ns(dropped)}，這隊我也可以過。',
              '同意，換掉${_ns(dropped)}我就放心了。',
            ]),
            weight: 3,
            quests: quests));
      }
      // clean quests to point to; a quest that failed before a Lancelot
      // switch counts neither way, so it is not a "clean record"
      final recorded = [
        for (final s in others)
          if (_cleanWith(o, s).isNotEmpty) s
      ];
      final fresh = [
        for (final s in others)
          if (!_hasRecord(o, s)) s
      ];
      if (tainted.isEmpty && recorded.isNotEmpty) {
        final lists = {for (final s in recorded) _quests(_cleanWith(o, s))};
        final when = lists.length == 1 ? lists.single : '之前';
        final who = _ns(recorded), them = _ns(fresh);
        final fill = {'who': who, 'when': when, 'fresh': them};
        final text = fresh.isEmpty
            ? _say(
                'clean',
                [
                  for (final tail in [
                    '這隊我可以接受。',
                    '我沒有理由擋，贊成。',
                    '這組我願意再給一次。',
                    '這隊我贊成。',
                  ])
                    '$who$when出任務沒有失敗牌，$tail'
                ],
                fill)
            : _say(
                'cleanFresh',
                [
                  '$who$when出任務沒有失敗牌，$them還沒出過任務，剛好看看，這隊我贊成。',
                  '$who$when出任務沒有失敗牌，$them雖然還沒出過任務，一起去剛好能對結果，我支持。',
                  '$who$when都沒出過事，$them還沒有紀錄，這次一起去，我投贊成。',
                  '$them還沒出過任務，不過$who$when出任務沒有失敗牌，這隊我可以接受。',
                ],
                fill);
        points.add(_Point('clean', text,
            intent: 'supportTeam',
            stance: true,
            brief: _pick([
              '這幾位的紀錄我也對過，沒有反對的理由，贊成。',
              '名單上的紀錄都乾淨，我也支持。',
              '我看這隊的人也都沒出過事，可以過。',
              '同意，名單上沒有出過失敗牌的人。',
            ]),
            weight: 2.2,
            quests: {for (final s in recorded) ..._cleanWith(o, s)}.toList()));
      }
      if (tainted.isNotEmpty && o.rejections < 4) {
        final t = tainted.first;
        points.add(_Point(
            'risk/$t',
            _say('risk', [
              '${_n(t)}待過${_quests(_failedWith(o, t))}出失敗牌的隊，這點我沒忘；但那隊不只他一個，這次我願意再看一次。',
              '我知道${_n(t)}在${_quests(_failedWith(o, t))}出失敗牌的隊上，不過光憑這點還定不了他，這隊我先過。',
              '${_quests(_failedWith(o, t))}出失敗牌時${_n(t)}在隊上，這我記得；可是同隊還有別人，這次我先讓它過。',
              '${_quests(_failedWith(o, t))}出失敗牌那隊有${_n(t)}，但不一定是他出的，這隊我贊成，回來再看。',
            ], {
              'who': _n(t),
              'quests': _quests(_failedWith(o, t))
            }),
            intent: 'supportTeam',
            target: t,
            stance: true,
            weight: 2,
            quests: _failedWith(o, t)));
      }
    } else {
      // a failure the Lady was said to account for is no longer open
      final ladyEvil = {
        for (final s in o.statements)
          if (s.generation == o.generation &&
              s.intent == 'interpretLady' &&
              s.claimedEvil == true &&
              s.target != null)
            s.target!
      };
      List<int> open(int s) => [
            for (final q in _failedWith(o, s))
              if (o.history[q - 1].team
                      .where((p) => p != s && ladyEvil.contains(p))
                      .length <
                  o.history[q - 1].fails)
                q
          ];
      final tainted = [
        for (final s in others)
          if (!mine(s) && open(s).isNotEmpty) s
      ];
      if (tainted.isNotEmpty) {
        final t = tainted.first;
        final quests = open(t);
        final shared = quests.where((q) => o.history[q - 1].team.contains(me));
        points.add(_Point(
            'member/$t',
            shared.isNotEmpty
                ? _pick([
                    team.contains(me)
                        ? '這隊有${_n(t)}。${_quests(shared.toList())}我跟他一起出任務就出了失敗牌，我不想再跟他一隊。'
                        : '這隊有${_n(t)}。${_quests(shared.toList())}我跟他一起出任務就出了失敗牌，我不放心再讓他上。',
                    '${_quests(shared.toList())}我和${_n(t)}同隊，結果有失敗牌，這次名單上又有他，我反對。',
                    '${_quests(shared.toList())}我和${_n(t)}同隊出了失敗牌，我出的是成功，這次又有他，我反對。',
                    '我很清楚${_quests(shared.toList())}那張失敗牌不是我的，同隊的${_n(t)}又上來了，這隊我不跟。',
                  ])
                : _say('member', [
                    '這隊有${_n(t)}，${_quests(quests)}出失敗牌時他在隊上，弄清楚之前我不想再帶他。',
                    '${_n(t)}待過${_quests(quests)}出失敗牌的隊，現在又上隊，我過不去，這票反對。',
                    '我卡在${_n(t)}：${_quests(quests)}那張失敗牌還沒人交代，這隊我不跟。',
                    '${_quests(quests)}那張失敗牌出現時${_n(t)}在隊上，事情沒弄清楚，這隊我反對。',
                  ], {
                    'who': _n(t),
                    'quests': _quests(quests)
                  }),
            intent: 'opposeTeam',
            target: t,
            position: DiscussionPosition.suspect,
            stance: true,
            brief: _pick([
              '我也卡在${_n(t)}，這票反對。',
              '有${_n(t)}在，我一樣不跟。',
              '${_n(t)}還在隊上，我也反對。',
              '我也是因為${_n(t)}，這隊不過。',
            ]),
            weight: 3.2,
            quests: quests));
      }
      for (var q = o.history.length - 1; q >= 0; q--) {
        final past = o.history[q];
        if (past.fails == 0 || past.excaliburTarget != null) continue;
        final overlap = [
          for (final s in team)
            if (past.team.contains(s)) s
        ];
        if (overlap.length >= 2 && !overlap.every(mine)) {
          // a bot on that team says "我", never its own seat number
          final rest = overlap.where((s) => s != me).toList();
          final who = overlap.contains(me) ? '我和${_ns(rest)}' : _ns(overlap);
          points.add(_Point(
              'overlap/${q + 1}',
              _say('overlap', [
                '這隊跟第${q + 1}次出失敗牌的那隊重複了$who，我不想原班人馬再試一次。',
                '$who第${q + 1}次就一起出過任務，結果有失敗牌，這次又放在一起，我反對。',
                '第${q + 1}次出失敗牌的隊裡有$who，這次又湊在一起，我不贊成。',
                '$who又同隊了，第${q + 1}次就是這樣出了失敗牌，這隊我反對。',
              ], {
                'who': who,
                'quests': '第${q + 1}次'
              }),
              intent: 'opposeTeam',
              stance: true,
              brief: _pick([
                '原班人馬再試一次，我也不贊成。',
                '同一批人再出一次，我也不放心。',
                '一樣的組合再來一次，我也反對。',
                '那組人重來，我也不跟。',
              ]),
              weight: 3,
              quests: [q + 1]));
          break;
        }
      }
      final leftOut = [
        for (var s = 0; s < o.count; s++)
          if (!team.contains(s) && _clean(o, s)) s
      ];
      final unproven = [
        for (final s in others)
          if (!_hasRecord(o, s)) s
      ];
      if (leftOut.isNotEmpty && unproven.isNotEmpty) {
        final self = leftOut.contains(me);
        final named = self ? [me] : leftOut.take(2).toList();
        final who = self ? '我' : _ns(named);
        // every quest any of them went on cleanly, not just the first one's
        final quests = _quests(
            ({for (final s in named) ..._cleanWith(o, s)}.toList()..sort()));
        points.add(_Point(
            'leftOut',
            _say('leftOut', [
              '$who$quests出任務沒有失敗牌，這次卻沒被帶上，反而帶了還沒出過任務的${_ns(unproven)}，我想不通，反對。',
              self
                  ? '我有成功紀錄卻沒被帶，改帶沒出過任務的${_ns(unproven)}？這個換法我不接受。'
                  : '有成功紀錄的$who沒帶，改帶沒出過任務的${_ns(unproven)}？這個換法我不接受。',
              '$who$quests出任務都沒出事卻沒上隊，換成還沒有紀錄的${_ns(unproven)}，這隊我反對。',
              '放著有成功紀錄的$who不帶，帶沒出過任務的${_ns(unproven)}，這個安排我不接受。',
            ], {
              'who': who,
              'quests': quests,
              'fresh': _ns(unproven)
            }),
            intent: 'opposeTeam',
            questionTo: o.leader == me ? null : o.leader,
            stance: true,
            brief: self
                ? _pick([
                    '我也有成功紀錄卻沒被帶，一樣反對。',
                    '我出過成功的任務也沒被帶，這隊我也不支持。',
                    '我也是有成功紀錄還被留在外面，反對。',
                    '我也沒被帶，這換法我一樣不接受。',
                  ])
                : _pick([
                    '這個換法我也看不懂，反對。',
                    '我也覺得換得很怪，這隊不支持。',
                    '這樣換人我也不同意，反對。',
                    '我也看不懂這個換法，這隊不過。',
                  ]),
            weight: 2.6,
            quests: _cleanWith(o, self ? me : leftOut.first)));
      }
      if (!team.contains(me) && tainted.isEmpty) {
        points.add(_Point(
            'outside',
            _say('outside', [
              '我不在這隊上，裡面的人我一個都沒辦法保證，想換一組。',
              '這隊沒有我，我只能確定自己，所以這票我投反對。',
              '名單上沒有我能確定的人，我寧可再組一次。',
              '這隊沒有一個我能掛保證的人，我想換換看。',
              '我能確定的只有自己，這隊又沒有我，先反對。',
            ]),
            intent: 'opposeTeam',
            stance: true,
            weight: 1));
      }
    }

    // Past votes that turned out right or wrong, the speaker's own first.
    for (var q = 0; q < o.history.length; q++) {
      final past = o.history[q];
      final proposal =
          o.proposals.where((p) => p.quest == q + 1 && p.approved).lastOrNull;
      if (proposal == null ||
          proposal.attempt >= 5 ||
          past.fails == 0 ||
          past.excaliburTarget != null ||
          past.team.contains(me)) {
        continue;
      }
      if (!proposal.votes[me]) {
        points.add(_Point(
            'vindicated/${q + 1}',
            _say('vindicated', [
              '第${q + 1}次那隊我投了反對，結果真的出了失敗牌。',
              '我當時就不贊成第${q + 1}次那隊，後來果然有失敗牌。',
              '第${q + 1}次那隊我沒贊成，後來確實出了失敗牌。',
              '回頭看第${q + 1}次，我投反對的那隊真的有失敗牌。',
            ], {
              'quests': '第${q + 1}次'
            }),
            intent: 'explainVote',
            once: true,
            weight: 2.4,
            quests: [q + 1]));
      } else if (proposal.votes.contains(false)) {
        points.add(_Point(
            'mistaken/${q + 1}',
            _say('mistaken', [
              '第${q + 1}次那隊我投了贊成，結果有失敗牌，那一票我看走眼了。',
              '先認個錯：第${q + 1}次我讓那隊過了，後來出了失敗牌，我得重新看那幾個人。',
              '第${q + 1}次那隊是我讓它過的，結果有失敗牌，我承認看錯了。',
              '第${q + 1}次我投贊成，後來出了失敗牌，那隊的人我要重新想。',
            ], {
              'quests': '第${q + 1}次'
            }),
            intent: 'explainVote',
            once: true,
            weight: 2.4,
            quests: [q + 1]));
      }
    }
    // The last quest came back clean although a few voted against it.
    final last = o.history.length;
    final lastProposal =
        o.proposals.where((p) => p.quest == last && p.approved).lastOrNull;
    if (lastProposal != null &&
        lastProposal.attempt < 5 &&
        o.history.last.fails == 0 &&
        lastProposal.votes[me]) {
      final against = [
        for (var s = 0; s < o.count; s++)
          if (!lastProposal.votes[s]) s
      ];
      final asked = o.statements.any(
          (s) => s.generation == o.generation && s.topic == 'doubted/$last');
      if (against.isNotEmpty &&
          against.length <= 2 &&
          !against.any(mine) &&
          !asked) {
        points.add(_Point(
            'doubted/$last',
            _say('doubted', [
              '第$last次那隊成功了，當時只有${_ns(against)}投反對。${_n(against.first)}，你那時在擔心什麼？',
              '回頭看第$last次：隊伍沒問題，${_ns(against)}卻投了反對。${_n(against.first)}，可以說說當時的想法嗎？',
              '第$last次的隊沒有失敗牌，反對的只有${_ns(against)}。${_n(against.first)}，你當時看到了什麼？',
              '想問一下${_n(against.first)}：第$last次那隊成功了，當時投反對的只有${_ns(against)}，你那時在顧慮什麼？',
            ], {
              'who': _ns(against),
              'quests': '第$last次',
              'first': _n(against.first)
            }),
            intent: 'challengeVote',
            target: against.first,
            questionTo: against.first,
            once: true,
            weight: 2,
            quests: [last]));
      }
    }
    // Two players who have never split on a contested vote.
    final contested = [
      for (final p in o.proposals)
        if (p.attempt < 5 && p.votes.contains(true) && p.votes.contains(false))
          p
    ];
    // pairing two voters up is said at most twice a game at the table
    final paired = o.statements
        .where((s) =>
            s.generation == o.generation &&
            (s.topic?.startsWith('pair/') ?? false))
        .length;
    if (contested.length >= 3 && paired < 2) {
      pairs:
      for (var a = 0; a < o.count; a++) {
        for (var b = a + 1; b < o.count; b++) {
          if (mine(a) || mine(b)) continue;
          // someone at the table already pointed this pair out
          if (o.statements.any(
              (s) => s.generation == o.generation && s.topic == 'pair/$a/$b')) {
            continue;
          }
          final together = contested.every((p) => p.votes[a] == p.votes[b]);
          final minority = contested.any((p) => p.votes[a] != p.approved);
          if (together && minority) {
            points.add(_Point(
                'pair/$a/$b',
                _say('pair', [
                  '${_n(a)}和${_n(b)}到現在${contested.length}次有分歧的投票全都投得一樣，我會把這兩位放在一起看。',
                  '我對了一下票：${contested.length}次有人投反對的提案，${_n(a)}跟${_n(b)}沒有一次分開過。',
                  '${_n(a)}跟${_n(b)}在${contested.length}次有分歧的投票裡都同一邊，這兩位我會一起看。',
                  '有分歧的投票到現在${contested.length}次，${_n(a)}和${_n(b)}每次都投一樣，我記下來了。',
                ], {
                  'a': _n(a),
                  'b': _n(b),
                  'n': '${contested.length}'
                }),
                intent: 'challengeVote',
                target: a,
                once: true,
                weight: 2.1));
            break pairs;
          }
        }
      }
    }
    // A failed two-person quest leaves little room.
    if (o.expansions.lancelot == 0) {
      for (var q = 0; q < o.history.length; q++) {
        final past = o.history[q];
        if (past.team.length != 2 ||
            past.fails != 1 ||
            past.excaliburTarget != null) {
          continue;
        }
        if (past.team.contains(me)) {
          final partner = past.team.firstWhere((s) => s != me);
          if (allies.contains(partner)) continue;
          points.add(_Point(
              'duo/${q + 1}',
              _say('duo', [
                '第${q + 1}次只有我和${_n(partner)}出任務，失敗牌不是我出的，那就只能是他。',
                '第${q + 1}次就我跟${_n(partner)}兩個人，我出的是成功，剩下那張是誰的很清楚。',
                '第${q + 1}次的隊只有我和${_n(partner)}，我出成功，失敗牌只能是他的。',
                '我很確定第${q + 1}次我出的是成功，那次隊上只有${_n(partner)}跟我。',
              ], {
                'who': _n(partner),
                'quests': '第${q + 1}次'
              }),
              intent: 'accuse',
              target: partner,
              position: DiscussionPosition.suspect,
              once: true,
              weight: 4,
              ownCardQuest: q + 1,
              quests: [q + 1]));
        } else if (!past.team.any(mine)) {
          points.add(_Point(
              'duoSeen/${q + 1}',
              _say('duoSeen', [
                '第${q + 1}次只有${_ns(past.team)}兩個人出任務就有失敗牌，壞人至少有一個在裡面。',
                '${_ns(past.team)}兩個人的第${q + 1}次出了失敗牌，這兩位我不會同時放進隊裡。',
                '第${q + 1}次的兩人隊${_ns(past.team)}出了失敗牌，至少有一位是壞人。',
                '${_ns(past.team)}第${q + 1}次兩個人出任務就有失敗牌，我會把他們分開。',
              ], {
                'who': _ns(past.team),
                'quests': '第${q + 1}次'
              }),
              intent: 'quoteQuest',
              once: true,
              weight: 2.2,
              quests: [q + 1]));
        }
      }
    }
    points.addAll(_ladyPoints(o, approve, allies, belief));
    points.addAll(_claimPoints(o, approve, allies, belief));
    return points;
  }

  /// What to make of players who came out as Percival. One claimant is
  /// taken at his word as far as the team goes; with two, one of them is
  /// lying, and the cleaner record is believed.
  List<_Point> _claimPoints(
      BotObservation o, bool approve, Set<int> allies, List<double>? belief) {
    final me = o.seat, claims = _claims(o);
    final points = <_Point>[];
    if (claims.isEmpty || claims.values.any((c) => c.target == me)) {
      return points;
    }
    if (claims.length == 1) {
      final c = claims.values.single, m = c.target;
      if (m == null || allies.contains(m) && !allies.contains(c.speaker)) {
        return points;
      }
      final who = _n(c.speaker), key = 'claim/${c.speaker}/$m';
      // a good player who has cleared the one named (his own Lady check,
      // the cards) does not take up the claim against him
      final cleared =
          !o.evil && belief != null && belief[m] < BotVoice.clearedBelow;
      if (o.team.contains(m) && !approve && !cleared) {
        points.add(_Point(
            key,
            _say('claimOppose', [
              '$who跳派西維爾，說${_n(m)}是莫甘娜。分清楚之前，有${_n(m)}的隊我不跟。',
              '$who都跳身分指${_n(m)}了，這隊還帶${_n(m)}，我反對。',
              '${_n(m)}被$who說是莫甘娜，還沒分清楚，有他的隊我反對。',
              '$who點名${_n(m)}是莫甘娜，這隊又帶他，這票我不跟。',
            ], {
              'holder': who,
              'who': _n(m)
            }),
            intent: 'opposeTeam',
            target: m,
            position: DiscussionPosition.suspect,
            stance: true,
            brief: _pick([
              '$who點名的人還在隊上，我也先不跟。',
              '有${_n(m)}在，我也不跟。',
              '$who說的${_n(m)}還在隊上，我一樣反對。',
              '${_n(m)}的事沒分清楚前，我也先反對。',
            ]),
            weight: 4.2));
      } else if (!o.team.contains(m) && approve) {
        points.add(_Point(
            key,
            _say('claimApprove', [
              '$who點名的${_n(m)}不在這隊，我可以接受。',
              '${_n(m)}被$who點過名，這隊沒有他，我比較放心，贊成。',
              '這隊避開了$who懷疑的${_n(m)}，可以試試。',
              '這隊沒帶被$who點名的${_n(m)}，我贊成。',
            ], {
              'holder': who,
              'who': _n(m)
            }),
            intent: 'supportTeam',
            stance: true,
            brief: _pick([
              '沒有${_n(m)}，我也可以。',
              '這隊沒有${_n(m)}，我也贊成。',
              '避開${_n(m)}就好，我也過。',
              '${_n(m)}不在，我也接受。',
            ]),
            weight: 2.6));
      }
      return points;
    }
    // Two claimants (any more are ignored). Taking a side is said a few
    // times a game at the table, not by everyone in turn.
    final sided = o.statements
        .where((s) =>
            s.generation == o.generation &&
            (s.topic?.startsWith('claims/') ?? false))
        .length;
    if (sided >= 3) return points;
    final [a, b] = (claims.keys.toList()..sort()).take(2).toList();
    int dirt(int s) =>
        _failedWith(o, s).length * 2 + _backedFailures(o, s).length;
    // An evil player backs the ally. Everyone else goes by how far they
    // doubt each of the two, which for Merlin is what he sees, and puts it
    // as the record when the record says the same.
    final backsAlly = allies.contains(a) != allies.contains(b);
    final gap =
        belief == null ? (dirt(b) - dirt(a)) * .2 : belief[b] - belief[a];
    final int? believed = backsAlly
        ? (allies.contains(a) ? a : b)
        : gap.abs() < .1
            ? null
            : (gap > 0 ? a : b);
    final both = _pick([
      '${_n(a)}和${_n(b)}都說自己是派西維爾，一定有一個在說謊。',
      '有兩個派西維爾，${_n(a)}跟${_n(b)}，其中一個是假的。',
      '${_n(a)}和${_n(b)}都跳了派西維爾，真的只有一個。',
      '兩位都說是派西維爾，${_n(a)}和${_n(b)}裡有一位在騙人。',
    ]);
    // a side once taken is kept unless the doubt has clearly turned
    int? before;
    for (final s in o.statements) {
      final topic = s.topic;
      if (s.speaker == me &&
          s.generation == o.generation &&
          topic != null &&
          topic.startsWith('claims/$a/$b/')) {
        before = int.tryParse(topic.split('/').last);
      }
    }
    if (before != null) {
      if (believed == null ||
          believed == before ||
          gap.abs() < difficulty.steadfast) {
        return points;
      }
      final liar = believed == a ? b : a, who = _n(believed);
      points.add(_Point(
          'claims/$a/$b/$believed',
          _pick([
            '我之前比較信${_n(before)}，但後面的投票和任務讓我改看法，現在我比較信$who。',
            '${_n(before)}那邊我之前比較信，不過看了後面的紀錄，我改信$who了。',
            '我要改口：原本信${_n(before)}，現在看下來改信$who。',
            '後面的任務讓我重新想過，我從信${_n(before)}改成信$who。',
          ]),
          intent: 'weighClaims',
          target: liar,
          position: DiscussionPosition.suspect,
          once: true,
          brief: _pick([
            '兩個派西維爾裡，我也改信$who了。',
            '我也一樣，改信$who。',
            '看完後面的紀錄，我也改信$who。',
            '我跟著改了，現在也信$who。',
          ]),
          weight: 4.4));
      return points;
    }
    if (believed == null) {
      points.add(_Point(
          'claims/$a/$b',
          '$both${_pick([
                '兩邊我都還分不出來，先看這次怎麼投。',
                '我還看不出誰真誰假，先看這次的票。',
                '現在要我選邊太早，先看大家怎麼投。',
                '我暫時兩邊都不信，看這輪的投票再說。',
              ])}',
          intent: 'weighClaims',
          once: true,
          weight: 3.4));
    } else {
      final liar = believed == a ? b : a, who = _n(believed);
      final cleaner = dirt(believed) < dirt(liar);
      points.add(_Point(
          'claims/$a/$b/$believed',
          both +
              (cleaner
                  ? _pick([
                      '$who的紀錄比較乾淨，我先信$who。',
                      '比一下紀錄，$who比較乾淨，我選擇信$who。',
                      '$who的出任務紀錄比較好，我先相信$who。',
                      '從紀錄看，$who比較可信，我先信$who。',
                    ])
                  : _pick([
                      '照兩個人前面的投票和說法，我比較信$who。',
                      '看前面的投票和發言，我傾向相信$who。',
                      '從兩人前面的說法來看，我比較信$who。',
                      '我對了他們前面的票和話，比較信$who。',
                    ])),
          intent: 'weighClaims',
          target: liar,
          position: DiscussionPosition.suspect,
          once: true,
          brief: _pick([
            '兩個派西維爾裡，我也比較信$who。',
            '我也信$who。',
            '兩個人裡我也信$who。',
            '我也覺得該信$who。',
          ]),
          weight: 4.4));
    }
    return points;
  }

  /// What the Lady of the Lake was said to show, as announced at the table.
  /// The holder may be lying, so it is quoted as their word, not as fact.
  List<_Point> _ladyPoints(BotObservation o, bool approve, Set<int> allies,
      [List<double>? belief]) {
    final me = o.seat;
    final points = <_Point>[];
    final claims = [
      for (final s in o.statements)
        if (s.generation == o.generation &&
            s.intent == 'interpretLady' &&
            s.claimedEvil != null &&
            s.target != null &&
            s.speaker != me)
          s
    ];
    for (final c in claims) {
      final t = c.target!, holder = _n(c.speaker), key = 'lady/${c.quest}/$t';
      if (t == me) {
        if (c.claimedEvil!) {
          points.add(_Point(
              key,
              _say('ladyMe', [
                '$holder說查到我是邪惡，這我不認。要嘛他看錯，要嘛他在說謊，請對照我的出牌紀錄。',
                '$holder的女神結果說我是壞人？我不接受。他自己是什麼陣營，大家也該想一想。',
                '我不是邪惡，$holder的女神結果我不接受，請大家看我的出牌紀錄。',
                '$holder說查到我是壞人，這跟事實不符，要嘛他看錯，要嘛他自己有問題。',
              ], {
                'holder': holder
              }),
              intent: 'defendSelf',
              target: c.speaker,
              position: DiscussionPosition.suspect,
              once: true,
              weight: 5));
        }
        continue;
      }
      // an evil player never repeats a check that exposes an ally
      if (allies.contains(t) && c.claimedEvil!) continue;
      // a good player who has cleared the one named does not repeat the
      // accusation against him (the holder is lying, or a Lancelot moved)
      if (c.claimedEvil! &&
          !o.evil &&
          belief != null &&
          belief[t] < BotVoice.clearedBelow) {
        continue;
      }
      final onTeam = o.team.contains(t);
      if (c.claimedEvil! && onTeam && !approve) {
        points.add(_Point(
            key,
            _say('ladyOppose', [
              '$holder用湖中女神查到${_n(t)}是邪惡，這隊有${_n(t)}，我不跟。',
              '${_n(t)}被$holder查出是邪惡陣營，還放在隊上，我反對。',
              '$holder說女神查到${_n(t)}是邪惡，這隊有他，我不跟。',
              '$holder的女神說${_n(t)}是邪惡，這隊又帶他，這票反對。',
            ], {
              'holder': holder,
              'who': _n(t)
            }),
            intent: 'opposeTeam',
            target: t,
            position: DiscussionPosition.suspect,
            stance: true,
            brief: _pick([
              '女神的結果我也看到了，有${_n(t)}就不行。',
              '${_n(t)}被查出邪惡還在隊上，我也反對。',
              '有${_n(t)}在，我一樣不跟。',
              '我也照女神的結果，有${_n(t)}不行。',
            ]),
            weight: 4.5));
      } else if (c.claimedEvil! && !onTeam && approve) {
        points.add(_Point(
            key,
            _say('ladyApprove', [
              '$holder查出${_n(t)}是邪惡，這隊沒有他，我可以接受。',
              '${_n(t)}被$holder的女神查成邪惡，這隊沒放他，我贊成。',
              '$holder說女神查到${_n(t)}是邪惡，這隊剛好沒有他，可以走。',
              '這隊沒放$holder查出邪惡的${_n(t)}，我贊成。',
            ], {
              'holder': holder,
              'who': _n(t)
            }),
            intent: 'supportTeam',
            stance: true,
            brief: _pick([
              '沒有${_n(t)}，我也可以接受。',
              '${_n(t)}不在，我也贊成。',
              '這隊沒有${_n(t)}，我也過。',
              '避開${_n(t)}就好，我也接受。',
            ]),
            weight: 3));
      } else if (!c.claimedEvil! && onTeam && approve) {
        points.add(_Point(
            key,
            _say('ladyGood', [
              '$holder說查過${_n(t)}是正義，雖然只能信他的說法，但這隊我比較放心，贊成。',
              '${_n(t)}有$holder的女神背書，雖然要信$holder才算數，這隊我先接受。',
              '照$holder的查驗，${_n(t)}是正義，有他在這隊我安心一點，贊成。',
              '$holder查到${_n(t)}是正義，只要$holder說的是真話，這隊就比較安心，我贊成。',
            ], {
              'holder': holder,
              'who': _n(t)
            }),
            intent: 'supportTeam',
            stance: true,
            weight: 2.4));
      }
    }
    return points;
  }

  /// A remark grounded in the record, or null when nothing specific is left
  /// to say (the caller then falls back on the line catalogue).
  /// [belief] is how far this seat doubts each player, for the few lines
  /// that take a side between two players.
  DiscussionStatement? evidence(BotObservation o, bool approve, Set<int> allies,
      [List<double>? belief]) {
    if (o.phase != GamePhase.discussion || o.history.isEmpty) return null;
    if (_topicsGeneration != o.generation) {
      _topicsGeneration = o.generation;
      _topics.clear();
    }
    // a one-off remark is made once a game; anything else twice a quest
    String tally(_Point p) => p.once ? p.key : '${o.quest}/${p.key}';
    final round = [
      for (final (index, s) in o.statements.indexed)
        if (s.quest == o.quest &&
            s.attempt == o.proposalId.attempt &&
            s.speaker != o.seat &&
            s.topic != null)
          (index, s)
    ];
    final scored = <(_Point, double, int?)>[];
    for (final point in _points(o, approve, allies, belief)) {
      if ((_topics[tally(point)] ?? 0) >= (point.once ? 1 : 2)) continue;
      final same = [
        for (final (index, s) in round)
          if (s.topic == point.key) index
      ];
      var weight = point.weight + random.nextDouble() * 1.6;
      int? agreeWith;
      if (same.isNotEmpty) {
        if (!point.agreeable || same.length > 1) continue;
        agreeWith = same.single;
        weight -= style == BotStyle.follower ? 0 : 1.2;
      }
      final record = const ['explainVote', 'challengeVote', 'quoteQuest']
          .contains(point.intent);
      if (style == BotStyle.logical && record) weight += .8;
      // never call someone out and wave the team they are on through
      if (approve &&
          point.position == DiscussionPosition.suspect &&
          o.team.contains(point.target)) {
        continue;
      }
      if (style == BotStyle.cautious && point.key.startsWith('outside')) {
        weight += .6;
      }
      if (style == BotStyle.aggressive && point.position != null) weight += .6;
      scored.add((point, weight, agreeWith));
    }
    if (scored.isEmpty) return null;
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    final (point, _, agreeWith) = scored.first;
    _topics.update(tally(point), (n) => n + 1, ifAbsent: () => 1);
    final agree = agreeWith == null
        ? null
        : _pick(_own(
            [
              '我跟${_n(o.statements[agreeWith].speaker)}想的一樣。',
              '${_n(o.statements[agreeWith].speaker)}說的我同意。',
              '${_n(o.statements[agreeWith].speaker)}講的就是我想說的。',
            ],
            persona?.agree,
            {'who': _n(o.statements[agreeWith].speaker)}));
    return DiscussionStatement(
        speaker: o.seat,
        quest: o.quest,
        generation: o.generation,
        attempt: o.proposalId.attempt,
        text: agree != null
            ? '$agree${point.brief}'
            : '${point.text}${point.stance ? '' : _stance(approve)}',
        team: o.team,
        supportsTeam: approve,
        switched: o.switched,
        intent: point.intent,
        topic: point.key,
        target: point.target,
        position: point.position,
        // agreeing with someone's question is not asking it again
        questionTo: agreeWith == null ? point.questionTo : null,
        replyTo: agreeWith,
        certainty: point.ownCardQuest == null
            ? DiscussionCertainty.tentative
            : DiscussionCertainty.certain,
        claimedOriginalSuccess: point.ownCardQuest == null ? null : true,
        originalCardQuest: point.ownCardQuest,
        evidenceIds: [
          for (final q in point.quests)
            BotEvidenceId(o.generation, BotEvidenceKind.quest, 'q$q').id,
          if (agreeWith != null)
            BotEvidenceId(
                    o.generation, BotEvidenceKind.statement, 's$agreeWith')
                .id,
        ]);
  }

  /// What to answer when asked directly: the most specific thing this bot
  /// can say about the question, or about the team on the table.
  /// The flag says whether the text already states the vote.
  (String, bool)? answer(BotObservation o, bool approve, Set<int> allies,
      DiscussionStatement question) {
    final me = o.seat;
    // "Why did you vote against the quest that went fine?"
    if (question.topic?.startsWith('doubted/') ?? false) {
      final q = int.parse(question.topic!.split('/')[1]);
      final team = o.history[q - 1].team;
      if (team.contains(me)) {
        final others = team.where((s) => s != me).toList();
        return (
          _pick([
            '那隊雖然有我，但${_ns(others)}我當時還沒把握，所以投了反對。結果沒問題，算我多慮。',
            '那次我在隊上，可是對${_ns(others)}還沒把握，就投了反對。現在看是我想太多。',
            '我雖然在那隊，但${_ns(others)}我那時不確定，所以反對。結果是好的，我收回疑慮。',
            '那隊有我，${_ns(others)}我當時還看不清楚，才投反對。事後看沒問題，是我多慮了。',
          ]),
          false
        );
      }
      return (
        _pick([
          '第$q次我不在隊上，${_ns(team)}我當時一個都沒辦法確定，所以沒跟。結果是好的，這幾位我會多信一點。',
          '那時候我對${_ns(team)}還沒有把握，不想第一時間就放行。現在看是我多慮了。',
          '第$q次的${_ns(team)}我那時都還不了解，所以投了反對。結果沒事，我會調整看法。',
          '我那時對${_ns(team)}還沒信心，才沒讓第$q次那隊過。現在看是我太保守。',
        ]),
        false
      );
    }
    final points = _points(o, approve, allies)
        .where((p) => p.stance && p.questionTo == null)
        .toList()
      ..sort((a, b) => b.weight.compareTo(a.weight));
    final best = points.firstOrNull;
    if (best == null) return null;
    final text = best.key == 'leader'
        ? best.text.replaceAll(_n(question.speaker), '你')
        : best.text;
    return (text, true);
  }
}
