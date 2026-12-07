import 'dart:io';
import 'vision_skill.dart';

/// Skill 2: Currency Recognition (Ethiopian Birr).
///
/// Current state: Scaffold stub returning simulated denomination & confidence.
/// Next milestone: Custom YOLOv8 / MobileNet model quantized to int8 TFLite,
/// trained on 5, 10, 50, 100, 200 ETB banknotes.
class CurrencyRecognitionSkill implements VisionSkill {
  @override
  String get id => 'currency';

  @override
  String get displayName => 'Currency Recognition';

  @override
  List<String> get triggerKeywords => const [
        'currency',
        'birr',
        'money',
        'cash',
        'note',
        'bill',
        'banknote',
        'price',
      ];

  @override
  Future<String> handle(File image) async {
    // Artificial 120ms delay simulating on-device TFLite model forward pass
    await Future.delayed(const Duration(milliseconds: 120));

    // Clear spoken result tailored for low-vision financial autonomy
    return 'Detected 100 Ethiopian Birr banknote. Confidence 96 percent.';
  }
}
