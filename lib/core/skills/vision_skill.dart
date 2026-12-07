import 'dart:io';

/// Shared contract for all on-device vision modules.
///
/// Every core skill (Text OCR, Currency Recognition, Object Detection)
/// implements this interface. This enables loose coupling and makes
/// skills individually unit-testable and evaluable.
abstract class VisionSkill {
  /// Unique machine-readable identifier (e.g. 'ocr', 'currency', 'object')
  String get id;

  /// Human-readable title for accessibility announcements
  String get displayName;

  /// Keywords that the Intent Router uses to trigger this skill
  List<String> get triggerKeywords;

  /// Executes inference on the provided [image] file and returns a
  /// descriptive, concise natural language string formatted for spoken TTS output.
  Future<String> handle(File image);
}
