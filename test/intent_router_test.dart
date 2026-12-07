import 'package:flutter_test/flutter_test.dart';
import 'package:voice_vision_assistant/core/services/intent_router.dart';
import 'package:voice_vision_assistant/core/skills/currency_recognition_skill.dart';
import 'package:voice_vision_assistant/core/skills/object_description_skill.dart';
import 'package:voice_vision_assistant/core/skills/text_reading_skill.dart';

void main() {
  late IntentRouter router;

  setUp(() {
    router = IntentRouter(
      registeredSkills: [
        TextReadingSkill(),
        CurrencyRecognitionSkill(),
        ObjectDescriptionSkill(),
      ],
    );
  });

  group('IntentRouter Unit Tests', () {
    test('routes "read this document" to TextReadingSkill (OCR)', () {
      final result = router.route('can you read this document for me');
      expect(result.type, equals(IntentType.skill));
      expect(result.targetSkill?.id, equals('ocr'));
    });

    test('routes "how much birr is this" to CurrencyRecognitionSkill', () {
      final result = router.route('how much birr is this cash note');
      expect(result.type, equals(IntentType.skill));
      expect(result.targetSkill?.id, equals('currency'));
    });

    test('routes "what objects are in front of me" to ObjectDescriptionSkill', () {
      final result = router.route('describe what objects are around me');
      expect(result.type, equals(IntentType.skill));
      expect(result.targetSkill?.id, equals('object'));
    });

    test('routes "stop talking" to stop intent', () {
      final result = router.route('stop');
      expect(result.type, equals(IntentType.stop));
    });

    test('routes "what can i say" to help intent', () {
      final result = router.route('what can i say');
      expect(result.type, equals(IntentType.help));
    });

    test('routes unrecognized phrase to unrecognized fallback', () {
      final result = router.route('xyz random phrase 123');
      expect(result.type, equals(IntentType.unrecognized));
      expect(result.spokenFeedback, contains('xyz random phrase 123'));
    });

    test('handles empty transcript gracefully', () {
      final result = router.route('   ');
      expect(result.type, equals(IntentType.unrecognized));
    });
  });
}
