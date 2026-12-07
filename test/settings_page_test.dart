import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_vision_assistant/core/services/voice_service.dart';
import 'package:voice_vision_assistant/ui/menu_pages.dart';

void main() {
  testWidgets('settings choices update and render without ListTile errors',
      (tester) async {
    var settings = const AppThemeSettings();
    final voiceService = VoiceService();

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => SettingsPage(
            voiceService: voiceService,
            settings: settings,
            onChanged: (nextSettings) {
              setState(() => settings = nextSettings);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    expect(settings.colorTheme.name, 'Ocean');
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Voice replies'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Voice replies'));
    await tester.pumpAndSettle();
    expect(settings.feedbackEnabled, isFalse);
    expect(tester.takeException(), isNull);
  });
}
