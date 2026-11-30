import 'dart:math';
import '../game/game_model.dart';
import '../game/discussion_model.dart';
import '../lobby/room_model.dart';
import 'bot_difficulty.dart';
import 'bot_observation.dart';
import 'bot_strategy_plan.dart';
import 'bot_style.dart';
import 'bot_tuning.dart';
import 'bot_voice.dart';
import 'memory/player_model.dart';
import 'persona/persona_lines.dart';
import 'bot_vote_plan.dart';
import 'dialogue/bot_dialogue_planner.dart';

/// A deliberately modest, reproducible first opponent. All deductions come
/// from the supplied observation. Strategies may be wrong; moves remain legal.
class BotBrain {
  BotBrain(this.random,
      {Random? dialogueRandom,
      this.style = BotStyle.balanced,
      this.difficulty = BotDifficulty.normal,
      String? persona})
      : persona = PersonaLines.of(persona),
        dialogue = BotDialoguePlanner(dialogueRandom ?? Random(0),
            persona: PersonaLines.of(persona));
  final Random random;

  /// The regular's own wordings (only how things are said).
  final PersonaLines? persona;
  final BotStyle style;
  final BotDifficulty difficulty;

  /// How readily Merlin votes like a servant while no quest has failed
  /// (times his style's disguise; halved after the first failed quest).
  static const merlinCover = 6.0;

  /// Merlin votes like a servant for free when his vote will not decide
  /// the proposal: always while the chance that it decides is at most
  /// [merlinFreeVote], less and less up to [merlinPivotal], where he stops.
  /// That is for letting evil through once a quest has failed, where a
  /// wrong guess costs a quest. Cover that costs at most a proposal (a
  /// clean team turned down, evil let through before anything has failed)
  /// goes by the wider [merlinFreeCover]..[merlinPivotalCover].
  static const merlinFreeVote = .15;
  static const merlinPivotal = .4;
  static const merlinFreeCover = .25, merlinPivotalCover = .55;

  /// How much a leader holds back from proposing a team that was already
  /// turned down on this quest.
  static const repeatRejectedTeam = 2.0;

  /// For the Assassin: how much one call against an evil player Merlin can
  /// see adds to a player's Merlin score, and the most all calls may add.
  static const callWeight = .08, callCap = .25;

  /// How much a leader steers away from players the table seems to
  /// distrust, read from who turned down earlier teams on this quest.
  static const tableDoubtWeight = 1.0;

  /// Odds that a speaker is evil, multiplied for speaking up for a player
  /// this seat knows is evil, and for calling one it knows is good
  /// suspicious (a good player can be wrong about the latter).
  static const coveredKnownEvil = 4.0, framedKnownGood = 1.8;

  /// Up to this many rejections on a quest, a player votes against any
  /// team with someone he has accused on it (and as leader leaves him
  /// off); after that, getting a team out matters more.
  static const stickToAccusations = 2;

  /// Merlin turns down a team he knows is clean, when a servant would,
  /// only while at most this many proposals of the quest have been
  /// turned down.
  static const merlinSpareRejections = 2;

  /// How much of what Merlin sees shows in whom he names when he talks;
  /// the rest is what the public record says. Naming exactly the evil
  /// players, round after round, is what the Assassin looks for.
  static const merlinVoiceInsight = .1;

  /// How far a Lady result that agrees with the rest of the record (votes,
  /// quests) makes its holder look honest, and one that goes against it
  /// dishonest; at most [ladyCorroborationCap] either way, scaled by how
  /// far this level weighs claims.
  static const ladyCorroboration = .6, ladyCorroborationCap = .15;

  /// How readily evil plays Fail where too few of them sit on a quest that
  /// needs two Fails to fail it (the card would show, and sink nothing).
  static const lonelyFail = .25;

  /// Whether a Lady result from a seat all but surely good counts nearly as
  /// a fact (switched off only to measure it: BALANCE_LADYFACT=off).
  static bool trustLadyFromGood = true;

  /// How much more a good leader weighs the risk of a failing team when one
  /// more failed quest loses the game.
  static const lastChanceRisk = 4.0;

  /// How much more readily than his style alone Merlin, as leader, sends
  /// the team a servant would: early in the game, and on a quest that
  /// needs two Fails.
  static const merlinLeadCover = 5.0;
  static const merlinLeadCoverSafe = 3.0;

  /// From this many players on, Merlin's servant-style leads go on after a
  /// failed quest (see [chooseTeam]).
  static int merlinBigTable = 7;

  /// How often he turns down a clean team that a servant would let
  /// through: when his vote may decide it, and when it surely will not.
  static const merlinFalseAlarm = .3;
  static const merlinFreeFalseAlarm = .8;

  /// How often an evil player backs a team that should fail although an
  /// uninformed player in his seat would turn it down: from outside the
  /// team, by how many proposals of this quest were already voted down;
  /// from inside it; and when one more failed quest wins the game.
  static const evilPush = [.15, .15, .3, .5];
  static const evilPushOwnTeam = .5;
  static const evilPushDecisive = .85;

  /// How much an evil leader cares that his team looks safe to a player who
  /// knows nothing, next to how likely it is to fail.
  static const evilLeaderCover = .6;

  /// How often a lone evil player plays Success on the first quest, at
  /// tables of up to seven and at larger ones. Good players reckon with
  /// the same numbers when a first quest comes back clean.
  static const firstQuestCover = .7;
  static const firstQuestCoverLarge = .45;
  final BotDialoguePlanner dialogue;

  /// With [asServant], what this seat would think without its opening role
  /// knowledge: the view Merlin pretends to have.
  List<double> suspicion(BotObservation o, {bool asServant = false}) {
    final opening = <int, double>{o.seat: o.evil ? 1 : 0};
    final privateBeliefs = <int, double>{...opening};
    final seesEvil = !asServant &&
        (o.role == Role.merlin ||
            (o.role.isEvil &&
                o.role != Role.oberon &&
                o.role != Role.lancelotEvil));
    if (seesEvil) {
      for (final seat in o.visible) {
        // Evil players know which ally is Lancelot: after a switch he is
        // good and everyone else is still evil. Merlin cannot tell them
        // apart, so a switch leaves each of them in doubt.
        opening[seat] = o.lancelotSeat != null
            ? (seat == o.lancelotSeat && o.switched ? 0 : 1)
            : (o.switched && o.expansions.lancelot > 0 ? .65 : 1);
        // only what is certain is fixed; the rest is left to be worked out
        if (opening[seat] == 0 || opening[seat] == 1) {
          privateBeliefs[seat] = opening[seat]!;
        }
      }
    }
    if (o.role == Role.percival && !asServant) {
      // The pair contains one Merlin and one Morgana, never a Lancelot.
      for (final seat in o.visible) {
        opening[seat] = o.visible.length == 1 ? 0 : .5;
        if (o.visible.length == 1) privateBeliefs[seat] = 0;
      }
    }
    // (seat, were the Lancelots switched then, was the seat evil then)
    final stateFacts = <(int, bool, bool)>[];
    final facts = [...o.facts]..sort((a, b) => a.quest.compareTo(b.quest));
    for (final fact in facts) {
      final knownEvil = fact.evil ?? (fact.originalCard == false ? true : null);
      if (knownEvil == null) continue;
      final canBeLancelot =
          !(o.role == Role.percival && o.visible.contains(fact.target));
      final uncertain = o.expansions.lancelot > 0 &&
          fact.switched != o.switched &&
          canBeLancelot;
      final estimate =
          knownEvil ? (uncertain ? .65 : 1.0) : (uncertain ? .35 : 0.0);
      if (uncertain) {
        // True of the side the player was on then. Only a Lancelot has
        // changed since, which the deduction below takes into account.
        stateFacts.add((fact.target, fact.switched, knownEvil));
        // An old uncertain clue must not dilute a current definite clue.
        if (![0.0, 1.0].contains(privateBeliefs[fact.target])) {
          opening[fact.target] = estimate;
        }
        continue;
      }
      opening[fact.target] = estimate;
      privateBeliefs[fact.target] = estimate;
    }
    final unknown = o.count - opening.length;
    final remaining =
        Room.evilCount(o.count) - opening.values.fold(0.0, (a, b) => a + b);
    final prior = unknown == 0 ? 0.0 : (remaining / unknown).clamp(0.0, 1.0);
    final p = List.filled(o.count, prior);
    for (final entry in opening.entries) {
      p[entry.key] = entry.value;
    }
    for (var q = 0; q < o.history.length; q++) {
      final result = o.history[q];
      final switchedThen =
          o.loyalty.take(q + 1).where((v) => v == true).length.isOdd;
      final ageWeight = o.expansions.lancelot > 0 && switchedThen != o.switched
          ? _tune('switchAge', .4, o)
          : 1.0;
      // A public flip may have manufactured a Fail. Never attribute it as
      // proof of an evil player, including on successful two-Fail quests.
      var unexplained =
          max(0, result.fails - (result.excaliburTarget == null ? 0 : 1));
      if (o.ownCards[q + 1] == false && result.excaliburTarget != o.seat) {
        unexplained = max(0, unexplained - 1);
      }
      for (final seat in result.team) {
        if (seat == o.seat) continue;
        if (unexplained > 0) {
          p[seat] +=
              ageWeight * .18 * unexplained / max(1, result.team.length - 1);
        } else if (result.fails == 0 && result.excaliburTarget == null) {
          // Success is weak evidence: evil players may play Success.
          p[seat] -= ageWeight * .025;
        }
      }
    }
    // Establish card/deal constraints first. Applying this afterwards used to
    // erase 90% of an expert's response to discussion, making expert listeners
    // less responsive than novices. Public claims remain soft and cannot
    // override deductions that hold in every legal deal.
    if (o.expansions.lancelot > 0) {
      _deduceLancelot(o, p, privateBeliefs,
          informed: !asServant, stateFacts: stateFacts);
    } else {
      _deduce(o, p, privateBeliefs);
    }
    final certain = <int, double>{
      for (var s = 0; s < p.length; s++)
        if (p[s] == 0 || p[s] == 1) s: p[s],
    };
    // The votes come on top of what the cards allow. Folded in before the
    // deduction they were mostly washed out by it, and who backed the
    // teams that failed is the best public clue there is.
    _voteEvidence(o, p);
    // A claim is not a private fact. It is remembered for the whole game
    // (a novice only minds the latest) and trusted according to the
    // observer's own current view of its author; claims from before a
    // Lancelot switch are dropped.
    final credibility = List<double>.of(p);
    final claims = <String, DiscussionStatement>{};
    for (final claim in o.statements) {
      if (claim.claimedEvil != null && claim.quotedFrom == null) {
        claims['${claim.speaker}/${claim.target}/${claim.switched}'] = claim;
      }
    }
    for (final claim in claims.values) {
      if (claim.claimedEvil == null ||
          claim.target == null ||
          claim.speaker == o.seat ||
          (!difficulty.remembersClaims && claim.quest != o.quest) ||
          (claim.switched != null && claim.switched != o.switched)) {
        continue;
      }
      final trust = max(0.0, .5 - credibility[claim.speaker]) *
          difficulty.claimTrust *
          _ladyWeight(claim.speaker);
      p[claim.target!] += claim.claimedEvil! ? trust : -trust;
      // A result the record bears out speaks for the one who reported it
      // ("6號 turned down a clean team, and the Lady says he is evil").
      if (!difficulty.insight) continue;
      final agreement = (claim.claimedEvil! ? 1 : -1) *
          (credibility[claim.target!] - Room.evilCount(o.count) / o.count);
      p[claim.speaker] -=
          (agreement * _tune('ladyCorroboration', ladyCorroboration, o))
                  .clamp(-ladyCorroborationCap, ladyCorroborationCap) *
              difficulty.claimTrust;
    }
    // Who doubts or vouches for whom: weak, weighted by how far this seat
    // trusts the speaker. Framing a good player works on the gullible.
    final latestPositions = <String, DiscussionStatement>{};
    for (final statement in o.statements) {
      if (statement.position != null &&
          statement.quotedFrom == null &&
          statement.generation == o.generation &&
          (statement.switched == null || statement.switched == o.switched)) {
        latestPositions['${statement.speaker}/${statement.target}'] = statement;
      }
    }
    for (final statement in latestPositions.values) {
      final target = statement.target;
      if (statement.position == null ||
          target == null ||
          statement.speaker == o.seat ||
          target == statement.speaker ||
          statement.generation != o.generation) {
        continue;
      }
      final trust = max(0.0, .55 - credibility[statement.speaker]) *
          .2 *
          _callWeight(statement.speaker);
      p[target] +=
          statement.position == DiscussionPosition.suspect ? trust : -trust;
    }
    final publicVotes = <String, DiscussionStatement>{};
    for (final statement in o.statements) {
      if (statement.supportsTeam != null &&
          statement.quotedFrom == null &&
          (statement.switched == null || statement.switched == o.switched)) {
        publicVotes[
                '${statement.quest}/${statement.attempt}/${statement.speaker}'] =
            statement;
      }
    }
    for (final statement in publicVotes.values) {
      if (statement.supportsTeam == null || statement.speaker == o.seat) {
        continue;
      }
      // Public positions are weak behavioural evidence, never proof of a role.
      if (statement.supportsTeam! && statement.team.any((s) => p[s] >= .95)) {
        p[statement.speaker] += .025;
      }
    }
    final knows = o.role == Role.percival && !asServant && !o.evil;
    // An evil player knows who is who; a claim tells him nothing about
    // the others, only (as the Assassin) about Merlin.
    if (!knows && (!o.evil || asServant)) {
      _weighClaims(o, p, credibility, pretending: asServant);
    }
    if (!o.evil) {
      _coverEvidence(o, p, {...certain, ...privateBeliefs}, latestPositions);
    }
    for (final entry in {...certain, ...privateBeliefs}.entries) {
      p[entry.key] = entry.value;
    }
    // With Lancelot, quests from before a switch are left out (see
    // [_unexplained]); the number of evil players never changes.
    if (!o.evil) _reconcile(o, p);
    if (knows) _checkClaims(o, p);
    p[o.seat] = o.evil ? 1 : 0;
    // The good tell the truth about the Lady (a house rule the game holds
    // them to): a result announced by a seat this one is all but sure is
    // good, on the sides as they stand now, counts nearly as its own check.
    if (!asServant && !o.evil && trustLadyFromGood) {
      for (final claim in o.statements) {
        final target = claim.target, evil = claim.claimedEvil;
        if (evil == null ||
            target == null ||
            claim.quotedFrom != null ||
            claim.speaker == o.seat ||
            claim.generation != o.generation ||
            claim.switched != o.switched ||
            p[claim.speaker] > .2 ||
            p[target] == (evil ? 0 : 1)) {
          continue;
        }
        // as far as the speaker is surely good: all the way when certain
        final sure = 1 - p[claim.speaker];
        p[target] += sure * ((evil ? 1.0 : 0.0) - p[target]);
      }
    }
    // What the cards and this seat's own sight prove stands, whatever was
    // said: a claim (taken up by Percival above) never overturns a proof.
    for (final entry in {...certain, ...privateBeliefs}.entries) {
      p[entry.key] = entry.value;
    }
    p[o.seat] = o.evil ? 1 : 0;
    return [for (final value in p) value.clamp(0.0, 1.0)];
  }

