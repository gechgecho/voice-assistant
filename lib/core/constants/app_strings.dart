/// Centralized spoken and accessible text strings.
/// All user-facing audio feedback originates here to ensure predictable,
/// accessible recovery messaging for blind and low-vision users.
class AppStrings {
  // App Identifiers
  static const String appTitle = 'Voice Vision Assistant';

  // Voice Loop Prompts
  static const String appReady =
      'Voice Assistant is ready. Tap anywhere on the screen and speak a command.';
  static const String listeningPrompt = 'Listening...';
  static const String processingPrompt = 'Processing your request...';
  static const String actionCancelled = 'Action cancelled. Tap to speak again.';

  // Spoken Error Recovery Messages
  static const String errorNoSpeechDetected =
      'I did not hear anything. Please tap anywhere and try speaking again.';
  static const String errorMicPermissionDenied =
      'Microphone permission is required to listen to your voice commands. Please allow microphone access.';
  static const String errorMicPermanentlyDenied =
      'Microphone permission is blocked in system settings. Please open Android Settings to enable microphone access.';
  static const String errorCameraPermissionDenied =
      'Camera permission is required to analyze objects and read text. Please grant camera access.';
  static const String errorGenericVoiceFailure =
      'Voice recognition encountered an issue. Tap anywhere to retry.';
  static const String errorUnrecognizedCommand =
      'I did not recognize that command. You can say: Read text, Check currency, or Describe objects.';

  // Help Message
  static const String helpMessage =
      'Available voice commands are: Read text, to scan documents and signs. Check currency, to recognize Ethiopian Birr banknotes. Describe objects, to detect items around you. Or say Stop, to cancel speaking.';

  // Accessibility Hints (for TalkBack / Screen Readers)
  static const String mainButtonSemanticLabel =
      'Voice command activation button. Double tap anywhere on the screen to trigger voice listening, or double tap while speaking to stop.';
}
