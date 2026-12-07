import 'dart:io';
import 'vision_skill.dart';

/// Skill 3: Object Description (Stretch goal: YOLOv8 on-device object detection).
///
/// Current state: Scaffold stub returning spatial relational scene description.
/// Next milestone: YOLOv8n int8 quantized TFLite inference mapped to relative
/// spatial clock coordinates (e.g. "chair at 12 o'clock, 2 meters").
class ObjectDescriptionSkill implements VisionSkill {
  @override
  String get id => 'object';

  @override
  String get displayName => 'Object Description';

  @override
  List<String> get triggerKeywords => const [
        'object',
        'what',
        'describe',
        'around',
        'surrounding',
        'see',
        'front',
        'environment',
      ];

  @override
  Future<String> handle(File image) async {
    // Artificial 180ms delay simulating on-device YOLOv8 detection and NMS
    await Future.delayed(const Duration(milliseconds: 180));

    // Spoken spatial description formatted for navigation assistance
    return 'Scene description: A chair directly in front, a table on your right, and an open doorway ahead.';
  }
}