  /// A balance number for this table (see [BotTuning]).
  static double _tune(String name, double fallback, BotObservation o) =>
      BotTuning.of(name, fallback, o.count,
          lancelot: o.expansions.lancelot > 0,
          lady: o.expansions.lady,
          excalibur: o.expansions.excalibur);

  /// How often a lone evil player plays Success on the first quest.
  static double _firstQuestCover(BotObservation o) => o.count <= 7
      ? _tune('firstQuestCover', firstQuestCover, o)
      : _tune('firstQuestCoverLarge', firstQuestCoverLarge, o);

  /// The latest "I am Percival" of every other player this game.
  Map<int, DiscussionStatement> _percivalClaims(BotObservation o) => {
        for (final s in o.statements)
          if (s.generation == o.generation &&
              s.claimsPercival &&
              s.quotedFrom == null &&
              s.speaker != o.seat &&
              (s.switched == null || s.switched == o.switched))
            s.speaker: s
      };

  /// What a player who is not Percival makes of such claims. One claimant
  /// is believed as far as his record allows, and the player he calls
  /// Morgana is doubted that much more. Two claimants cannot both be
  /// telling the truth: the one with the worse record is taken for the
  /// liar. And whoever is called Morgana knows the claimant is lying.
  void _weighClaims(BotObservation o, List<double> p, List<double> credibility,
      {required bool pretending}) {
    final claims = _percivalClaims(o);
    if (claims.isEmpty) return;
    final claimants = claims.keys.toList()
      ..sort((a, b) => credibility[a].compareTo(credibility[b]));
    final trust = difficulty.claimTrust * 2;
    for (final (rank, c) in claimants.indexed) {
      final named = claims[c]!.target;
      if (named == o.seat) {
        // Percival's two are Merlin and Morgana. A loyal servant named as
        // one of them has caught a liar; Merlin may have met a Percival
        // who mixed his two up, and he sees which it is anyway.
        if (o.role != Role.merlin) p[c] = max(p[c], pretending ? .7 : .95);
        continue;
      }
      if (rank > 0) {
        // the less credible of several claimants
        p[c] += .25 * trust;
        continue;
      }
      final belief = max(0.0, .65 - credibility[c]) *
          trust *
          (claimants.length > 1 ? .7 : 1) *
          _percivalWeight(c);
      if (named != null) p[named] += belief;
      if (claimants.length > 1) p[c] += .05;
    }
  }

  /// Brings every clue together under the hard facts. Votes, claims and
  /// words move each player separately; but when the cards leave, say,
  /// "one of these two is evil", what makes one of them look worse must
  /// make the other look better. Every group of evil players the Fail
  /// cards allow is weighed by how likely each member (and each one left
  /// out) looks, and each player ends at his share of the weight.
  void _reconcile(BotObservation o, List<double> p) {
    final n = o.count, evils = Room.evilCount(n);
    final quests = <(List<int>, int)>[];
    for (var q = 0; q < o.history.length; q++) {
      final fails = _unexplained(o, q);
      if (fails == null || fails == 0 || o.history[q].excaliburTarget != null) {
        continue;
      }
      quests.add((
        [
          for (final s in o.history[q].team)
            if (s != o.seat) s
        ],
        fails
      ));
    }
    double clip(double v) => v.clamp(.01, .99);
    final inEvil = List.filled(n, 0.0);
    var total = 0.0;
    final set = <int>[];
    void walk(int from) {
      if (set.length == evils) {
        for (final (team, fails) in quests) {
          if (team.where(set.contains).length < fails) return;
        }
        var w = 1.0;
        for (var s = 0; s < n; s++) {
          if (s == o.seat) continue;
          final certain = p[s] == 0 || p[s] == 1;
          final evil = set.contains(s);
          if (certain && (p[s] == 1) != evil) return;
          if (!certain) w *= evil ? clip(p[s]) : 1 - clip(p[s]);
        }
        total += w;
        for (final s in set) {
          inEvil[s] += w;
        }
        return;
      }
      for (var s = from; s <= n - (evils - set.length); s++) {
        if (s == o.seat) continue;
        set.add(s);
        walk(s + 1);
        set.removeLast();
      }
    }

    walk(0);
    if (total == 0) return; // the clues contradict: keep them as they are
    for (var s = 0; s < n; s++) {
      if (s == o.seat || p[s] == 0 || p[s] == 1) continue;
      p[s] = inEvil[s] / total;
    }
  }

  /// Someone who speaks up for a player this seat knows is evil, or calls
  /// one it knows is good suspicious, is likely covering for his own side.
  /// Only what this seat is certain of counts; the speaker's own certain
  /// side is left alone.
  void _coverEvidence(BotObservation o, List<double> p, Map<int, double> known,
      Map<String, DiscussionStatement> positions) {
    final odds = List.filled(o.count, 0.0);
    for (final s in positions.values) {
      final speaker = s.speaker, target = s.target;
      if (target == null ||
          speaker == o.seat ||
          speaker == target ||
          known.containsKey(speaker)) {
        continue;
      }
      final side = known[target];
      if (side == 1 && s.position == DiscussionPosition.defend) {
        odds[speaker] += log(coveredKnownEvil);
      } else if (side == 0 && s.position == DiscussionPosition.suspect) {
        odds[speaker] += log(framedKnownGood);
      }
    }
    for (var s = 0; s < o.count; s++) {
      if (odds[s] == 0 || p[s] <= 0 || p[s] >= 1) continue;
      final before = p[s].clamp(.02, .98);
      final after = before / (1 - before) * exp(odds[s]);
      p[s] = after / (1 + after);
    }
  }

