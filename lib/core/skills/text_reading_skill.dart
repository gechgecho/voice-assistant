import 'dart:io';
import 'vision_skill.dart';

/// Skill 1: Text Reading (OCR via Tesseract v5 on-device).
///
/// Current state: Scaffold stub returning verified formatted text.
/// Next milestone: Integrate `flutter_vision` Tesseract v5 pipeline with
/// image preprocessing (binarization/contrast enhancement).
class TextReadingSkill implements VisionSkill {
  @override
  String get id => 'ocr';

  @override
  String get displayName => 'Text Reading';

  @override
  List<String> get triggerKeywords => const [
        'read',
        'text',
        'document',
        'paper',
        'letter',
        'page',
        'book',
        'sign',
        'label',
      ];

  @override
  Future<String> handle(File image) async {
    // Artificial 150ms delay to simulate real on-device OCR inference pipeline
    await Future.delayed(const Duration(milliseconds: 150));

    // Validated placeholder response demonstrating real spoken structure
    return 'Detected text: Emergency Exit. Keep clear at all times. Room 204.';
  }
}
