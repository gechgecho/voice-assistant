import 'package:flutter/material.dart';
import '../core/constants/app_strings.dart';
import '../core/services/voice_service.dart';
import 'menu_pages.dart';

class HomeScreen extends StatefulWidget {
  final VoiceService voiceService;

  const HomeScreen({
    super.key,
    required this.voiceService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<String> _menuItems = [
    'Read text',
    'Currency',
    'Describe',
  ];

  AppThemeSettings _settings = const AppThemeSettings();
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    widget.voiceService.addListener(_onVoiceServiceUpdate);
    widget.voiceService.updateVoicePreferences(
      rate: _settings.voiceRate,
      pitch: _settings.voicePitch,
    );
  }

  void _onVoiceServiceUpdate() {
    if (mounted) setState(() {});
  }

  void _updateSettings(AppThemeSettings newSettings) {
    setState(() {
      _settings = newSettings;
    });
    widget.voiceService.updateVoicePreferences(
      rate: newSettings.voiceRate,
      pitch: newSettings.voicePitch,
    );
  }

  @override
  void dispose() {
    widget.voiceService.removeListener(_onVoiceServiceUpdate);
    super.dispose();
  }

  Color _getStateColor(VoiceState state) {
    switch (state) {
      case VoiceState.listening:
        return const Color(0xFF00E5FF);
      case VoiceState.processing:
        return const Color(0xFFFF9100);
      case VoiceState.speaking:
        return const Color(0xFF76FF03);
      case VoiceState.error:
        return const Color(0xFFFF1744);
      case VoiceState.idle:
      case VoiceState.uninitialized:
        return _settings.colorTheme.accent;
    }
  }

  IconData _getStateIcon(VoiceState state) {
    switch (state) {
      case VoiceState.listening:
        return Icons.mic;
      case VoiceState.processing:
        return Icons.hourglass_top_rounded;
      case VoiceState.speaking:
        return Icons.volume_up_rounded;
      case VoiceState.error:
        return Icons.error_outline_rounded;
      case VoiceState.idle:
      case VoiceState.uninitialized:
        return Icons.mic_none_rounded;
    }
  }

  String _getStateStatusLabel(VoiceState state) {
    switch (state) {
      case VoiceState.listening:
        return 'LISTENING';
      case VoiceState.processing:
        return 'PROCESSING';
      case VoiceState.speaking:
        return 'SPEAKING (TAP TO STOP)';
      case VoiceState.error:
        return 'RETRYING';
      case VoiceState.idle:
        return 'READY';
      case VoiceState.uninitialized:
        return 'INITIALIZING';
    }
  }

  Widget _buildHomeContent() {
    final state = widget.voiceService.state;
    final appTheme = _settings.colorTheme;
    final accentColor = _getStateColor(state);
    final statusLabel = _getStateStatusLabel(state);
    final isListening = state == VoiceState.listening;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(_settings.fontScale)),
      child: Semantics(
        label: AppStrings.mainButtonSemanticLabel,
        button: true,
        liveRegion: true,
        child: InkWell(
          onTap: () => widget.voiceService.handleScreenTap(),
          splashColor: accentColor.withAlpha(77),
          highlightColor: accentColor.withAlpha(38),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Container(
              width: double.infinity,
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height -
                    (MediaQuery.of(context).padding.top +
                        MediaQuery.of(context).padding.bottom +
                        kToolbarHeight +
                        90),
              ),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isListening ? accentColor : appTheme.border,
                  width: isListening ? 5.0 : 2.0,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Column(
                    children: [
                      Text(
                        AppStrings.appTitle.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          letterSpacing: 2.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          color: accentColor,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            color: appTheme.buttonForeground,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: appTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: appTheme.border, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SKILLS',
                          style: TextStyle(
                            color: appTheme.mutedForeground,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: _menuItems.map((item) {
                            final isSelected = widget.voiceService.lastAssistantResponse
                                .toLowerCase()
                                .contains(item.toLowerCase());
                            return ElevatedButton(
                              onPressed: () => widget.voiceService.handleMenuCommand(item),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isSelected ? accentColor : appTheme.background,
                                foregroundColor: isSelected ? appTheme.buttonForeground : accentColor,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                side: BorderSide(color: accentColor, width: 2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                item,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: appTheme.background,
                          border: Border.all(color: accentColor, width: 8),
                          boxShadow: isListening
                              ? [
                                  BoxShadow(
                                    color: accentColor.withAlpha(153),
                                    blurRadius: 30,
                                    spreadRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                        child: Icon(
                          _getStateIcon(state),
                          size: 96,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        state == VoiceState.speaking
                            ? 'Tap to Interrupt'
                            : 'Tap Anywhere to Speak',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: appTheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: appTheme.border, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'YOU SAID:',
                          style: TextStyle(
                            color: appTheme.mutedForeground,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.voiceService.lastSpokenTranscription.isEmpty
                              ? '(Waiting for speech)'
                              : widget.voiceService.lastSpokenTranscription,
                          style: TextStyle(
                            color: appTheme.foreground,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Divider(color: appTheme.border, height: 24),
                        Text(
                          'ASSISTANT REPLIED:',
                          style: TextStyle(
                            color: appTheme.mutedForeground,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.voiceService.lastAssistantResponse.isEmpty
                              ? '(Waiting for command)'
                              : widget.voiceService.lastAssistantResponse,
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appTheme = _settings.colorTheme;
    final accentColor = appTheme.accent;
    final body = switch (_selectedTab) {
      0 => _buildHomeContent(),
      1 => SettingsPage(
          voiceService: widget.voiceService,
          settings: _settings,
          onChanged: _updateSettings,
        ),
      2 => HistoryPage(
          voiceService: widget.voiceService,
          settings: _settings,
        ),
      3 => HelpPage(settings: _settings),
      _ => _buildHomeContent(),
    };

    final isLightTheme = appTheme.background.computeLuminance() > 0.5;
    return Theme(
      data: ThemeData(
        brightness: isLightTheme ? Brightness.light : Brightness.dark,
        scaffoldBackgroundColor: appTheme.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: appTheme.accent,
          brightness: isLightTheme ? Brightness.light : Brightness.dark,
          surface: appTheme.surface,
        ).copyWith(
          primary: appTheme.accent,
          onPrimary: appTheme.buttonForeground,
          onSurface: appTheme.foreground,
          onSurfaceVariant: appTheme.mutedForeground,
          outline: appTheme.border,
        ),
      ),
      child: Scaffold(
        backgroundColor: appTheme.background,
        appBar: AppBar(
          backgroundColor: appTheme.background,
          foregroundColor: accentColor,
          title: const Text('Voice Vision'),
          centerTitle: true,
        ),
        body: body,
        bottomNavigationBar: NavigationBar(
          backgroundColor: appTheme.surface,
          indicatorColor: accentColor.withAlpha(60),
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) => setState(() => _selectedTab = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
            NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: 'History'),
            NavigationDestination(icon: Icon(Icons.help_outline), selectedIcon: Icon(Icons.help), label: 'Help'),
          ],
        ),
      ),
    );
  }
}
