import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../constants/app_strings.dart';
import '../skills/currency_recognition_skill.dart';
import '../skills/object_description_skill.dart';
import '../skills/text_reading_skill.dart';
import 'intent_router.dart';
import 'telemetry_service.dart';

enum VoiceState {
  uninitialized,
  idle,
  listening,
  processing,
  speaking,
  error,
}

/// The core Voice Loop Service orchestrating offline STT -> Intent Routing -> Vision Skills -> TTS.
///
/// Implements critical architectural rules:
/// 1. STT is ALWAYS stopped before TTS begins speaking (eliminates mic audio feedback loop).
/// 2. Screen tap during TTS acts as immediate interrupt/cancellation.
/// 3. Debounces rapid taps to prevent overlapping speech or state race conditions.
/// 4. Every state transition triggers haptic feedback for non-visual tactile awareness.
class VoiceService extends ChangeNotifier {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  late final IntentRouter _intentRouter;

  VoiceState _state = VoiceState.uninitialized;
  VoiceState get state => _state;

  String _lastSpokenTranscription = '';
  String get lastSpokenTranscription => _lastSpokenTranscription;

  String _lastAssistantResponse = '';
  String get lastAssistantResponse => _lastAssistantResponse;

  String _lastRecognizedText = '';
  String get lastRecognizedText => _lastRecognizedText;

  double _voiceRate = 0.5;
  double _voicePitch = 1.0;
  bool _voiceRepliesEnabled = true;
  bool _autoListenEnabled = true;

  DateTime? _sttStartTimestamp;
  DateTime? _lastTapTimestamp;

  VoiceService() {
    // Register the 3 core vision skills behind the shared interface
    _intentRouter = IntentRouter(
      registeredSkills: [
        TextReadingSkill(),
        CurrencyRecognitionSkill(),
        ObjectDescriptionSkill(),
      ],
    );
  }

  /// Initializes hardware engines (TTS and SpeechRecognizer) and announces app readiness.
  Future<void> initialize() async {
    try {
      // 1. Initialize and configure Android Text-To-Speech
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(_voiceRate);
      await _tts.setVolume(1.0);
      await _tts.setPitch(_voicePitch);

      _tts.setStartHandler(() {
        _setState(VoiceState.speaking);
      });

      _tts.setCompletionHandler(() {
        _setState(VoiceState.idle);
        if (_autoListenEnabled) {
          unawaited(_resumeListeningAfterSpeech());
        }
      });

      _tts.setErrorHandler((msg) {
        debugPrint('TTS Error: $msg');
        _setState(VoiceState.error);
      });

      _tts.setCancelHandler(() {
        _setState(VoiceState.idle);
      });

      // 2. Initialize Speech-To-Text engine
      final speechAvailable = await _speech.initialize(
        onStatus: _handleSpeechStatus,
        onError: _handleSpeechError,
      );

      if (!speechAvailable) {
        debugPrint('Speech recognition not available on this device');
      }

      _setState(VoiceState.idle);

      // 3. Announce readiness to the user by voice
      await speak(AppStrings.appReady);
    } catch (e, stackTrace) {
      debugPrint('Error initializing VoiceService: $e\n$stackTrace');
      _setState(VoiceState.error);
    }
  }

  /// Primary interaction handler for accessibility:
  /// Tap anywhere triggers listening, or cancels if currently speaking.
  Future<void> handleScreenTap() async {
    // Debounce rapid repeated taps (350ms window)
    final now = DateTime.now();
    if (_lastTapTimestamp != null &&
        now.difference(_lastTapTimestamp!).inMilliseconds < 350) {
      return;
    }
    _lastTapTimestamp = now;

    // RULE: If currently speaking, tap acts as an instant mute/cancel
    if (_state == VoiceState.speaking) {
      await HapticFeedback.heavyImpact();
      await cancelSpeaking();
      return;
    }

    // If currently listening, tap forces immediate completion of current speech
    if (_state == VoiceState.listening) {
      await HapticFeedback.mediumImpact();
      await _speech.stop();
      return;
    }

    // Ignore taps while AI inference is actively calculating
    if (_state == VoiceState.processing) {
      return;
    }

    // Otherwise, initiate voice listening
    await startListening();
  }

  /// Verifies runtime permissions and activates the microphone.
  Future<void> startListening() async {
    if (_speech.isListening) {
      return;
    }

    // 1. Validate Microphone Permission
    final micStatus = await Permission.microphone.status;
    if (!micStatus.isGranted) {
      final requestStatus = await Permission.microphone.request();
      if (requestStatus.isPermanentlyDenied) {
        await speak(AppStrings.errorMicPermanentlyDenied);
        await openAppSettings();
        return;
      }
      if (!requestStatus.isGranted) {
        await speak(AppStrings.errorMicPermissionDenied);
        return;
      }
    }

    // 2. CRITICAL: Stop TTS before enabling STT (prevents acoustic feedback loop)
    await _tts.stop();

    _lastSpokenTranscription = '';
    _sttStartTimestamp = DateTime.now();
    _setState(VoiceState.listening);

    // Tactile confirmation that microphone is open
    await HapticFeedback.heavyImpact();

    try {
      await _speech.listen(
        onResult: _handleSpeechResult,
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
        localeId: 'en_US',
        cancelOnError: true,
        partialResults: false,
      );
    } catch (e) {
      debugPrint('Error starting speech listen: $e');
      _setState(VoiceState.error);
      await speak(AppStrings.errorGenericVoiceFailure);
    }
  }

  Future<void> handleMenuCommand(String command) async {
    final normalizedCommand = command.trim();
    if (normalizedCommand.isEmpty) {
      _setState(VoiceState.error);
      await speak(AppStrings.errorUnrecognizedCommand);
      return;
    }

    if (_state == VoiceState.speaking) {
      await cancelSpeaking();
    }

    if (_speech.isListening) {
      await _speech.stop();
    }

    await _processTranscribedText(normalizedCommand, 0);
  }

