import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_team_generator/main.dart';

void main() {
  testWidgets('generates balanced teams from a dotted name list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(const RandomTeamApp());
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    expect(find.text('Random Team\nGenerator'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).first,
      'Alex\nJordan\nTaylor\nMorgan\nPriya.\nSam.',
    );
    await tester.ensureVisible(find.text('Generate Teams'));
    await tester.tap(find.text('Generate Teams'));
    await tester.pumpAndSettle();

    expect(find.text('Team 1'), findsOneWidget);
    expect(find.text('Team 2'), findsOneWidget);
    expect(find.text('Priya'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Priya.'), findsNothing);
  });

  testWidgets('saves and renames a team set on device', (tester) async {
    const channel = MethodChannel('team.generator/local');
    var savedJson = '[]';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'readSaved') return savedJson;
          if (call.method == 'writeSaved') {
            savedJson = call.arguments as String;
            return null;
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    await tester.pumpWidget(const RandomTeamApp());
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      'Alex\nJordan\nTaylor\nMorgan\nPriya.\nSam.',
    );
    await tester.ensureVisible(find.text('Generate Teams'));
    await tester.tap(find.text('Generate Teams'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Save Teams'), 250);
    await tester.tap(find.text('Save Teams'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Friday Football');
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    expect((jsonDecode(savedJson) as List).single['title'], 'Friday Football');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved Groups'));
    await tester.pumpAndSettle();
    expect(find.text('Friday Football'), findsOneWidget);

    await tester.tap(find.byTooltip('Group options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Weekend Football');
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    expect((jsonDecode(savedJson) as List).single['title'], 'Weekend Football');
  });
}
