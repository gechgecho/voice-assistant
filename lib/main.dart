import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'core/services/voice_service.dart';
import 'ui/menu_pages.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(VoiceVisionApp(voiceService: VoiceService()));
}

class VoiceVisionApp extends StatelessWidget {
  final VoiceService voiceService;

  const VoiceVisionApp({super.key, required this.voiceService});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF9A5A3A);

    return MaterialApp(
      title: 'Visual Navigator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F5F2),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F5F2),
          foregroundColor: Color(0xFF4E342E),
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: MicrophoneScreen(voiceService: voiceService),
    );
  }
}

enum _MicPhase { idle, starting, listening, responding }

class MicrophoneScreen extends StatefulWidget {
  final VoiceService voiceService;

  const MicrophoneScreen({super.key, required this.voiceService});

  @override
  State<MicrophoneScreen> createState() => _MicrophoneScreenState();
}

class _MicrophoneScreenState extends State<MicrophoneScreen> {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  AppThemeSettings _settings = const AppThemeSettings();
  int _selectedDestination = 0;
  _MicPhase _phase = _MicPhase.idle;
  String _recognizedText = '';
  String _lastAssistantResponse = '';
  String? _statusOverride;
  bool _speechInitialized = false;
  bool _speechAvailable = false;
  bool _ttsReady = false;
  bool _finishing = false;
  Timer? _statusTimer;
  late final Future<void> _ttsInitialization;

  static const List<_SkillAction> _leftSkills = [
    _SkillAction(
      title: 'READ TEXT',
      icon: Icons.document_scanner_outlined,
      semanticLabel: 'Read text from a document',
      command: 'Read text',
    ),
    _SkillAction(
      title: 'CURRENCY',
      icon: Icons.payments_outlined,
      semanticLabel: 'Identify currency',
      command: 'Check currency',
    ),
    _SkillAction(
      title: 'IDENTIFY',
      icon: Icons.center_focus_strong_outlined,
      semanticLabel: 'Identify objects in front of you',
      command: 'Describe objects',
    ),
  ];

  static const List<_SkillAction> _rightSkills = [
    _SkillAction(
      title: 'DESCRIBE',
      icon: Icons.visibility_outlined,
      semanticLabel: 'Describe the scene',
      command: 'Describe objects',
    ),
    _SkillAction(
      title: 'OBJECT FINDER',
      icon: Icons.search_rounded,
      semanticLabel: 'Find an object in the scene',
      command: 'Find object',
    ),
    _SkillAction(
      title: 'NAVIGATION',
      icon: Icons.navigation_outlined,
      semanticLabel: 'Describe the surroundings for navigation',
      command: 'Describe surroundings',
    ),
  ];

  AppColorTheme get _theme => _settings.colorTheme;
  Color get _copper => _theme.accent;
  Color get _ink => _theme.foreground;
  Color get _muted => _theme.mutedForeground;
  Color get _line => _theme.border;

  @override
  void initState() {
    super.initState();
    _ttsInitialization = _initializeTts();
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    unawaited(_speech.stop());
    unawaited(_tts.stop());
    widget.voiceService.dispose();
    super.dispose();
  }

