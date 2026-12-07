import 'dart:async';

import 'package:flutter/material.dart';

import '../core/services/voice_service.dart';

class AppColorTheme {
  final String name;
  final Color background;
  final Color surface;
  final Color accent;
  final Color foreground;
  final Color mutedForeground;
  final Color border;
  final Color buttonForeground;

  const AppColorTheme({
    required this.name,
    required this.background,
    required this.surface,
    required this.accent,
    required this.foreground,
    required this.mutedForeground,
    required this.border,
    required this.buttonForeground,
  });

  static const AppColorTheme midnight = AppColorTheme(
    name: 'Midnight',
    background: Color(0xFF000000),
    surface: Color(0xFF1E1E1E),
    accent: Color(0xFFFFD600),
    foreground: Color(0xFFFFFFFF),
    mutedForeground: Color(0xFFBDBDBD),
    border: Color(0xFF616161),
    buttonForeground: Color(0xFF000000),
  );

  static const AppColorTheme copper = AppColorTheme(
    name: 'Copper',
    background: Color(0xFFF7F5F2),
    surface: Color(0xFFFFFFFF),
    accent: Color(0xFF9A5A3A),
    foreground: Color(0xFF4E342E),
    mutedForeground: Color(0xFF81746D),
    border: Color(0xFFE9E2DC),
    buttonForeground: Color(0xFFFFFFFF),
  );

  static const List<AppColorTheme> presets = [
    copper,
    midnight,
    AppColorTheme(
      name: 'Light',
      background: Color(0xFFF4F6FA),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF155EEF),
      foreground: Color(0xFF172033),
      mutedForeground: Color(0xFF586174),
      border: Color(0xFFD4D9E2),
      buttonForeground: Color(0xFFFFFFFF),
    ),
    AppColorTheme(
      name: 'Ocean',
      background: Color(0xFF061B2B),
      surface: Color(0xFF102C40),
      accent: Color(0xFF35D6E8),
      foreground: Color(0xFFEAFBFF),
      mutedForeground: Color(0xFFAAC5D0),
      border: Color(0xFF31566A),
      buttonForeground: Color(0xFF061B2B),
    ),
    AppColorTheme(
      name: 'Forest',
      background: Color(0xFF102019),
      surface: Color(0xFF1D3327),
      accent: Color(0xFF8FE3A1),
      foreground: Color(0xFFF0FFF3),
      mutedForeground: Color(0xFFB5C9B9),
      border: Color(0xFF45664F),
      buttonForeground: Color(0xFF102019),
    ),
    AppColorTheme(
      name: 'Plum',
      background: Color(0xFF1C1424),
      surface: Color(0xFF2C2038),
      accent: Color(0xFFD6A8FF),
      foreground: Color(0xFFFAF1FF),
      mutedForeground: Color(0xFFC7B6D1),
      border: Color(0xFF604B70),
      buttonForeground: Color(0xFF1C1424),
    ),
  ];
}

class AppThemeSettings {
  final AppColorTheme colorTheme;
  final double fontScale;
  final double voiceRate;
  final double voicePitch;
  final bool feedbackEnabled;
  final bool autoListenEnabled;

  const AppThemeSettings({
    this.colorTheme = AppColorTheme.copper,
    this.fontScale = 1.0,
    this.voiceRate = 0.5,
    this.voicePitch = 1.0,
    this.feedbackEnabled = true,
    this.autoListenEnabled = true,
  });

  AppThemeSettings copyWith({
    AppColorTheme? colorTheme,
    double? fontScale,
    double? voiceRate,
    double? voicePitch,
    bool? feedbackEnabled,
    bool? autoListenEnabled,
  }) {
    return AppThemeSettings(
      colorTheme: colorTheme ?? this.colorTheme,
      fontScale: fontScale ?? this.fontScale,
      voiceRate: voiceRate ?? this.voiceRate,
      voicePitch: voicePitch ?? this.voicePitch,
      feedbackEnabled: feedbackEnabled ?? this.feedbackEnabled,
      autoListenEnabled: autoListenEnabled ?? this.autoListenEnabled,
    );
  }
}

class ExploreSkillsPage extends StatelessWidget {
  final AppThemeSettings settings;
  final ValueChanged<AppThemeSettings> onSettingsChanged;
  final Future<void> Function(String command) onSpeakCommand;

  const ExploreSkillsPage({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
    required this.onSpeakCommand,
  });

