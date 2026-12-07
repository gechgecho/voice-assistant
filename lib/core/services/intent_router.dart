import '../constants/app_strings.dart';
import '../skills/vision_skill.dart';

enum IntentType {
  skill,
  help,
  stop,
  unrecognized,
}

class RoutingResult {
  final IntentType type;
  final VisionSkill? targetSkill;
  final String? spokenFeedback;
  final String normalizedQuery;

  const RoutingResult({
    required this.type,
    this.targetSkill,
    this.spokenFeedback,
    required this.normalizedQuery,
  });
}

/// Offline, deterministic intent classifier.
///
/// Maps raw transcribed speech to specific vision skills or system commands.
/// Avoids external cloud NLU APIs to guarantee 100% offline functionality
/// and sub-millisecond routing latency on embedded mobile hardware.
class IntentRouter {
  final List<VisionSkill> _registeredSkills;

  IntentRouter({required List<VisionSkill> registeredSkills})
      : _registeredSkills = registeredSkills;

  static const List<String> _stopKeywords = [
    'stop',
    'cancel',
    'quiet',
    'shut up',
    'silence',
    'halt',
  ];

  static const List<String> _helpKeywords = [
    'help',
    'what can i do',
    'what can i say',
    'instructions',
    'options',
    'commands',
  ];

  RoutingResult route(String rawInput) {
    final query = rawInput.trim().toLowerCase();

    if (query.isEmpty) {
      return RoutingResult(
        type: IntentType.unrecognized,
        spokenFeedback: AppStrings.errorNoSpeechDetected,
        normalizedQuery: query,
      );
    }

    // 1. Check for cancellation / stop intents
    for (final stopWord in _stopKeywords) {
      if (query.contains(stopWord)) {
        return RoutingResult(
          type: IntentType.stop,
          spokenFeedback: AppStrings.actionCancelled,
          normalizedQuery: query,
        );
      }
    }

    // 2. Check for help / instructions intents
    for (final helpWord in _helpKeywords) {
      if (query.contains(helpWord)) {
        return RoutingResult(
          type: IntentType.help,
          spokenFeedback: AppStrings.helpMessage,
          normalizedQuery: query,
        );
      }
    }

    // 3. Match against registered vision skills using keyword scoring
    VisionSkill? bestMatchSkill;
    int maxMatchCount = 0;

    for (final skill in _registeredSkills) {
      int currentMatches = 0;
      for (final keyword in skill.triggerKeywords) {
        // Regex word boundary matching to prevent substring false-positives
        final pattern = RegExp(r'\b' + RegExp.escape(keyword) + r'\b');
        if (pattern.hasMatch(query)) {
          currentMatches++;
        }
      }

      if (currentMatches > maxMatchCount) {
        maxMatchCount = currentMatches;
        bestMatchSkill = skill;
      }
    }

    if (bestMatchSkill != null && maxMatchCount > 0) {
      return RoutingResult(
        type: IntentType.skill,
        targetSkill: bestMatchSkill,
        normalizedQuery: query,
      );
    }

    // 4. Fallback for unrecognized intent
    return RoutingResult(
      type: IntentType.unrecognized,
      spokenFeedback:
          "I heard '$rawInput', but I don't know that command. You can say 'Read text', 'Check currency', or 'Describe objects'.",
      normalizedQuery: query,
    );
  }
}