  /// The real Percival knows every other claimant is lying, and who his
  /// two candidates are. A claimant outside the pair is plainly evil. One
  /// of the pair who calls Percival himself Morgana is Morgana, which makes
  /// the other one Merlin. One of the pair naming the other is most likely
  /// Merlin helping out; one naming a third player could be either.
  void _checkClaims(BotObservation o, List<double> p) {
    if (o.visible.length != 2) return;
    final [a, b] = o.visible;
    for (final claim in _percivalClaims(o).values) {
      final c = claim.speaker, named = claim.target;
      if (!o.visible.contains(c)) {
        p[c] = max(p[c], .9);
        continue;
      }
      final other = c == a ? b : a;
      if (named == o.seat) {
        p[c] = 1;
        p[other] = 0;
      } else if (named == other) {
        p[c] = max(0, p[c] - .3);
        p[other] = min(1, p[other] + .3);
      }
      // Naming someone else: Morgana lying, or Merlin bluffing. Whichever
      // of the two already looked worse stays the likelier Morgana.
    }
  }

  /// Fail cards on quest number [index] + 1 that this player cannot explain
  /// with a sword flip or their own card; null when the quest proves nothing
  /// now (the Lancelots have changed sides since).
  int? _unexplained(BotObservation o, int index, {bool anyState = false}) {
    final result = o.history[index];
    if (!anyState &&
        o.expansions.lancelot > 0 &&
        _switchedAt(o, index) != o.switched) {
      return null;
    }
    var fails = result.fails - (result.excaliburTarget == null ? 0 : 1);
    if (o.ownCards[index + 1] == false && result.excaliburTarget != o.seat) {
      fails--;
    }
    return max(0, fails);
  }

  /// Whether the Lancelots were on the other side during quest [index] + 1.
  bool _switchedAt(BotObservation o, int index) =>
      o.loyalty.take(index + 1).where((v) => v == true).length.isOdd;

  /// What the public votes say about each player, as odds. Evil players
  /// know where their allies sit and vote for those teams; good players do
  /// not. So, with the forced fifth proposal left out:
  /// - backing a team from outside it that was voted down is the plainest
  ///   tell: good players rarely do, the allies of someone on it often do;
  /// - backing a team from outside it that then failed points the same
  ///   way, and having turned that team down points strongly the other way,
  ///   the more so for a member who voted against his own team.
  /// Quests from before a Lancelot switch still count: everyone but the two
  /// Lancelots is on the side he was on then.
  ///
  /// The factors are well short of what all-computer games measure (there
  /// a player who backs a rejected team from outside is evil about nine
  /// times in ten), so that a human who votes more freely is not condemned
  /// for it.
  static const backedRejectedTeam = 3.0,
      joinedRejectedTeam = 2.2,
      opposedRejectedTeam = .75,
      opposedOwnRejectedTeam = .5,
      backedFailedTeam = 1.5,
      opposedFailedTeam = .4,
      opposedOwnFailedTeam = .2;

  void _voteEvidence(BotObservation o, List<double> p) {
    if (difficulty.voteEvidence == 0) return;
    // An evil player who reads votes at all reads them as the table does:
    // he needs to know who it doubts. The level's weight is for the good.
    final weight =
        o.evil ? 1.0 : difficulty.voteEvidence * _tune('voteEvidence', 1, o);
    final odds = List.filled(o.count, 0.0); // log odds of being evil
    for (final proposal in o.proposals) {
      if (proposal.attempt >= 5) continue;
      final q = proposal.quest - 1;
      double? factor(int s) {
        final on = proposal.team.contains(s), yes = proposal.votes[s];
        if (!proposal.approved) {
          if (yes) return on ? joinedRejectedTeam : backedRejectedTeam;
          return on ? opposedOwnRejectedTeam : opposedRejectedTeam;
        }
        if (q >= o.history.length ||
            o.history[q].excaliburTarget != null ||
            _unexplained(o, q, anyState: true)! == 0) {
          return null;
        }
        if (yes) {
          if (on) return null;
          // Backing a team (nearly) everyone backed says little: the
          // evidence grows with how many turned it down.
          final against = proposal.votes.where((v) => !v).length;
          final contested =
              ((against - 1) / (BotVoice.contestedBy(o.count) - 1))
                  .clamp(0.0, 1.0);
          if (contested == 0) return null;
          return pow(backedFailedTeam * _failedTeamVote(s, true), contested)
              .toDouble();
        }
        return on
            ? opposedOwnFailedTeam
            : opposedFailedTeam * _failedTeamVote(s, false);
      }

      for (var s = 0; s < o.count; s++) {
        if (s == o.seat || s == proposal.leader) continue;
        if (factor(s) case final f?) odds[s] += log(f);
      }
    }
    for (var s = 0; s < o.count; s++) {
      if (odds[s] == 0 || p[s] <= 0 || p[s] >= 1) continue;
      final before = p[s].clamp(.02, .98);
      final after = before / (1 - before) * exp(odds[s] * weight);
      p[s] = after / (1 + after);
    }
  }

  /// The logic every player does at the table: go through every way the evil
  /// seats could be dealt that fits what this player knows for certain and the
  /// Fail cards seen. A seat that is evil in all of them is evil; a seat that
  /// is evil in none is good; the others move towards how often they are.
  void _deduce(
      BotObservation o, List<double> p, Map<int, double> privateBeliefs) {
    final n = o.count, evils = Room.evilCount(n);
    final mustBe = <int, bool>{
      for (final e in privateBeliefs.entries)
        if (e.value == 0 || e.value == 1) e.key: e.value == 1,
      o.seat: o.evil,
    };
    // (other team members, Fail cards they played, how readily evil fails)
    final quests = <(List<int>, int, double)>[];
    for (var q = 0; q < o.history.length; q++) {
      final fails = _unexplained(o, q);
      if (fails == null || o.history[q].excaliburTarget != null) continue;
      quests.add((
        [
          for (final s in o.history[q].team)
            if (s != o.seat) s
        ],
        fails,
        // evil players hide more often on the first quest
        q == 0 ? 1 - _firstQuestCover(o) : .8
      ));
    }
    // Percival: exactly one of his two candidates is Morgana.
    final pair =
        o.role == Role.percival && o.visible.length == 2 ? o.visible : null;
    if (quests.isEmpty && mustBe.length == 1) return;
    final inEvil = List.filled(n, 0), weightEvil = List.filled(n, 0.0);
    var fits = 0, weight = 0.0;
    final set = <int>[];
    void walk(int from) {
      if (set.length == evils) {
        for (final e in mustBe.entries) {
          if (set.contains(e.key) != e.value) return;
        }
        if (pair != null && set.contains(pair[0]) == set.contains(pair[1])) {
          return;
        }
        // How well this deal explains the cards seen. Evil players on one
        // team agree to show only as many Fails as needed, so a Fail says
        // "at least that many" and no more; a clean quest speaks against
        // every evil player who would have had to hold back.
        var likelihood = 1.0;
        for (final (team, fails, f) in quests) {
          final k = team.where(set.contains).length;
          if (k < fails) return;
          if (fails == 0) likelihood *= pow(1 - f, k);
        }
        fits++;
        weight += likelihood;
        for (final s in set) {
          inEvil[s]++;
          weightEvil[s] += likelihood;
        }
        return;
      }
      for (var s = from; s <= n - (evils - set.length); s++) {
        set.add(s);
        walk(s + 1);
        set.removeLast();
      }
    }

    walk(0);
    if (fits == 0) return; // contradictory clues: keep the soft estimate
    for (var s = 0; s < n; s++) {
      if (s == o.seat) continue;
      if (inEvil[s] == 0 || inEvil[s] == fits) {
        p[s] = inEvil[s] == 0 ? 0 : 1;
      } else if (!privateBeliefs.containsKey(s)) {
        // mostly the reasoned estimate, nudged by votes and claims
        final r = difficulty.reasoning;
        p[s] = (1 - r) * p[s].clamp(0.0, 1.0) + r * weightEvil[s] / weight;
      }
    }
  }

  /// The same reasoning with the two Lancelots in the game. The evil seats
  /// as dealt are gone through together with who the evil and the good
  /// Lancelot could be, because a quest speaks of the sides as they were
  /// then: before a switch the evil Lancelot was evil, after it the good one
  /// is. In the variant with the cards face up, a Lancelot on the evil side
  /// has to play Fail, so a clean quest clears him of being that.
  void _deduceLancelot(
      BotObservation o, List<double> p, Map<int, double> privateBeliefs,
      {required bool informed, required List<(int, bool, bool)> stateFacts}) {
    final n = o.count, evils = Room.evilCount(n), me = o.seat;
    final mustBe = <int, bool>{
      for (final e in privateBeliefs.entries)
        if (e.value == 0 || e.value == 1) e.key: e.value == 1,
      me: o.evil,
    };
    // (other team members, Fail cards, how readily evil fails, switched,
    // Fails the quest needed)
    final quests = <(List<int>, int, double, bool, int)>[];
    for (var q = 0; q < o.history.length; q++) {
      if (o.history[q].excaliburTarget != null) continue;
      quests.add((
        [
          for (final s in o.history[q].team)
            if (s != me) s
        ],
        _unexplained(o, q, anyState: true)!,
        q == 0 ? 1 - _firstQuestCover(o) : .8,
        _switchedAt(o, q),
        n >= 7 && q == 3 ? 2 : 1
      ));
    }
    // The good Lancelot only matters once the sides have been switched.
    final needGood =
        o.switched || quests.any((q) => q.$4) || stateFacts.any((f) => f.$2);
    // What this seat knows about the deal from its own role.
    final wasEvil = o.role.isEvil; // the side dealt, whatever it is now
    final knownEvilOne =
        !informed ? null : (o.role == Role.lancelotEvil ? me : o.lancelotSeat);
    final knownGoodOne = informed && o.role == Role.lancelotGood ? me : null;
    final plain = <int>{
      if (informed && !o.role.isLancelot) me,
      // the two Percival sees are Merlin and Morgana
      if (informed && o.role == Role.percival) ...o.visible,
    };
    final seen = informed &&
            (o.role == Role.merlin ||
                (wasEvil &&
                    o.role != Role.oberon &&
                    o.role != Role.lancelotEvil))
        ? o.visible
        : const <int>[];
    final pair = informed && o.role == Role.percival && o.visible.length == 2
        ? o.visible
        : null;
    final weightEvil = List.filled(n, 0.0);
    var fits = 0, weight = 0.0;
    final set = <int>[];
    void score(int evilOne, int goodOne) {
      // the side a seat was on while the Lancelots were switched or not
      bool evilAt(int s, bool switched) => switched
          ? s == goodOne || (s != evilOne && set.contains(s))
          : set.contains(s);
      for (final e in mustBe.entries) {
        if (evilAt(e.key, o.switched) != e.value) return;
      }
      for (final (seat, switched, evil) in stateFacts) {
        if (evilAt(seat, switched) != evil) return;
      }
      var likelihood = 1.0;
      for (final (team, fails, f, switched, needed) in quests) {
        final lancelot = switched ? goodOne : evilOne;
        var k = 0;
        for (final s in team) {
          if (evilAt(s, switched)) k++;
        }
        if (k < fails) return;
        if (fails == 0) {
          if (o.expansions.lancelot == 2 && team.contains(lancelot)) return;
          // Too few of them to fail a two-Fail quest: a Fail would only
          // show without sinking it, so evil mostly holds back there, and
          // a clean result says little about who was on it.
          likelihood *=
              pow(1 - (k < needed ? _tune('lonelyFail', lonelyFail, o) : f), k);
        }
      }
      fits++;
      weight += likelihood;
      for (var s = 0; s < n; s++) {
        if (evilAt(s, o.switched)) weightEvil[s] += likelihood;
      }
    }

    void walk(int from) {
      if (set.length == evils) {
        if (informed && set.contains(me) != wasEvil) return;
        if (!seen.every(set.contains)) return;
        if (pair != null && set.contains(pair[0]) == set.contains(pair[1])) {
          return;
        }
        for (final evilOne in set) {
          if (knownEvilOne != null && evilOne != knownEvilOne) continue;
          if (plain.contains(evilOne)) continue;
          if (!needGood) {
            score(evilOne, -1);
            continue;
          }
          for (var goodOne = 0; goodOne < n; goodOne++) {
            if (set.contains(goodOne) || plain.contains(goodOne)) continue;
            if (knownGoodOne != null && goodOne != knownGoodOne) continue;
            score(evilOne, goodOne);
          }
        }
        return;
      }
      for (var s = from; s <= n - (evils - set.length); s++) {
        set.add(s);
        walk(s + 1);
        set.removeLast();
      }
    }

    walk(0);
    if (fits == 0) return; // contradictory clues: keep the soft estimate
    for (var s = 0; s < n; s++) {
      if (s == me) continue;
      final share = weightEvil[s] / weight;
      if (share == 0 || share == 1) {
        p[s] = share;
      } else if (!privateBeliefs.containsKey(s)) {
        final r = difficulty.reasoning;
        p[s] = (1 - r) * p[s].clamp(0.0, 1.0) + r * share;
      }
    }
  }

