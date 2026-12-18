import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:random_team_generator/team_generator.dart';

void main() {
  test('15 unmarked and 3 marked across 3 teams gives one marked per team', () {
    final input = [
      ...List.generate(15, (i) => 'Man ${i + 1}'),
      ...List.generate(3, (i) => 'Woman ${i + 1}.'),
    ].join('\n');
    final teams = generateTeams(parseParticipants(input), 3, random: Random(4));
    expect(teams.map((team) => team.length), everyElement(6));
    expect(
      teams.map(
        (team) => team.where((name) => name.startsWith('Woman')).length,
      ),
      everyElement(1),
    );
  });

  test('four marked across three teams split 2, 1, 1', () {
    final input = [
      ...List.generate(15, (i) => 'Man ${i + 1}'),
      ...List.generate(4, (i) => 'Woman ${i + 1}.'),
    ].join('\n');
    final teams = generateTeams(parseParticipants(input), 3, random: Random(7));
    final markedCounts =
        teams
            .map(
              (team) => team.where((name) => name.startsWith('Woman')).length,
            )
            .toList()
          ..sort();
    final sizes = teams.map((team) => team.length).toList()..sort();
    expect(markedCounts, [1, 1, 2]);
    expect(sizes, [6, 6, 7]);
    expect(teams.expand((team) => team).toSet().length, 19);
  });

  test('rejects duplicate names after removing marker', () {
    expect(() => parseParticipants('Alex\nAlex.'), throwsFormatException);
  });
}
