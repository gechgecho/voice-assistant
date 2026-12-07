import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_vision_assistant/ui/menu_pages.dart';

void main() {
  testWidgets('Explorer shows skills, speaks commands, and updates speech rate',
      (tester) async {
    var settings = const AppThemeSettings();
    String? spokenCommand;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Explore Skills')),
          body: StatefulBuilder(
            builder: (context, setState) => ExploreSkillsPage(
              settings: settings,
              onSettingsChanged: (nextSettings) {
                setState(() => settings = nextSettings);
              },
              onSpeakCommand: (command) async {
                spokenCommand = command;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Voice command: "Read text"'), findsOneWidget);
    await tester.tap(find.text('Voice command: "Read text"'));
    await tester.pump();
    expect(spokenCommand, 'Read text');

    for (final skill in [
      'Read Text',
      'Currency',
      'Identify',
      'Describe',
      'Object Finder',
      'Navigation',
    ]) {
      await tester.scrollUntilVisible(
        find.text(skill),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(skill), findsOneWidget);
    }

    await tester.scrollUntilVisible(
      find.byType(Slider),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Slider), const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(settings.voiceRate, greaterThan(0.3));
  });
}