  Future<void> _initializeTts() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(_settings.voiceRate);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);
      _ttsReady = true;
    } catch (error, stackTrace) {
      debugPrint('Could not initialize text-to-speech: $error\n$stackTrace');
      if (mounted) {
        setState(() {
          _statusOverride = 'Text-to-speech is unavailable on this device.';
        });
      }
    }
  }

  void _updateSettings(AppThemeSettings settings) {
    setState(() => _settings = settings);
    unawaited(_tts.setSpeechRate(settings.voiceRate));
    unawaited(_tts.setPitch(settings.voicePitch));
    widget.voiceService.updateVoicePreferences(
      rate: settings.voiceRate,
      pitch: settings.voicePitch,
      feedbackEnabled: settings.feedbackEnabled,
      autoListenEnabled: settings.autoListenEnabled,
    );
  }

  Future<void> _onMicPressed() async {
    if (_phase == _MicPhase.listening) {
      await _finishListening();
      return;
    }
    if (_phase != _MicPhase.idle) return;

    setState(() {
      _phase = _MicPhase.starting;
      _recognizedText = '';
      _statusOverride = null;
    });

    await _beginListening();
  }

  Future<void> _beginListening() async {
    try {
      await _ttsInitialization;

      final permission = await Permission.microphone.status;
      final permissionResult = permission.isGranted
          ? permission
          : await Permission.microphone.request();
      if (!permissionResult.isGranted) {
        final message = permissionResult.isPermanentlyDenied
            ? 'Microphone permission is blocked. Enable it in app settings, then try again.'
            : 'Microphone permission is required. Allow microphone access and try again.';
        await _speakAndReturnToIdle(message);
        return;
      }

      if (!_speechInitialized) {
        _speechAvailable = await _speech.initialize(
          onStatus: _onSpeechStatus,
          onError: _onSpeechError,
        );
        _speechInitialized = _speechAvailable;
      }
      if (!_speechAvailable) {
        await _speakAndReturnToIdle(
          'Speech recognition is unavailable. Check your microphone and try again.',
        );
        return;
      }

      _finishing = false;
      setState(() {
        _phase = _MicPhase.listening;
        _statusOverride = null;
      });

      await _speech.listen(
        onResult: _onSpeechResult,
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
          localeId: 'en_US',
          cancelOnError: true,
          partialResults: true,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Could not start speech recognition: $error\n$stackTrace');
      await _stopAndSpeak(
        'I could not start the microphone. Check microphone permission and try again.',
      );
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted || (_phase != _MicPhase.listening && !_finishing)) return;

    setState(() {
      _recognizedText = result.recognizedWords.trim();
    });

    if (result.finalResult && !_finishing) {
      unawaited(_finishListening());
    }
  }

  void _onSpeechStatus(String status) {
    if (!mounted || _phase != _MicPhase.listening) return;
    if (status == 'done' || status == 'notListening') {
      _statusTimer?.cancel();
      _statusTimer = Timer(
        const Duration(milliseconds: 300),
        () => unawaited(_finishListening()),
      );
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!mounted || _phase != _MicPhase.listening) return;

    final code = error.errorMsg.toLowerCase();
    if (code.contains('no_match') || code.contains('speech_timeout')) {
      unawaited(_finishListening());
    } else {
      unawaited(
        _stopAndSpeak(
          'I could not access the microphone. Check microphone permission and try again.',
        ),
      );
    }
  }

  Future<void> _finishListening() async {
    if (_phase != _MicPhase.listening || _finishing) return;
    _finishing = true;
    _statusTimer?.cancel();

    setState(() {
      _phase = _MicPhase.responding;
      _statusOverride = 'Preparing your response...';
    });

    String? failureMessage;
    try {
      await _speech.stop();
      final words = _recognizedText.trim();
      final response = words.isEmpty
          ? "I didn't hear anything. Please try again."
          : 'I heard you say: $words. I am not trained to understand you yet.';
      _lastAssistantResponse = response;
      await _speak(response);
    } catch (error, stackTrace) {
      debugPrint(
          'Could not finish the microphone interaction: $error\n$stackTrace');
      if (_ttsReady) {
        try {
          await _speak(
            'I had trouble completing that. Please tap the microphone and try again.',
          );
        } catch (speechError, speechStackTrace) {
          debugPrint(
            'Could not speak the recovery message: '
            '$speechError\n$speechStackTrace',
          );
          failureMessage = 'I could not speak the response. Please try again.';
        }
      } else {
        failureMessage = 'Text-to-speech is unavailable on this device.';
      }
    } finally {
      _finishing = false;
      if (mounted) {
        setState(() {
          _phase = _MicPhase.idle;
          _statusOverride = failureMessage;
        });
      }
    }
  }

  Future<void> _stopAndSpeak(String message) async {
    if (_phase == _MicPhase.responding) return;
    _finishing = true;
    _statusTimer?.cancel();
    String? failureMessage;
    if (mounted) {
      setState(() {
        _phase = _MicPhase.responding;
        _statusOverride = 'Preparing your response...';
      });
    }

    try {
      await _speech.stop();
      _lastAssistantResponse = message;
      await _speak(message);
    } catch (error, stackTrace) {
      debugPrint('Could not report microphone error: $error\n$stackTrace');
      failureMessage = _ttsReady
          ? 'Could not speak the microphone error. Please try again.'
          : 'Text-to-speech is unavailable on this device.';
    } finally {
      _finishing = false;
      if (mounted) {
        setState(() {
          _phase = _MicPhase.idle;
          _statusOverride = failureMessage;
        });
      }
    }
  }

  Future<void> _speakAndReturnToIdle(String message) async {
    String? failureMessage;
    if (mounted) {
      setState(() {
        _phase = _MicPhase.responding;
        _statusOverride = 'Preparing your response...';
      });
    }
    try {
      _lastAssistantResponse = message;
      await _speak(message);
    } catch (error, stackTrace) {
      debugPrint('Could not speak microphone message: $error\n$stackTrace');
      failureMessage = _ttsReady
          ? 'Could not speak the microphone message. Please try again.'
          : 'Text-to-speech is unavailable on this device.';
    } finally {
      if (mounted) {
        setState(() {
          _phase = _MicPhase.idle;
          _statusOverride = failureMessage;
        });
      }
    }
  }

  Future<void> _speak(String message) async {
    if (!_ttsReady) {
      throw StateError('Text-to-speech is not available.');
    }
    if (_speech.isListening) {
      await _speech.stop();
    }
    await _tts.speak(message);
  }

  Future<void> _speakInstruction(String text) async {
    await _ttsInitialization;
    await _speak(text);
  }

  Future<void> _runSkill(String command) async {
    await widget.voiceService.handleMenuCommand(command);
    if (!mounted) return;
    setState(() {
      _lastAssistantResponse = widget.voiceService.lastAssistantResponse;
    });
  }

  String get _statusText {
    final override = _statusOverride;
    if (override != null) return override;
    return switch (_phase) {
      _MicPhase.idle => 'TAP TO SPEAK',
      _MicPhase.starting => 'Starting microphone...',
      _MicPhase.listening => 'Listening... Speak now',
      _MicPhase.responding => 'Speaking...',
    };
  }

  void _onDestinationSelected(int index) {
    setState(() => _selectedDestination = index);
  }

  void _showMenuPage(String page) {
    if (page == 'Settings') {
      setState(() => _selectedDestination = 3);
      return;
    }

    final isHistory = page == 'History';
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isHistory ? 'Conversation history' : page),
        content: Text(
          isHistory
              ? 'You said: ${_recognizedText.isEmpty ? 'Nothing yet' : _recognizedText}\n\n'
                  'Assistant replied: ${_lastAssistantResponse.isEmpty ? 'Nothing yet' : _lastAssistantResponse}'
              : 'Tap the microphone to speak, or choose a skill tile. The assistant will speak its response aloud.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _theme;
    final brightness = theme.background.computeLuminance() > 0.5
        ? Brightness.light
        : Brightness.dark;
    final content = switch (_selectedDestination) {
      1 => ExploreSkillsPage(
          settings: _settings,
          onSettingsChanged: _updateSettings,
          onSpeakCommand: _speakInstruction,
        ),
      2 => LibraryPage(
          lastRecognizedText: widget.voiceService.lastRecognizedText,
          settings: _settings,
          onSpeakText: _speakInstruction,
        ),
      3 => SettingsPage(
          voiceService: widget.voiceService,
          settings: _settings,
          onChanged: _updateSettings,
        ),
      _ => _buildHomeContent(),
    };

    return Theme(
      data: ThemeData(
        useMaterial3: true,
        brightness: brightness,
        scaffoldBackgroundColor: theme.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: theme.accent,
          brightness: brightness,
          surface: theme.surface,
        ).copyWith(
          primary: theme.accent,
          onPrimary: theme.buttonForeground,
          onSurface: theme.foreground,
          onSurfaceVariant: theme.mutedForeground,
          outline: theme.border,
        ),
      ),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(_settings.fontScale),
        ),
        child: Scaffold(
          appBar: _selectedDestination < 2
              ? AppBar(
                  title: Text(
                    _selectedDestination == 1
                        ? 'Explore Skills'
                        : 'VISUAL NAVIGATOR',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  actions: [
                    PopupMenuButton<String>(
                      tooltip: 'Open menu',
                      icon: const Icon(
                        Icons.more_vert,
                        semanticLabel: 'More options',
                      ),
                      onSelected: _showMenuPage,
                      itemBuilder: (context) => [
                        _menuItem(Icons.history, 'History'),
                        _menuItem(Icons.help_outline, 'Help'),
                        _menuItem(Icons.settings_outlined, 'Settings'),
                      ],
                    ),
                  ],
                )
              : null,
          body: content,
          bottomNavigationBar: NavigationBar(
            height: 66,
            backgroundColor: theme.surface,
            indicatorColor: theme.accent.withAlpha(28),
            selectedIndex: _selectedDestination,
            onDestinationSelected: _onDestinationSelected,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined, semanticLabel: 'Home'),
                selectedIcon: Icon(Icons.home, semanticLabel: 'Home'),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined, semanticLabel: 'Explore'),
                selectedIcon: Icon(Icons.explore, semanticLabel: 'Explore'),
                label: 'Explore',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.local_library_outlined,
                  semanticLabel: 'Library',
                ),
                selectedIcon: Icon(
                  Icons.local_library,
                  semanticLabel: 'Library',
                ),
                label: 'Library',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined, semanticLabel: 'Settings'),
                selectedIcon: Icon(Icons.settings, semanticLabel: 'Settings'),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ASSISTANT HUB',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _ink,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 6),
            Expanded(flex: 4, child: _buildMicrophone()),
            const SizedBox(height: 8),
            Expanded(flex: 5, child: _buildSkillGrid()),
            const SizedBox(height: 8),
            Flexible(flex: 2, child: _buildConversationFeed()),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(IconData icon, String label) {
    return PopupMenuItem<String>(
      value: label,
      child: Row(
        children: [
          Semantics(label: label, child: Icon(icon, size: 20)),
          const SizedBox(width: 12),
          Text(label),
        ],
      ),
    );
  }

  Widget _buildMicrophone() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final diameter = math.min(
          150.0,
          math.min(constraints.maxWidth * 0.48, constraints.maxHeight * 0.68),
        );
        final isListening = _phase == _MicPhase.listening;

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Semantics(
              button: true,
              label: isListening ? 'Stop listening' : 'Tap to speak',
              child: Material(
                color: _theme.surface,
                shape: const CircleBorder(),
                elevation: 3,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _phase == _MicPhase.idle || isListening
                      ? _onMicPressed
                      : null,
                  child: Container(
                    width: diameter,
                    height: diameter,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isListening ? Colors.redAccent : _copper,
                        width: isListening ? 4 : 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isListening ? Icons.mic : Icons.mic_none,
                          size: diameter * 0.43,
                          color: isListening ? Colors.redAccent : _copper,
                          semanticLabel:
                              isListening ? 'Listening' : 'Microphone',
                        ),
                        if (isListening)
                          const Text(
                            '● ● ●',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                              letterSpacing: 3,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _phase == _MicPhase.idle ? 'TAP TO SPEAK' : _statusText,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isListening ? Colors.redAccent : _ink,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSkillGrid() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _buildSkillColumn(_leftSkills)),
        const SizedBox(width: 8),
        Expanded(child: _buildSkillColumn(_rightSkills)),
      ],
    );
  }

  Widget _buildSkillColumn(List<_SkillAction> skills) {
    return Column(
      children: [
        for (var index = 0; index < skills.length; index++) ...[
          if (index > 0) const SizedBox(height: 7),
          Expanded(child: _buildSkillTile(skills[index])),
        ],
      ],
    );
  }

  Widget _buildSkillTile(_SkillAction skill) {
    return Semantics(
      button: true,
      label: skill.semanticLabel,
      child: Material(
        color: _theme.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => unawaited(_runSkill(skill.command)),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _line),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  skill.icon,
                  color: _copper,
                  size: 23,
                  semanticLabel: skill.semanticLabel,
                ),
                const SizedBox(height: 3),
                Text(
                  skill.title,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConversationFeed() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: _theme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'CONVERSATION FEED',
            maxLines: 1,
            style: TextStyle(
              color: _copper,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 3),
          Expanded(
            child: _conversationRow(
              label: 'YOU',
              value: _recognizedText.isEmpty
                  ? 'Waiting for speech'
                  : _recognizedText,
            ),
          ),
          Divider(height: 4, color: _line),
          Expanded(
            child: _conversationRow(
              label: 'ASSISTANT',
              value: _lastAssistantResponse.isEmpty
                  ? 'Waiting for a response'
                  : _lastAssistantResponse,
            ),
          ),
        ],
      ),
    );
  }

  Widget _conversationRow({required String label, required String value}) {
    return Row(
      children: [
        SizedBox(
          width: 65,
          child: Text(
            label,
            style: TextStyle(
              color: _muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _ink,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _SkillAction {
  final String title;
  final IconData icon;
  final String semanticLabel;
  final String command;

  const _SkillAction({
    required this.title,
    required this.icon,
    required this.semanticLabel,
    required this.command,
  });
}