  /// Independent estimates are a heuristic, not calibrated probabilities.
  double teamRisk(BotObservation o, List<int> team) {
    return _risk(o, suspicion(o), team);
  }

  /// Whom the table seems to distrust on this quest. Each rejected team is
  /// blamed on its members, more on those this seat already doubts, and
  /// the blame grows with how many players this seat trusts voted against
  /// it (a rejection by a likely evil player says little). Members who
  /// voted against their own team are not counted as rejectors.
  List<double> _tableDoubt(BotObservation o, List<double> p) {
    final doubt = List.filled(o.count, 0.0);
    for (final r in o.proposals) {
      if (r.quest != o.quest || r.approved) continue;
      var trusted = 0.0;
      for (var v = 0; v < r.votes.length && v < o.count; v++) {
        if (r.votes[v] || r.team.contains(v)) continue;
        trusted += v == o.seat ? 1 : 1 - p[v];
      }
      final members = r.team.where((s) => s != o.seat).toList();
      final total = members.fold(0.0, (sum, s) => sum + p[s] + .1);
      if (total == 0) continue;
      for (final s in members) {
        doubt[s] += trusted / o.count * (p[s] + .1) / total * members.length;
      }
    }
    return doubt;
  }

  double _risk(BotObservation o, List<double> p, List<int> team,
      {int? flipped}) {
    if (linkedRisk && difficulty.linkedRisk && o.expansions.lancelot == 0) {
      final deals = _dealsFor(o, p);
      if (deals != null) return _linkedRisk(o, deals, team, flipped);
    }
    return _riskApart(o, p, team, flipped: flipped);
  }

  /// Switched off only to measure it (BALANCE_LINKED=off).
  static bool linkedRisk = true;

  /// Fail chance of a single evil card holder on a team.
  static const _evilFails = .85;

  /// The deals of the evil seats that fit what [p] holds certain and the
  /// Fail cards, each weighed by how likely [p] makes its seats look (as in
  /// [_reconcile]). Null when none fits. Remembered for the last [o] and
  /// [p]: a leader weighs hundreds of teams against the same view.
  List<(int, double)>? _dealsFor(BotObservation o, List<double> p) {
    final view = _dealsView;
    if (identical(o, _dealsObservation) &&
        view != null &&
        view.length == p.length &&
        [for (var i = 0; i < p.length; i++) view[i] == p[i]].every((x) => x)) {
      return _deals;
    }
    final n = o.count, evils = Room.evilCount(n);
    final quests = <(int, int)>[]; // (other members as bits, Fails)
    for (var q = 0; q < o.history.length; q++) {
      final fails = _unexplained(o, q);
      if (fails == null || fails == 0 || o.history[q].excaliburTarget != null) {
        continue;
      }
      var members = 0;
      for (final s in o.history[q].team) {
        if (s != o.seat) members |= 1 << s;
      }
      quests.add((members, fails));
    }
    // Percival's two: one Merlin, one Morgana
    final pair = o.role == Role.percival && !o.evil && o.visible.length == 2
        ? (1 << o.visible[0]) | (1 << o.visible[1])
        : 0;
    double clip(double v) => v.clamp(.01, .99);
    final deals = <(int, double)>[];
    void walk(int from, int mask, int count) {
      if (count == evils) {
        if (pair != 0 && _bits(mask & pair) != 1) return;
        for (final (members, fails) in quests) {
          if (_bits(mask & members) < fails) return;
        }
        var w = 1.0;
        for (var s = 0; s < n; s++) {
          final evil = mask >> s & 1 == 1;
          if (p[s] == 0 || p[s] == 1) {
            if ((p[s] == 1) != evil) return;
          } else if (s != o.seat) {
            w *= evil ? clip(p[s]) : 1 - clip(p[s]);
          }
        }
        deals.add((mask, w));
        return;
      }
      for (var s = from; s <= n - (evils - count); s++) {
        walk(s + 1, mask | 1 << s, count + 1);
      }
    }

    walk(0, 0, 0);
    _dealsObservation = o;
    _dealsView = List.of(p);
    return _deals = deals.isEmpty ? null : deals;
  }

  BotObservation? _dealsObservation;
  List<double>? _dealsView;
  List<(int, double)>? _deals;

  static int _bits(int v) {
    var c = 0;
    for (; v != 0; v &= v - 1) {
      c++;
    }
    return c;
  }

  /// [_riskApart] over the [deals]: in each deal the evil members are
  /// known, each plays Fail at [_evilFails] (this seat by its own card).
  double _linkedRisk(BotObservation o, List<(int, double)> deals,
      List<int> team, int? flipped) {
    var total = 0.0, failing = 0.0;
    for (final (mask, w) in deals) {
      final counts = List.filled(team.length + 1, 0.0)..[0] = 1;
      var size = 0;
      for (final seat in team) {
        var fail = mask >> seat & 1 == 1 ? _evilFails : 0.0;
        if (seat == o.seat && o.mustFail) fail = 1;
        if (seat == o.seat && o.ownCards.containsKey(o.quest)) {
          fail = o.ownCards[o.quest]! ? 0 : 1;
        }
        if (seat == flipped) fail = 1 - fail;
        for (var k = ++size; k >= 0; k--) {
          counts[k] =
              counts[k] * (1 - fail) + (k > 0 ? counts[k - 1] * fail : 0);
        }
      }
      total += w;
      failing += w * counts.skip(o.failsRequired).fold(0.0, (a, b) => a + b);
    }
    return total == 0 ? 0 : failing / total;
  }

  /// Seat by seat, each a separate chance (novices; Lancelot games, whose
  /// sides move).
  double _riskApart(BotObservation o, List<double> p, List<int> team,
      {int? flipped}) {
    final counts = List.filled(team.length + 1, 0.0)..[0] = 1;
    var size = 0;
    // Percival's two are one Merlin and one Morgana: both on a team is one
    // evil player for certain, not two separate chances (taken apart, two
    // halves made such a team look three times in four dirty, and Percival
    // backed and led it). The pair counts as a single seat.
    final pair = o.role == Role.percival &&
            o.visible.length == 2 &&
            o.visible.every(team.contains)
        ? o.visible
        : null;
    if (pair != null) {
      final fail = min(1.0, p[pair[0]] + p[pair[1]]) * .85;
      size++;
      counts[1] = fail;
      counts[0] = 1 - fail;
    }
    for (final seat in team) {
      if (pair != null && pair.contains(seat)) continue;
      var fail = p[seat] * _evilFails;
      if (seat == o.seat && o.mustFail) fail = 1;
      if (seat == o.seat && o.ownCards.containsKey(o.quest)) {
        fail = o.ownCards[o.quest]! ? 0 : 1;
      }
      if (seat == flipped) fail = 1 - fail;
      for (var k = ++size; k >= 0; k--) {
        counts[k] = counts[k] * (1 - fail) + (k > 0 ? counts[k - 1] * fail : 0);
      }
    }
    return counts.skip(o.failsRequired).fold(0.0, (a, b) => a + b);
  }