  /// Callback when SpeechRecognizer emits recognition results.
  Future<void> _handleSpeechResult(SpeechRecognitionResult result) async {
    if (result.finalResult) {
      final rawSpeech = result.recognizedWords.trim();
      _lastSpokenTranscription = rawSpeech;

      final sttDurationMs = _sttStartTimestamp != null
          ? DateTime.now().difference(_sttStartTimestamp!).inMilliseconds
          : 0;

      // CRITICAL RULE: Pause and stop STT immediately before TTS or routing
      await _speech.stop();
      _setState(VoiceState.processing);
      await HapticFeedback.mediumImpact();

      if (rawSpeech.isEmpty) {
        _setState(VoiceState.error);
        await speak(AppStrings.errorNoSpeechDetected);
        return;
      }

      await _processTranscribedText(rawSpeech, sttDurationMs);
    }
  }

  /// Processes transcribed text through intent router and executes skills.
  Future<void> _processTranscribedText(
    String rawSpeech,
    int sttDurationMs,
  ) async {
    final routingStart = DateTime.now();
    final routingResult = _intentRouter.route(rawSpeech);
    final routingDurationMs =
        DateTime.now().difference(routingStart).inMilliseconds;

    int skillDurationMs = 0;
    String responseMessage = '';
    bool isSuccess = true;

    switch (routingResult.type) {
      case IntentType.skill:
        final skill = routingResult.targetSkill!;
        final skillStart = DateTime.now();

        // Stub/Mock captured image file for milestone 1 scaffolding
        final dummyImageFile = File('simulated_frame.jpg');

        try {
          responseMessage = await skill.handle(dummyImageFile);
          skillDurationMs =
              DateTime.now().difference(skillStart).inMilliseconds;
        } catch (e) {
          isSuccess = false;
          responseMessage =
              'An error occurred while executing ${skill.displayName}. Please try again.';
        }
        break;

      case IntentType.stop:
        responseMessage =
            routingResult.spokenFeedback ?? AppStrings.actionCancelled;
        break;

      case IntentType.help:
        responseMessage =
            routingResult.spokenFeedback ?? AppStrings.helpMessage;
        break;

      case IntentType.unrecognized:
        isSuccess = false;
        responseMessage =
            routingResult.spokenFeedback ?? AppStrings.errorUnrecognizedCommand;
        break;
    }

    _lastAssistantResponse = responseMessage;
    if (isSuccess && routingResult.targetSkill?.id == 'ocr') {
      _lastRecognizedText = responseMessage;
    }

    // Record evaluation benchmarks for academic data & discussion
    TelemetryService.instance.record(
      command: rawSpeech,
      intent: routingResult.targetSkill?.id ?? routingResult.type.name,
      sttDurationMs: sttDurationMs,
      routingDurationMs: routingDurationMs,
      skillDurationMs: skillDurationMs,
      success: isSuccess,
    );

    // CRITICAL: Speak output aloud to user
    await speak(responseMessage);
  }

  void updateVoicePreferences({
    required double rate,
    required double pitch,
    bool feedbackEnabled = true,
    bool autoListenEnabled = true,
  }) {
    _voiceRate = rate.clamp(0.3, 1.0);
    _voicePitch = pitch.clamp(0.5, 2.0);
    _voiceRepliesEnabled = feedbackEnabled;
    _autoListenEnabled = autoListenEnabled;
    unawaited(_tts.setSpeechRate(_voiceRate));
    unawaited(_tts.setPitch(_voicePitch));
  }

  /// Speaks text aloud via TTS, guaranteeing STT is inactive.
  Future<void> speak(String text) async {
    await _speak(text, overrideReplySetting: false);
  }

  /// Speaks an instructional phrase even when spoken replies are disabled.
  Future<void> speakInstruction(String text) async {
    await _speak(text, overrideReplySetting: true);
  }

  Future<void> _speak(
    String text, {
    required bool overrideReplySetting,
  }) async {
    if (_speech.isListening) {
      await _speech.stop();
    }
    _lastAssistantResponse = text;
    if (!_voiceRepliesEnabled && !overrideReplySetting) {
      _setState(VoiceState.idle);
      if (_autoListenEnabled) {
        unawaited(_resumeListeningAfterSpeech());
      }
      return;
    }
    _setState(VoiceState.speaking);
    await _tts.setSpeechRate(_voiceRate);
    await _tts.setPitch(_voicePitch);
    await _tts.speak(text);
  }

  Future<void> _resumeListeningAfterSpeech() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (_state == VoiceState.idle && !_speech.isListening) {
      await startListening();
    }
  }

  /// Immediately interrupts speech synthesis.
  Future<void> cancelSpeaking() async {
    await _tts.stop();
    _setState(VoiceState.idle);
  }

  void _handleSpeechStatus(String status) {
    debugPrint('Speech status changed: $status');
    if ((status == 'done' || status == 'notListening') &&
        _state == VoiceState.listening &&
        _lastSpokenTranscription.isEmpty) {
      // Speech timed out without detecting words
      _setState(VoiceState.error);
      speak(AppStrings.errorNoSpeechDetected);
    }
  }

  void _handleSpeechError(SpeechRecognitionError error) {
    debugPrint(
        'Speech error: ${error.errorMsg} (permanent: ${error.permanent})');
    if (_state == VoiceState.listening) {
      _setState(VoiceState.error);
      speak(AppStrings.errorNoSpeechDetected);
    }
  }

  void _setState(VoiceState newState) {
    if (_state != newState) {
      _state = newState;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    super.dispose();
  }
}
