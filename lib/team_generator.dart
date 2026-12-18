import 'dart:math';

class Participant {
  const Participant(this.name, {required this.marked});

  final String name;
  final bool marked;
}

List<Participant> parseParticipants(String input) {
  final participants = <Participant>[];
  final seen = <String>{};

  for (final line in input.split(RegExp(r'\r?\n'))) {
    final value = line.trim();
    if (value.isEmpty) continue;

    final marked = value.endsWith('.');
    final name = (marked ? value.substring(0, value.length - 1) : value).trim();
    if (name.isEmpty) {
      throw const FormatException('Enter a name before the full stop.');
    }
    final key = name.toLowerCase();
    if (!seen.add(key)) {
      throw FormatException('“$name” appears more than once.');
    }
    participants.add(Participant(name, marked: marked));
  }

  return participants;
}

List<List<String>> generateTeams(
  List<Participant> participants,
  int teamCount, {
  Random? random,
}) {
  if (teamCount < 2 || teamCount > participants.length) {
    throw ArgumentError('Choose between 2 and ${participants.length} teams.');
  }

  final rng = random ?? Random.secure();
  final marked = participants.where((person) => person.marked).toList()
    ..shuffle(rng);
  final unmarked = participants.where((person) => !person.marked).toList()
    ..shuffle(rng);
  final teams = List.generate(teamCount, (_) => <Participant>[]);

  // Spread the marked people first: four marked people across three teams = 2, 1, 1.
  for (var i = 0; i < marked.length; i++) {
    teams[i % teamCount].add(marked[i]);
  }

  // Give the larger team slots to teams with more marked people.
  final targetSizes = List.filled(teamCount, participants.length ~/ teamCount);
  final order = List.generate(teamCount, (index) => index)..shuffle(rng);
  final tieOrder = {for (var i = 0; i < order.length; i++) order[i]: i};
  order.sort((a, b) {
    final byMarked = teams[b].length.compareTo(teams[a].length);
    return byMarked != 0 ? byMarked : tieOrder[a]!.compareTo(tieOrder[b]!);
  });
  for (var i = 0; i < participants.length % teamCount; i++) {
    targetSizes[order[i]]++;
  }

  var next = 0;
  for (var team = 0; team < teamCount; team++) {
    while (teams[team].length < targetSizes[team]) {
      teams[team].add(unmarked[next++]);
    }
    teams[team].shuffle(rng);
  }

  return teams
      .map((team) => team.map((person) => person.name).toList())
      .toList();
}