  List<int> chooseTeam(BotObservation o, int size) {
    final candidates = <List<int>>[];
    void collect(List<int> prefix, int from) {
      if (prefix.length == size) {
        candidates.add(prefix);
        return;
      }
      for (var i = from; i <= o.count - (size - prefix.length); i++) {
        collect([...prefix, i], i + 1);
      }
    }

    collect([], 0);
    // Early on, Merlin sometimes sends the team an ordinary servant would,
    // so that his proposals are not always spotless.
    final early = o.failures == 0 && o.successes < 2 ||
        // at a big table a servant's team is more often dirty than not, so
        // spotless teams stand out all game: he keeps it up after a failed
        // quest too, short of match point
        (o.count >= merlinBigTable && o.failures < 2 && o.successes < 2);
    // A quest that needs two Fails cannot be failed by one evil player:
    // there a servant's team costs him nothing.
    final safe = o.failsRequired == 2 && o.failures < 2;
    final hide = o.role == Role.merlin &&
        (early || safe) &&
        random.nextDouble() <
            min(
                .85,
                style.disguise *
                    difficulty.rolePlay *
                    (safe ? merlinLeadCoverSafe : merlinLeadCover) *
                    _merlinCoverScale(o));
    final allies = o.evil ? _knownAllies(o) : const <int>{};
    // Morgana poses as Merlin: early on she may lead a team that looks
    // spotless, herself and players nobody doubts, and keep her allies off.
    final pose = o.role == Role.morgana &&
        o.evil &&
        early &&
        o.quest <= 2 &&
        random.nextDouble() < .6 * difficulty.rolePlay;
    final p = suspicion(o, asServant: hide || pose);
    if (pose) {
      for (final s in allies) {
        p[s] = s == o.seat ? 0 : 1;
      }
    }
    // Mordred is the one evil player Merlin cannot warn against, so he
    // pushes himself forward.
    final selfBias = style.selfBias + (o.role == Role.mordred ? .1 : 0);
    // An evil leader wants a team that fails and that the table will let
    // through: the saboteur goes with the players nobody doubts, not with
    // whoever comes to mind.
    final looks =
        o.evil && !pose ? (suspicion(o, asServant: true)..[o.seat] = 0) : null;
    // Sending again the very team the table has just turned down only
    // wastes a proposal, unless those who turned it down are the ones
    // this seat doubts: then it may well pass next time.
    final turnedDown = <String, double>{};
    if (o.rejections < 4) {
      final p = suspicion(o);
      for (final r in o.proposals) {
        if (r.quest != o.quest || r.approved) continue;
        final rejectors = [
          for (var v = 0; v < r.votes.length && v < o.count; v++)
            if (!r.votes[v] && v != o.seat) v
        ];
        final trusted = rejectors.isEmpty
            ? 1.0
            : rejectors.fold(0.0, (sum, v) => sum + 1 - p[v]) /
                rejectors.length;
        final key = ([...r.team]..sort()).join(',');
        turnedDown[key] = max(turnedDown[key] ?? 0, trusted);
      }
    }
    // A team must pass before it can do anything: keep the players the
    // table objected to off it, unless the fifth proposal passes anyway.
    // Evil already picks a team the table will pass (see [evilLeaderCover]);
    // steering him away from blamed good players only crowds in allies.
    final tableDoubt = o.rejections == 4 || o.evil
        ? List.filled(o.count, 0.0)
        : _tableDoubt(o, suspicion(o));
    final accused = o.rejections > stickToAccusations
        ? const <int>{}
        : _accusedThisQuest(o);
    final scored = [
      for (final team in candidates)
        (
          team,
          -2.0 * team.where(accused.contains).length +
              // one of the two is Morgana: as sure a loss as known evil
              (_percivalPair(o, team) ? -5.0 : 0) +
              // A good leader never sends players he knows to be evil, as
              // many as can sink the quest: no worry about getting a team
              // past the table (blame, a team turned down before) is worth
              // a quest lost for certain.
              (!o.evil &&
                      team.where((s) => s != o.seat && p[s] >= 1).length >=
                          o.failsRequired
                  ? -5.0
                  : 0) +
              (o.evil && !pose ? 1 : -1) *
                  // one more failed quest loses the game: for a good leader
                  // a team that may fail weighs more than any other concern
                  (!o.evil && o.failures == 2
                      ? _tune('lastChanceRisk', lastChanceRisk, o)
                      : 1) *
                  _risk(o, p, team) +
              (team.contains(o.seat) ? selfBias : 0) +
              // An evil leader brings just enough saboteurs: every extra
              // ally on a failed quest is one more player exposed.
              -difficulty.stacking *
                  max(0, team.where(allies.contains).length - o.failsRequired) +
              (looks == null
                  ? 0
                  : -_tune('evilLeaderCover', evilLeaderCover, o) *
                      difficulty.rolePlay.clamp(0, 1.2) *
                      _risk(o, looks, team)) +
              random.nextDouble() * style.noise * difficulty.noise +
              -repeatRejectedTeam * (turnedDown[team.join(',')] ?? 0) -
              // hiding or not, never a team he can see failing the quest
              (hide &&
                      safe &&
                      team.where(o.visible.contains).length >= o.failsRequired
                  ? 1
                  : 0) -
              _tune('tableDoubtWeight', tableDoubtWeight, o) *
                  team.fold(0.0, (sum, s) => sum + tableDoubt[s])
        )
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return scored.first.$1;
  }

  /// How readily an evil player sets out to lie low this game, or to strike
  /// early; and Merlin to stay hidden, or to steer openly (by style; the
  /// rest play [BotTactic.steady]).
  static const _lieLowByStyle = {
    BotStyle.balanced: .4,
    BotStyle.cautious: .6,
    BotStyle.impulsive: .25,
    BotStyle.follower: .4,
    BotStyle.logical: .45,
    BotStyle.actor: .55,
    BotStyle.aggressive: .2,
  };
  static const _earlyByStyle = {
    BotStyle.balanced: .15,
    BotStyle.cautious: .05,
    BotStyle.impulsive: .3,
    BotStyle.follower: .1,
    BotStyle.logical: .1,
    BotStyle.actor: .05,
    BotStyle.aggressive: .4,
  };
  static const _hiddenByStyle = {
    BotStyle.balanced: .35,
    BotStyle.cautious: .5,
    BotStyle.impulsive: .2,
    BotStyle.follower: .35,
    BotStyle.logical: .3,
    BotStyle.actor: .55,
    BotStyle.aggressive: .15,
  };
  static const _guideByStyle = {
    BotStyle.balanced: .2,
    BotStyle.cautious: .1,
    BotStyle.impulsive: .35,
    BotStyle.follower: .15,
    BotStyle.logical: .25,
    BotStyle.actor: .05,
    BotStyle.aggressive: .45,
  };

  /// Tests: every seat plays this tactic (null: chosen by style).
  static BotTactic? forcedTactic;
  BotTactic? _tactic;
  int? _tacticGeneration;
  late final int _tacticSeed = random.nextInt(1 << 30);

  /// How this seat means to play this game, chosen once (see [BotTactic]).
  BotTactic tactic(BotObservation o) {
    if (_tacticGeneration == o.generation) return _tactic!;
    _tacticGeneration = o.generation;
    var chosen = BotTactic.steady;
    final evil = o.evil, merlin = o.role == Role.merlin;
    if (forcedTactic != null) {
      chosen = forcedTactic!;
    } else if (difficulty.rolePlay > 0 && (evil || merlin)) {
      final roll = Random(_tacticSeed + o.generation).nextDouble();
      final (first, second) = evil
          ? (
              _lieLowByStyle[style]! * _tune('lieLowShare', 1, o),
              _earlyByStyle[style]! * _tune('earlyShare', 1, o)
            )
          : (
              _hiddenByStyle[style]! * _tune('hiddenShare', 1, o),
              _guideByStyle[style]! * _tune('guideShare', 1, o)
            );
      if (roll < min(.95, first)) {
        chosen = evil ? BotTactic.lieLow : BotTactic.hidden;
      } else if (roll < min(.95, first + second)) {
        chosen = evil ? BotTactic.early : BotTactic.guide;
      }
    }
    _tactic = chosen;
    // a hidden Merlin says less about people, a steering one says more
    voice.boldness = switch (chosen) {
      BotTactic.hidden => .7,
      BotTactic.guide => 1.25,
      _ => 1.0,
    };
    return chosen;
  }

  /// What this seat set out to do this game, in words, for the end of the
  /// game (null: nothing in particular).
  String? get planLabel {
    final parts = [
      if (_tactic?.label case final label?) label,
      if (_hardline == true) '硬推',
      if (voice.bussing) '倒鉤',
    ];
    return parts.isEmpty ? null : parts.join('、');
  }

  /// How Merlin's tactic scales his servant-style cover.
  double _merlinCoverScale(BotObservation o) => switch (tactic(o)) {
        BotTactic.hidden => _tune('hiddenCover', 1.5, o),
        BotTactic.guide => _tune('guideCover', .5, o),
        _ => 1.0,
      };

  /// How readily Morgana plays the hard push, by style (beginners never):
  /// fail the first quest on a small team, then claim Percival at once and
  /// name the partner of that quest as Morgana, with her allies piling on.
  static double hardlineChance = 1;
  static const _hardlineByStyle = {
    BotStyle.aggressive: .6,
    BotStyle.impulsive: .45,
    BotStyle.actor: .3,
  };
  bool? _hardline;
  int? _hardlineGeneration;

  /// How readily an evil player steps on a caught ally (倒鉤), by style.
  static double bussingChance = 1;
  static const _bussingByStyle = {
    BotStyle.actor: .35,
    BotStyle.aggressive: .25,
  };
  int? _bussingGeneration;

  /// Decides once a game whether this evil player will step on a caught
  /// ally; beginners do not.
  void _decideBussing(BotObservation o) {
    if (_bussingGeneration == o.generation) return;
    _bussingGeneration = o.generation;
    voice.bussing = o.evil &&
        difficulty.rolePlay > 0 &&
        random.nextDouble() < (_bussingByStyle[style] ?? .15) * bussingChance;
  }

  /// Whether this Morgana plays the hard push this game (decided once).
  bool hardline(BotObservation o) {
    if (o.role != Role.morgana ||
        !o.evil ||
        !(o.configuredRoles?.contains(Role.percival) ?? false) ||
        difficulty.rolePlay == 0) {
      return false;
    }
    if (_hardlineGeneration != o.generation) {
      _hardlineGeneration = o.generation;
      // not one who means to lie low
      _hardline = tactic(o) != BotTactic.lieLow &&
          random.nextDouble() <
              (_hardlineByStyle[style] ?? .2) * hardlineChance;
      voice.hardline = _hardline!;
    }
    return _hardline!;
  }

  BotVoteDecision? lastVoteDecision;

  bool vote(BotObservation o, {Random? decisionRandom}) {
    final rng = decisionRandom ?? random;
    final p = suspicion(o);
    final risk = _risk(o, p, o.team);
    bool decide(bool approve, String reason) {
      lastVoteDecision = BotVoteDecision(approve, reason, risk, p);
      return approve;
    }

    // The fifth proposal passes whatever a minority does (a tie or less is
    // needed to reject), and votes are public: rejecting only exposes evil.
    // Except a clean team that would win good its third quest: then there
    // is nothing left to hide (votes say nothing about Merlin) and, should
    // enough of the good side balk, turning it down wins the game outright.
    if (o.rejections == 4) {
      // (only for one who knows every ally: with Oberon about, a team that
      // looks clean may carry one)
      final allies = _knownAllies(o);
      if (o.evil &&
          o.successes == 2 &&
          allies.length >= Room.evilCount(o.count) &&
          !o.team.contains(o.seat) &&
          !o.team.any(allies.contains)) {
        return decide(false, 'evilMatchPoint');
      }
      return decide(true, 'fifthProposal');
    }
    // A leader who turns down the team he just picked makes no sense to
    // anyone at the table, whatever he is hiding.
    if (o.leader == o.seat) return decide(true, 'ownTeam');
    // Having pointed at someone in front of everyone on this quest, backing
    // a team with him makes no sense to the table, until proposals run out.
    if (o.rejections <= stickToAccusations &&
        o.team.any(_accusedThisQuest(o).contains)) {
      return decide(false, 'accusedOnTeam');
    }
    if (o.evil) {
      if (risk > .45) {
        // A team that should fail. Backing every such team gives the whole
        // side away: the votes are public, and good players, who do not
        // know where evil sits, turn most of these teams down. So vote as
        // an uninformed player in this seat would, and go against that
        // only now and then: more readily from inside the team, when
        // proposals are running out, and when one more failed quest wins.
        final view = suspicion(o, asServant: true)..[o.seat] = 0;
        if (_goodVote(o, view)) return decide(true, 'sabotageOpportunity');
        final push = o.failures == 2
            ? evilPushDecisive
            : _tune('evilPush', 1, o) *
                (o.team.contains(o.seat)
                    ? evilPushOwnTeam
                    : evilPush[min(o.rejections, evilPush.length - 1)]);
        // Hold back less by temperament, never more than the level allows.
        final nerve = (push / (style.blend * difficulty.blend).clamp(.6, 1.4))
            .clamp(0.0, 1.0);
        if (rng.nextDouble() < nerve) {
          return decide(true, 'sabotageOpportunity');
        }
        return decide(false, 'concealAlly');
      }
      // A team that will not fail: go along with it early to blend in, fight
      // it when it would be good's winning quest.
      // Nobody has a reason to object to the very first team yet; an evil
      // player who does stands out.
      // A member who votes against his own team stands out; one who means
      // to play Success on it has no reason to.
      if (o.team.contains(o.seat) && rng.nextDouble() < .9) {
        return decide(true, 'evilBlend');
      }
      // A clean team that would give good its third quest: backing it hands
      // the quests over and buys nothing (votes say nothing about Merlin), so
      // it is always turned down, in case the vote is closer than it looks.
      if (o.successes == 2) return decide(false, 'evilMatchPoint');
      var blend = o.history.isEmpty
          ? .85
          : o.quest <= 2
              ? .55
              : .3;
      // Morgana wants Percival to take her for Merlin: she backs clean teams.
      if (o.role == Role.morgana) blend += .2 * difficulty.rolePlay;
      // Mordred can afford to look agreeable: Merlin does not see him.
      if (o.role == Role.mordred) blend += .1;
      final approveChance = o.history.isEmpty
          ? .9 // whatever the style: objecting to the first team stands out
          : min(.9, blend * style.blend * difficulty.blend);
      return decide(rng.nextDouble() < approveChance, 'evilBlend');
    }
    var real = _goodVote(o, p);
    // a beginner sometimes simply votes the other way
    if (difficulty.slip > 0 && rng.nextDouble() < difficulty.slip) {
      return decide(!real, 'noviceSlip');
    }
    // Merlin who always votes by what he sees is found by the Assassin, so
    // he often votes as a servant who knows nothing would.
    final disguise = style.disguise *
        difficulty.rolePlay *
        _tune('merlinCover', merlinCover, o) *
        (o.role == Role.merlin ? _merlinCoverScale(o) : 1);
    if (o.role == Role.merlin && (disguise > 0 || o.history.isEmpty)) {
      final public = suspicion(o, asServant: true);
      final cover = _goodVote(o, public);
      // A vote that will not change the outcome costs nothing: the less
      // likely his vote is to decide it, the more freely he plays the
      // servant.
      final pivotal = _pivotal(o, public);
      double freeWithin(double from, double to) => disguise <= 0
          ? 0.0
          : min(1, disguise) * ((to - pivotal) / (to - from)).clamp(0.0, 1.0);
      final free = freeWithin(merlinFreeVote, merlinPivotal);
      final freeCover = freeWithin(merlinFreeCover, merlinPivotalCover);
      if (cover != real) {
        double chance;
        if (!cover) {
          // Turning down a team he knows is fine costs one proposal and
          // nothing else, while there are proposals to spare. With one
          // more failed quest losing the game, only when it is free.
          chance = o.rejections > merlinSpareRejections
              ? 0
              : o.failures == 2
                  ? free
                  : max(min(.85, disguise * 1.3), freeCover);
        } else if (o.failures == 2) {
          // never let a doubtful team through when it would lose the game
          chance = 0;
        } else {
          // Letting a doubtful team through can cost a whole quest. While
          // nothing is lost he can afford it now and then; once a quest has
          // failed, only where his vote will not decide the proposal.
          chance =
              o.failures == 0 ? max(min(.85, disguise * .8), freeCover) : free;
          // Turning down the very first team, when nobody else has a
          // reason to, tells the Assassin who knows something.
          if (o.history.isEmpty) chance = max(chance, .6);
        }
        if (rng.nextDouble() < chance) return decide(cover, 'merlinDisguise');
      } else if (real &&
          o.history.isNotEmpty &&
          o.rejections <= merlinSpareRejections &&
          o.team.every((s) => p[s] < .5) &&
          rng.nextDouble() <
              difficulty.rolePlay.clamp(0, 1) *
                  // At match point (either side one quest from winning) a
                  // clean team turned down may hand the game to whoever
                  // leads next, and his guess at the count can be wrong:
                  // never then.
                  (o.failures == 2 || o.successes == 2
                      ? 0
                      : merlinFalseAlarm +
                          (merlinFreeFalseAlarm - merlinFalseAlarm) *
                              freeCover)) {
        // Every vote that matches where evil sits is counted by the
        // Assassin. Now and then Merlin turns down a team he knows is
        // clean: seldom when that may cost a proposal, readily when the
        // team will pass without him.
        return decide(false, 'merlinDisguise');
      }
    }
    return decide(real, real ? 'acceptableRisk' : 'unsafeTeam');
  }

  /// How likely this seat's vote is to decide the proposal, as far as
  /// Merlin can tell. The leader backs his own team; the evil players he
  /// sees want a team with one of them on it; everyone else is taken to
  /// vote as a player with only the public record would. [public] is that
  /// record seen from nowhere in particular. For tests.
  double voteDecides(BotObservation o) =>
      _pivotal(o, suspicion(o, asServant: true));

  double _pivotal(BotObservation o, List<double> public) {
    if (o.history.isEmpty) return 0; // nobody turns the first team down
    final dirty = o.team.any(o.visible.contains);
    final others = [
      for (var s = 0; s < o.count; s++)
        if (s != o.seat) public[s]
    ];
    final mean = others.fold(0.0, (a, b) => a + b) / others.length;
    var counts = [1.0];
    for (var s = 0; s < o.count; s++) {
      if (s == o.seat) continue;
      double yes;
      if (s == o.leader) {
        yes = 1;
      } else {
        // to the others this seat is one more player they are unsure of
        final view = [...public]
          ..[o.seat] = mean
          ..[s] = 0;
        final plain = _goodVote(o, view, as: s);
        final member = o.team.contains(s);
        // how often each kind of player went along with that guess over
        // a few hundred simulated games
        if (!o.visible.contains(s)) {
          yes = member ? (plain ? .87 : .15) : (plain ? .57 : .2);
        } else if (!dirty) {
          yes = .35;
        } else if (member) {
          yes = plain ? .95 : .7;
        } else {
          yes = plain ? .62 : .5;
        }
      }
      counts = [
        for (var k = 0; k <= counts.length; k++)
          (k < counts.length ? counts[k] * (1 - yes) : 0) +
              (k > 0 ? counts[k - 1] * yes : 0)
      ];
    }
    // approved by exactly half of the table without this vote
    return counts[o.count ~/ 2];
  }

  /// The vote of a good player who sees the table as [p]. [as] is the seat
  /// that player sits in, when it is somebody else's vote being guessed.
  /// Players this seat has publicly called suspicious on the current quest
  /// and not spoken up for since.
  Set<int> _accusedThisQuest(BotObservation o) {
    final accused = <int>{};
    for (final s in o.statements) {
      if (s.speaker != o.seat ||
          s.generation != o.generation ||
          s.quest != o.quest ||
          s.target == null ||
          s.target == o.seat) {
        continue;
      }
      if (s.position == DiscussionPosition.suspect) accused.add(s.target!);
      if (s.position == DiscussionPosition.defend) accused.remove(s.target!);
    }
    return accused;
  }

  bool _goodVote(BotObservation o, List<double> p, {int? as}) {
    final seat = as ?? o.seat;
    if (as == null && _percivalPair(o, o.team)) return false;
    final risk = _risk(o, p, o.team);
    // Do not wave through a player this seat clearly doubts.
    if (o.failsRequired == 1 &&
        o.team.any((s) =>
            s != seat && p[s] >= difficulty.doubt + _tune('doubt', 0, o))) {
      return false;
    }
    // "Is this about as safe as the team I would send?" rather than a fixed
    // bar, so large teams are not rejected just for being large.
    final safest = [for (var s = 0; s < o.count; s++) s]
      ..sort((a, b) => p[a].compareTo(p[b]));
    final best = _risk(o, p, safest.take(o.team.length).toList());
    var margin = o.failures == 2
        ? .05 + .03 * o.rejections
        : (o.history.isEmpty ? .3 : .1) + .04 * o.rejections;
    // People go along with a leader they have come to trust, and look
    // harder at the team of one they doubt.
    final prior = Room.evilCount(o.count) / o.count;
    if (o.leader != seat) {
      var sway = .3 * style.follow;
      // Percival backs the candidate he takes for Merlin, and doubts the
      // other one; it also makes him look as informed as Merlin.
      if (as == null &&
          o.role == Role.percival &&
          o.visible.contains(o.leader)) {
        sway += .5 * difficulty.rolePlay;
      }
      margin += (prior - p[o.leader]) * sway;
    }
    return risk <= best + margin + style.trusting;
  }

  /// Percival (playing for good) facing a team with both of the two he saw:
  /// one of them is Morgana, so it carries an evil player for certain. Not
  /// to be sent or backed where one Fail sinks the quest, while proposals
  /// are left to spare (after three refusals the fourth team had better go).
  bool _percivalPair(BotObservation o, List<int> team) =>
      o.role == Role.percival &&
      !o.evil &&
      o.failsRequired == 1 &&
      o.rejections < 3 &&
      o.visible.length == 2 &&
      o.visible.every(team.contains);

  /// Seats this (evil) player knows are on their side right now: the opening
  /// view while it still holds, plus their own Lady and sword findings.
  Set<int> _knownAllies(BotObservation o) {
    final known = <int>{o.seat};
    if (o.role != Role.oberon && o.role != Role.lancelotEvil) {
      if (o.lancelotSeat != null) {
        // only the Lancelot leaves when the sides switch
        known.addAll(
            o.visible.where((s) => !(o.switched && s == o.lancelotSeat)));
      } else if (!o.switched || o.expansions.lancelot == 0) {
        known.addAll(o.visible);
      }
    }
    for (final fact in o.facts) {
      if (fact.switched != o.switched && o.expansions.lancelot > 0) continue;
      if (fact.evil == true || fact.originalCard == false) {
        known.add(fact.target);
      } else if (fact.evil == false) {
        known.remove(fact.target);
      }
    }
    return known;
  }

  bool questCard(BotObservation o) {
    if (!o.evil) return true;
    if (o.mustFail) return false;
    final p = suspicion(o);
    final knownAllies = _knownAllies(o);
    final allies = o.team.where(knownAllies.contains).toList()..sort();
    // The hard push: alone with good players on a small first team, she
    // fails it on purpose and then claims Percival against her partner.
    if (o.quest == 1 &&
        allies.length == 1 &&
        o.team.length <= 3 &&
        hardline(o)) {
      return false;
    }
    if (allies.length >= max(2, o.failsRequired)) {
      // A shared seat-order convention needs no secret communication. Every
      // designated saboteur commits; surplus allies conceal themselves.
      final designated = allies.take(o.failsRequired).contains(o.seat);
      // ...unless the one whose turn it is lies low on the first quest
      if (designated &&
          o.quest == 1 &&
          o.failsRequired == 1 &&
          tactic(o) == BotTactic.lieLow &&
          random.nextDouble() < _tune('lieLowPair', .8, o)) {
        return true;
      }
      return !designated;
    }
    if (o.failsRequired == 2) {
      // One Fail alone changes nothing and gives this seat away. Only play
      // it when someone else on the team may well add the second one.
      return !o.team.any((s) => !knownAllies.contains(s) && p[s] >= .5);
    }
    // Alone with Excalibur among good players: play Success and turn one
    // of their cards over instead. The quest fails all the same, and the
    // Fail on the table is not his. He lies low as often as one without
    // the sword would: then he turns nothing over (see [swordTarget]).
    if (o.expansions.excalibur &&
        o.excaliburHolder == o.seat &&
        allies.length == 1 &&
        o.team.length > 1) {
      final decisive = o.failures == 2 || o.successes == 2;
      _quietSword = !decisive && random.nextDouble() < _conceal(o, p)
          ? (o.generation, o.quest)
          : null;
      return true;
    }
    if (o.failures == 2 || o.successes == 2) return false;
    return random.nextDouble() < _conceal(o, p);
  }

  /// The quest (generation, number) on which this seat, holding the sword
  /// alone among good players, lies low and turns nothing over.
  (int, int)? _quietSword;

  /// How likely a lone saboteur is to play Success on this quest.
  double _conceal(BotObservation o, List<double> p) {
    // On the first quest a lone saboteur usually lies low at small tables:
    // a clean first quest buys trust for the rest of the game, and a Fail
    // on a team of two or three points straight at him. At large tables
    // there is more cover and less to gain from waiting.
    var conceal =
        (o.quest == 1 ? _firstQuestCover(o) : _tune('questConceal', .16, o)) +
            style.conceal;
    // this game's plan: lie low on the first quests, or strike at once
    conceal += switch (tactic(o)) {
      BotTactic.lieLow when o.quest == 1 => _tune('lieLowQ1', .3, o),
      BotTactic.lieLow when o.quest == 2 => _tune('lieLowQ2', .15, o),
      BotTactic.early when o.quest <= 2 => -_tune('earlyCut', .35, o),
      _ => 0.0,
    };
    if (o.role == Role.morgana && o.quest <= 2) {
      conceal += .15 * difficulty.rolePlay;
    }
    // On a pair, a Fail tells the partner exactly who played it.
    if (o.team.length == 2) conceal += .1 * difficulty.rolePlay;
    // Oberon and evil Lancelot have no ally who knows to cover for them or
    // to fail in their place, so they hold back less.
    if (o.role == Role.oberon || o.role == Role.lancelotEvil) conceal -= .08;
    // The evil Lancelot may be good before the game is over (the switch
    // cards come up from the third quest on): until then he keeps his
    // record clean, which serves him on either side.
    if (o.role == Role.lancelotEvil &&
        o.expansions.lancelot == 1 &&
        o.quest <= 2) {
      conceal += _tune('lancelotConceal', .6, o);
    }
    final holder = o.excaliburHolder;
    if (holder != null && holder != o.seat && p[holder] <= .15) conceal += .2;
    return conceal;
  }

  int swordHolder(BotObservation o, List<int> team) {
    final p = suspicion(o);
    final choices = team.where((s) => s != o.leader).toList()
      ..sort((a, b) => (o.evil ? p[b].compareTo(p[a]) : p[a].compareTo(p[b])));
    return choices.first;
  }

  int? swordTarget(BotObservation o) {
    if (!o.evil) return _goodSwordTarget(o);
    if (_quietSword == (o.generation, o.quest)) return null;
    final p = suspicion(o);
    final baseline = _risk(o, p, o.team);
    // Among cards equally worth turning over, the one whose owner the
    // table already doubts: the Fail will be laid at his door.
    final looks = suspicion(o, asServant: true);
    var bestGain = .000001;
    int? target;
    for (final seat in o.team.where((s) => s != o.seat)) {
      final flipped = _risk(o, p, o.team, flipped: seat);
      if (flipped - baseline <= .000001) continue; // nothing to gain
      final gain = flipped - baseline + looks[seat] * .001;
      if (gain > bestGain) {
        bestGain = gain;
        target = seat;
      }
    }
    return target;
  }

  /// A good holder flips blind: the card turns over whatever it was. Evil
  /// players often play Success when a trusted holder has the sword, and
  /// only one of two evil members needs to fail, so a flip usually turns a
  /// Success into a Fail. Flip only a card that very likely is a Fail, never
  /// on the first quest, and Merlin judges by the record alone, so the
  /// flip does not show what he knows.
  int? _goodSwordTarget(BotObservation o) {
    if (o.quest == 1) return null;
    final p = suspicion(o, asServant: o.role == Role.merlin);
    final others = o.team.where((s) => s != o.seat).toList();
    final likely = others.where((s) => p[s] >= .5).length;
    final baseline = _risk(o, p, o.team);
    int? target;
    var best = .55;
    for (final seat in others) {
      // a flip that cannot save the quest is not worth the risk
      if (_risk(o, p, o.team, flipped: seat) >= baseline) continue;
      // an evil player under a trusted sword fails a bit over half the time
      var fail = p[seat] * .62;
      if (likely >= 2) fail *= .6;
      if (fail > best) {
        best = fail;
        target = seat;
      }
    }
    return target;
  }

  int ladyTarget(BotObservation o) {
    final p = suspicion(o);
    final choices = [
      for (var s = 0; s < o.count; s++)
        if (!o.ladyPast.contains(s)) s
    ];
    if (o.evil) {
      // An evil holder learns little. Half the time the Lady goes to an
      // ally, who is then "cleared" and keeps her in evil hands; otherwise
      // to a good player, who can be framed.
      final allies = _knownAllies(o)..remove(o.seat);
      if (allies.isNotEmpty) {
        final wanted = random.nextBool();
        final group =
            choices.where((s) => allies.contains(s) == wanted).toList();
        if (group.isNotEmpty) return group[random.nextInt(group.length)];
      }
    }
    double information(int s) =>
        1 -
        (p[s] - .5).abs() * 2 +
        o.history.where((q) => q.team.contains(s)).length * .025;
    choices.shuffle(random);
    choices.sort((a, b) => information(b).compareTo(information(a)));
    return choices.first;
  }

  int assassinate(BotObservation o) {
    final p = suspicion(o);
    final evil = {o.seat, ...o.visible};
    // Merlin gives himself away by acting on what only he can know. A
    // beginner only notices who leads clean teams. Most players also read
    // the votes: turning down a team with evil on it, the more so from
    // inside it, and never leading or waving such a team through. An
    // expert adds that turning one down early, before the table had a
    // reason to, says most.
    //
    // Merlin does not see Mordred, so a team whose only evil member may
    // be Mordred counts as dirty only as far as that member may not be.
    final blind = (o.configuredRoles?.contains(Role.mordred) ?? false) &&
        o.role != Role.mordred;
    double seenDirty(List<int> team) {
      if (team.contains(o.seat)) return 1;
      final allies = team.where(o.visible.contains).length;
      if (allies == 0) return 0;
      if (!blind || allies > 1 || o.visible.length < 2) return 1;
      return (o.visible.length - 1) / o.visible.length;
    }

    double merlinScore(int seat) {
      var score = 1 - p[seat];
      // a player known to lead like a servant even as Merlin gives less
      // away by leading; one known to lead spotless teams, more
      final tell = _merlinLeadTell(seat);
      for (final proposal in o.proposals) {
        if (proposal.attempt >= 5) continue; // everyone approves the fifth
        final dirty = seenDirty(proposal.team);
        final approved = proposal.votes[seat];
        final leads = proposal.leader == seat;
        final member = proposal.team.contains(seat);
        // what this proposal says if the team was dirty / clean to Merlin
        final (ifDirty, ifClean) = switch (difficulty) {
          BotDifficulty.novice => (0.0, leads ? .25 : 0.0),
          BotDifficulty.normal => (
              leads ? -.1 : (approved ? -.06 : (member ? .12 : .08)),
              leads ? .2 : (approved ? .06 : 0.0)
            ),
          BotDifficulty.expert => (
              leads
                  ? -.5
                  : (approved
                      ? -.35
                      : (member ? .35 : .18) *
                          (proposal.quest <= 2 ? 1.3 : 1.0)),
              leads ? .25 : (approved ? .05 : -.05)
            ),
        };
        score += (dirty * ifDirty + (1 - dirty) * ifClean) * (leads ? tell : 1);
      }
      return score +
          random.nextDouble() *
              difficulty.assassinNoise *
              _tune('assassinNoise', 1, o);
    }

    // What a Percival claim gives away. A claimant who names another of
    // us knows something; that is usually Percival, since Merlin seldom
    // dares to pose as him. One who calls the Assassin himself Morgana
    // knows he is evil but has the role wrong, which is Merlin's mistake.
    // And a good claimant who names a good player has mixed his two
    // candidates up: that player is Merlin.
    final leaked = List.filled(o.count, 0.0);
    if (difficulty != BotDifficulty.novice) {
      for (final claim in _percivalClaims(o).values) {
        final c = claim.speaker, named = claim.target;
        if (evil.contains(c) || named == null) continue;
        if (named == o.seat) {
          leaked[c] += 1.2;
        } else if (evil.contains(named)) {
          leaked[c] -= .25;
        } else {
          leaked[named] += 1.5;
        }
      }
    }
    // Who pointed at whom. Merlin knows where evil sits (Mordred aside):
    // someone who called out the evil players the record did not yet
    // point at, and never a good one, may know too.
    final calls = List.filled(o.count, 0.0);
    final call = _tune('callWeight', callWeight, o);
    if (difficulty != BotDifficulty.novice) {
      final public = suspicion(o, asServant: true);
      final seen = <String>{};
      for (final st in o.statements) {
        final by = st.speaker, at = st.target;
        if (st.generation != o.generation ||
            st.quotedFrom != null ||
            st.position == null ||
            at == null ||
            at == by ||
            evil.contains(by) ||
            !seen.add('$by/$at/${st.position!.name}')) {
          continue;
        }
        final atEvil = evil.contains(at);
        // Merlin does not see Mordred, and the Assassin may not know which
        // ally he is: a call counts as far as its target is not Mordred
        final seenByMerlin = !atEvil
            ? 0.0
            : at == o.seat || !blind || o.visible.length < 2
                ? 1.0
                : (o.visible.length - 1) / o.visible.length;
        if (st.position == DiscussionPosition.suspect) {
          if (atEvil) {
            // an evil player the table did not already doubt says more
            calls[by] +=
                seenByMerlin * call * (1.5 - public[at].clamp(0.0, 1.0));
          } else {
            calls[by] -= call * .5;
          }
        } else if (atEvil) {
          calls[by] -= call; // Merlin does not vouch for evil
        }
      }
      for (var s = 0; s < o.count; s++) {
        calls[s] = calls[s].clamp(-callCap, callCap);
      }
    }
    final scored = [
      for (var s = 0; s < o.count; s++)
        if (s != o.seat && !o.visible.contains(s))
          (s, merlinScore(s) + leaked[s] + calls[s])
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return scored.first.$1;
  }

  late final voice = BotVoice(dialogue.random, style, difficulty, persona);

  /// What this computer player has learned of the human's habits in past
  /// games, and where the human sits now. It only changes how much weight
  /// the human's own words and votes get, within limits; it never says
  /// which side the human is on in this game, and certain conclusions
  /// always win over it.
  PlayerModel? playerModel;
  int? playerSeat;

  /// How much to scale a piece of evidence coming from [speaker]: 1 for
  /// anyone but the human, or without a record; otherwise moved from 1
  /// toward [learned] as far as the record carries ([confidence]), and
  /// kept within [low]..[high].
  double _habit(int speaker, double Function(PlayerModel) learned,
      double Function(PlayerModel) confidence,
      {double low = .4, double high = 1.6}) {
    final model = playerModel;
    if (model == null || speaker != playerSeat || !difficulty.insight) {
      return 1;
    }
    final c = confidence(model).clamp(0.0, 1.0);
    return (1 + c * (learned(model) - 1)).clamp(low, high).toDouble();
  }

  /// The human's suspect/vouch calls: how much more (or less) they hit
  /// the mark than the computers' own.
  double _callWeight(int speaker) => _habit(speaker, (m) {
        final r = m.rate(Trait.goodCallsRight);
        return (r.value - .5) / (r.prior - .5);
      }, (m) => m.rate(Trait.goodCallsRight).confidence);

  /// The human's Lady results: how often they were true.
  double _ladyWeight(int speaker) => _habit(speaker, (m) {
        final r = m.rate(Trait.ladyClaimsTrue);
        return (r.value - .5) / (r.prior - .5);
      }, (m) => m.rate(Trait.ladyClaimsTrue).confidence, low: .2);

  /// The human's Percival claims: how often they were true.
  double _percivalWeight(int speaker) => _habit(speaker, (m) {
        final r = m.rate(Trait.percivalClaimsTrue);
        return r.value / r.prior;
      }, (m) => m.rate(Trait.percivalClaimsTrue).confidence);

  /// How telling the human's vote for (or against) a team that turned out
  /// to have evil on it is: their own evil-to-good ratio against the
  /// computers' ratio, as a factor on the usual odds.
  double _failedTeamVote(int voter, bool backed) => _habit(voter, (m) {
        final evil = m.rate(Trait.evilBackedDirty).value,
            good = m.rate(Trait.goodBackedDirty).value;
        const priorEvil = .56, priorGood = .3;
        final own = backed ? evil / good : (1 - evil) / (1 - good);
        final usual =
            backed ? priorEvil / priorGood : (1 - priorEvil) / (1 - priorGood);
        return own / usual;
      },
          (m) => min(m.rate(Trait.evilBackedDirty).confidence,
              m.rate(Trait.goodBackedDirty).confidence),
          low: .5,
          high: 2);

  /// For the Assassin: how much the human's leads give away Merlin, from
  /// how much cleaner their teams were as Merlin than as another good one.
  double _merlinLeadTell(int seat) => _habit(seat, (m) {
        final gap = m.rate(Trait.merlinLeadsClean).value -
            m.rate(Trait.goodLeadsClean).value;
        const usual = .64 - .42;
        return gap / usual;
      },
          (m) => min(m.rate(Trait.merlinLeadsClean).confidence,
              m.rate(Trait.goodLeadsClean).confidence),
          low: 0,
          high: 2);

  DiscussionStatement speech(BotObservation o, bool approve) {
    _decideBussing(o);
    tactic(o);
    // A question put to this seat in this round is answered first (the
    // template catalogue knows how). Otherwise name names when the public
    // record gives a reason to, or fall back on a catalogue line.
    final asked = o.statements.any((s) =>
        s.questionTo == o.seat &&
        s.speaker != o.seat &&
        s.quest == o.quest &&
        s.attempt == o.proposalId.attempt &&
        s.generation == o.generation &&
        !o.statements.any((r) =>
            r.speaker == o.seat && r.replyTo == o.statements.indexOf(s)));
    if (asked) {
      final question = o.statements.indexed.lastWhere((e) =>
          e.$2.questionTo == o.seat &&
          e.$2.speaker != o.seat &&
          e.$2.quest == o.quest &&
          e.$2.attempt == o.proposalId.attempt &&
          !o.statements.any((r) => r.speaker == o.seat && r.replyTo == e.$1));
      lastSpeechSource = const SpeechSource.reply();
      return voice.reply(
          o, approve, question.$1, o.evil ? _knownAllies(o) : const <int>{});
    }
    final view = suspicion(o, asServant: true), real = suspicion(o);
    final allies = o.evil ? _knownAllies(o) : const <int>{};
    // Merlin talks mostly from the record, so now and then he joins a
    // wrong lead and leaves an evil player he sees alone.
    final spoken = o.role == Role.merlin
        ? [
            for (var s = 0; s < o.count; s++)
              view[s] +
                  (real[s] - view[s]) *
                      _tune('merlinVoiceInsight', merlinVoiceInsight, o)
          ]
        : real;
    if (voice.claim(o, approve, view, real, allies) case final claimed?) {
      lastSpeechSource = claimed.claimsPercival
          ? const SpeechSource.claim()
          : SpeechSource.voice('defendSelf');
      return claimed;
    }
    final direct = voice.speak(o, approve, view, spoken, allies);
    if (direct != null) {
      lastSpeechSource = SpeechSource.voice(direct.intent ?? '');
      return direct;
    }
    // Before the first quest there is nothing to go on: people say a word
    // and let it go, rather than talk about records that do not exist.
    if (o.history.isEmpty) {
      if (voice.recall(o, approve) case final recalled?) {
        lastSpeechSource = const SpeechSource.memory();
        return recalled;
      }
      lastSpeechSource = const SpeechSource.firstQuest();
      return voice.firstQuest(o, approve);
    }
    // Most of the time say something about what actually happened: who was
    // on which quest, who voted how. The catalogue keeps its share for the
    // role-flavoured lines, the fifth proposal and the expansion events.
    final special = o.rejections >= 4 ||
        o.history.last.excaliburTarget != null ||
        o.ladyChecks.any((c) => c.quest == o.history.length);
    if (dialogue.random.nextDouble() <
        (special
            ? .35
            : o.seat == o.leader
                ? .9
                : .75)) {
      final cited = voice.evidence(o, approve, allies, o.evil ? view : spoken);
      if (cited != null) {
        lastSpeechSource = SpeechSource.evidence(cited.topic ?? '');
        return cited;
      }
    }
    // what this good speaker is all but sure of (see BotVoice's points)
    final sure = o.evil ? null : spoken;
    final s = dialogue.speak(o, approve, (team) => teamRisk(o, team), cleared: {
      if (sure != null)
        for (var i = 0; i < o.count; i++)
          if (sure[i] < BotVoice.clearedBelow) i
    }, condemned: {
      if (sure != null)
        for (var i = 0; i < o.count; i++)
          if (sure[i] > 1 - BotVoice.clearedBelow) i
    });
    lastSpeechSource = SpeechSource.catalog(dialogue.lastTrace?.ruleId);
    final text = voice.flavor(s.text);
    return text == s.text ? s : s.copyWithText(text);
  }

  /// Where the last [speech] came from, for the game review (never public).
  SpeechSource? lastSpeechSource;

  DiscussionStatement assassinationSpeech(BotObservation o, int target) {
    if (o.phase != GamePhase.assassination ||
        o.role != Role.assassin ||
        target < 0 ||
        target >= o.count ||
        target == o.seat) {
      throw ArgumentError(
          'Assassination declaration needs an authorized committed target');
    }
    return dialogue.speak(o, false, (team) => teamRisk(o, team),
        chosenTarget: target);
  }
}

/// Where a bot's line came from, so a review can say how to change it.
class SpeechSource {
  const SpeechSource(this.label, this.where);
  const SpeechSource.claim()
      : label = '跳身分',
        where = 'lib/features/solo/bot_voice_claims.dart 的 claim()';
  const SpeechSource.reply()
      : label = '回答提問',
        where = 'lib/features/solo/bot_voice.dart 的 reply()';
  const SpeechSource.firstQuest()
      : label = '第一輪短句',
        where = 'lib/features/solo/bot_voice.dart 的 firstQuest()';
  SpeechSource.voice(String intent)
      : label = switch (intent) {
          'accuse' => '點名',
          'defendOther' => '辯護',
          _ => '主動發言',
        },
        where = 'lib/features/solo/bot_voice.dart 的 speak()';
  const SpeechSource.memory()
      : label = '提起舊局',
        where = 'lib/features/solo/memory/social_memory.dart 的 memoryLines()';
  SpeechSource.evidence(String topic)
      : label = '引用紀錄',
        where = 'lib/features/solo/bot_voice_points.dart'
            '（主題 ${topic.split('/').first}）';
  SpeechSource.catalog(String? rule)
      : label = rule == null ? '台詞庫' : '台詞 $rule',
        where = rule == null
            ? 'docs/bot_dialogue_natural.txt'
            : 'docs/bot_dialogue_natural.txt 開頭為「$rule |」的那一行';

  /// Short tag shown next to the line.
  final String label;

  /// Where to edit it.
  final String where;
}
