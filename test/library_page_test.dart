import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_vision_assistant/ui/menu_pages.dart';

void main() {
  testWidgets('Library reads saved scans and displays the last recognized text',
      (tester) async {
    String? spokenText;

    await tester.pumpWidget(
      MaterialApp(
        home: LibraryPage(
          lastRecognizedText: 'Detected text: Emergency Exit.',
          settings: const AppThemeSettings(),
          onSpeakText: (text) async {
            spokenText = text;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Library'), findsOneWidget);
    expect(find.text('50 Birr Note'), findsOneWidget);
    expect(find.text('Medicine Label'), findsOneWidget);
    expect(find.text('Detected text: Emergency Exit.'), findsOneWidget);

    await tester.tap(find.text('50 Birr Note'));
    await tester.pump();
    expect(spokenText, '50 Ethiopian Birr note.');
  });
}