  static const List<_ExploreSkill> _skills = [
    _ExploreSkill(
      name: 'Read Text',
      command: 'Read text',
      description: 'Read printed text such as a page, label, or sign aloud.',
      icon: Icons.document_scanner_outlined,
    ),
    _ExploreSkill(
      name: 'Currency',
      command: 'Check currency',
      description: 'Identify a banknote and hear its denomination.',
      icon: Icons.payments_outlined,
    ),
    _ExploreSkill(
      name: 'Identify',
      command: 'Describe objects',
      description: 'Hear a description of objects in front of you.',
      icon: Icons.center_focus_strong_outlined,
    ),
    _ExploreSkill(
      name: 'Describe',
      command: 'Describe what you see',
      description: 'Ask for a spoken description of the current scene.',
      icon: Icons.visibility_outlined,
    ),
    _ExploreSkill(
      name: 'Object Finder',
      command: 'Find an object',
      description:
          'Use the object-description skill to help locate an item in the scene.',
      icon: Icons.search_rounded,
    ),
    _ExploreSkill(
      name: 'Navigation',
      command: 'Describe my surroundings',
      description: 'Hear a description of nearby surroundings for orientation.',
      icon: Icons.navigation_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = settings.colorTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Choose a skill to hear its voice command.',
          style: TextStyle(color: theme.mutedForeground),
        ),
        const SizedBox(height: 12),
        for (final skill in _skills) ...[
          _ExploreSkillCard(
            skill: skill,
            theme: theme,
            onTap: () => unawaited(onSpeakCommand(skill.command)),
          ),
          const SizedBox(height: 10),
        ],
        _DashboardCard(
          title: 'Voice Settings',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Speech rate'),
                  Text('${settings.voiceRate.toStringAsFixed(2)}x'),
                ],
              ),
              Slider(
                value: settings.voiceRate,
                min: 0.3,
                max: 1.0,
                divisions: 14,
                activeColor: theme.accent,
                onChanged: (value) => onSettingsChanged(
                  settings.copyWith(voiceRate: value),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExploreSkill {
  final String name;
  final String command;
  final String description;
  final IconData icon;

  const _ExploreSkill({
    required this.name,
    required this.command,
    required this.description,
    required this.icon,
  });
}

class _ExploreSkillCard extends StatelessWidget {
  final _ExploreSkill skill;
  final AppColorTheme theme;
  final VoidCallback onTap;

  const _ExploreSkillCard({
    required this.skill,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          '${skill.name}. ${skill.description} Voice command: ${skill.command}. Tap to hear the command.',
      child: Material(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.accent.withAlpha(24),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    skill.icon,
                    size: 34,
                    color: theme.accent,
                    semanticLabel: skill.name,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        skill.name,
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        skill.description,
                        style: TextStyle(color: theme.mutedForeground),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Voice command: "${skill.command}"',
                        style: TextStyle(
                          color: theme.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.volume_up_outlined,
                    color: theme.accent,
                    semanticLabel: 'Hear ${skill.command}',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LibraryPage extends StatelessWidget {
  final String lastRecognizedText;
  final AppThemeSettings settings;
  final Future<void> Function(String text) onSpeakText;

  const LibraryPage({
    super.key,
    required this.lastRecognizedText,
    required this.settings,
    required this.onSpeakText,
  });

  static const List<_SavedScan> _savedScans = [
    _SavedScan(
      name: '50 Birr Note',
      description: 'Currency scan · Sample',
      text: '50 Ethiopian Birr note.',
      icon: Icons.payments_outlined,
    ),
    _SavedScan(
      name: 'Medicine Label',
      description: 'Medicine label · Sample',
      text: 'Take one tablet twice daily after meals.',
      icon: Icons.medication_outlined,
    ),
    _SavedScan(
      name: 'Emergency Exit Sign',
      description: 'Text scan · Sample',
      text: 'Emergency Exit. Keep clear at all times.',
      icon: Icons.document_scanner_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = settings.colorTheme;
    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: theme.background,
        foregroundColor: theme.accent,
        title: const Text('My Library'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Saved scans',
            style: TextStyle(
              color: theme.foreground,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          for (final scan in _savedScans) ...[
            _SavedScanCard(
              scan: scan,
              theme: theme,
              onTap: () => unawaited(onSpeakText(scan.text)),
            ),
            const SizedBox(height: 12),
          ],
          _DashboardCard(
            title: 'Saved Text',
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    lastRecognizedText.isEmpty
                        ? 'No text has been read yet. Use Read Text to scan a label or page.'
                        : lastRecognizedText,
                    style: TextStyle(
                      color: theme.foreground,
                      fontSize: 18,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: theme.surface,
                  child: IconButton(
                    tooltip: 'Speak saved text',
                    onPressed: lastRecognizedText.isEmpty
                        ? null
                        : () => unawaited(onSpeakText(lastRecognizedText)),
                    icon: Icon(
                      Icons.volume_up_outlined,
                      semanticLabel: 'Speak saved text',
                    ),
                    color: theme.accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedScan {
  final String name;
  final String description;
  final String text;
  final IconData icon;

  const _SavedScan({
    required this.name,
    required this.description,
    required this.text,
    required this.icon,
  });
}

class _SavedScanCard extends StatelessWidget {
  final _SavedScan scan;
  final AppColorTheme theme;
  final VoidCallback onTap;

  const _SavedScanCard({
    required this.scan,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${scan.name}. ${scan.text} Tap to hear saved text.',
      child: Material(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.accent.withAlpha(24),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    scan.icon,
                    size: 34,
                    color: theme.accent,
                    semanticLabel: scan.name,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        scan.name,
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        scan.description,
                        style: TextStyle(
                          color: theme.mutedForeground,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        scan.text,
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: 16,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.volume_up_outlined,
                  color: theme.accent,
                  semanticLabel: 'Play ${scan.name}',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  final VoiceService voiceService;
  final AppThemeSettings settings;
  final ValueChanged<AppThemeSettings> onChanged;

  const SettingsPage({
    super.key,
    required this.voiceService,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = settings.colorTheme;
    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: theme.background,
        foregroundColor: theme.accent,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _DashboardCard(
            title: 'Theme',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose an app theme',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 12),
                ...AppColorTheme.presets.map((preset) {
                  final selected = preset.name == theme.name;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: preset.surface,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onChanged(
                          settings.copyWith(colorTheme: preset),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected ? preset.accent : preset.border,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: preset.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  preset.name,
                                  style: TextStyle(
                                    color: preset.foreground,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (selected)
                                Icon(Icons.check_circle, color: preset.accent),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          _DashboardCard(
            title: 'Text',
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Font scale'),
                    Text('${settings.fontScale.toStringAsFixed(1)}x'),
                  ],
                ),
                Slider(
                  value: settings.fontScale,
                  min: 0.9,
                  max: 1.4,
                  divisions: 10,
                  activeColor: theme.accent,
                  onChanged: (value) =>
                      onChanged(settings.copyWith(fontScale: value)),
                ),
              ],
            ),
          ),
          _DashboardCard(
            title: 'Voice',
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Speed'),
                    Text(settings.voiceRate.toStringAsFixed(2)),
                  ],
                ),
                Slider(
                  value: settings.voiceRate,
                  min: 0.3,
                  max: 1.0,
                  divisions: 14,
                  activeColor: theme.accent,
                  onChanged: (value) {
                    final next = settings.copyWith(voiceRate: value);
                    voiceService.updateVoicePreferences(
                      rate: next.voiceRate,
                      pitch: next.voicePitch,
                      feedbackEnabled: next.feedbackEnabled,
                      autoListenEnabled: next.autoListenEnabled,
                    );
                    onChanged(next);
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Pitch'),
                    Text(settings.voicePitch.toStringAsFixed(2)),
                  ],
                ),
                Slider(
                  value: settings.voicePitch,
                  min: 0.5,
                  max: 2.0,
                  divisions: 30,
                  activeColor: theme.accent,
                  onChanged: (value) {
                    final next = settings.copyWith(voicePitch: value);
                    voiceService.updateVoicePreferences(
                      rate: next.voiceRate,
                      pitch: next.voicePitch,
                      feedbackEnabled: next.feedbackEnabled,
                      autoListenEnabled: next.autoListenEnabled,
                    );
                    onChanged(next);
                  },
                ),
              ],
            ),
          ),
          _DashboardCard(
            title: 'Behavior',
            child: Column(
              children: [
                Material(
                  color: theme.surface,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: settings.feedbackEnabled,
                    activeThumbColor: theme.accent,
                    title: const Text('Voice replies'),
                    subtitle: const Text('Speak every response aloud'),
                    onChanged: (value) =>
                        onChanged(settings.copyWith(feedbackEnabled: value)),
                  ),
                ),
                Material(
                  color: theme.surface,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: settings.autoListenEnabled,
                    activeThumbColor: theme.accent,
                    title: const Text('Auto listen'),
                    subtitle:
                        const Text('Resume listening after speech finishes'),
                    onChanged: (value) => onChanged(
                      settings.copyWith(autoListenEnabled: value),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HistoryPage extends StatelessWidget {
  final VoiceService voiceService;
  final AppThemeSettings settings;

  const HistoryPage({
    super.key,
    required this.voiceService,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final transcript = voiceService.lastSpokenTranscription.isEmpty
        ? '(No recent speech yet)'
        : voiceService.lastSpokenTranscription;
    final response = voiceService.lastAssistantResponse.isEmpty
        ? '(No recent assistant reply)'
        : voiceService.lastAssistantResponse;

    final theme = settings.colorTheme;
    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: theme.background,
        foregroundColor: theme.accent,
        title: const Text('History'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DashboardCard(
              title: 'Last input',
              child: Text(
                transcript,
                style: TextStyle(color: theme.foreground, fontSize: 18),
              ),
            ),
            const SizedBox(height: 16),
            _DashboardCard(
              title: 'Last response',
              child: Text(
                response,
                style: TextStyle(color: theme.accent, fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HelpPage extends StatelessWidget {
  final AppThemeSettings settings;

  const HelpPage({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final commands = [
      'Read text',
      'Currency',
      'Describe',
      'Stop',
      'Help',
    ];

    final theme = settings.colorTheme;
    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: theme.background,
        foregroundColor: theme.accent,
        title: const Text('Help'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Available commands',
              style: TextStyle(
                color: theme.foreground,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ...commands.map(
              (command) => _DashboardCard(
                title: command,
                child: Text(
                  'Tap this command or say it aloud to activate the skill.',
                  style: TextStyle(color: theme.mutedForeground),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _DashboardCard({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              letterSpacing: 1.2,
              color: theme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
