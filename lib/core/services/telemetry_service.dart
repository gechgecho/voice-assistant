import 'dart:developer' as developer;

/// Telemetry and Performance Evaluation Service.
///
/// Designed specifically for academic evaluation and thesis defense (Results & Discussion).
/// Captures exact timestamps and latencies for each stage of the voice-vision loop:
/// - Speech-to-Text Transcription Latency
/// - Intent Routing Latency
/// - Vision Skill Inference Latency
/// - Text-to-Speech Output Latency
class TelemetryRecord {
  final DateTime timestamp;
  final String rawSpokenCommand;
  final String resolvedIntent;
  final int sttLatencyMs;
  final int routingLatencyMs;
  final int skillLatencyMs;
  final int totalLatencyMs;
  final bool isSuccess;

  const TelemetryRecord({
    required this.timestamp,
    required this.rawSpokenCommand,
    required this.resolvedIntent,
    required this.sttLatencyMs,
    required this.routingLatencyMs,
    required this.skillLatencyMs,
    required this.totalLatencyMs,
    required this.isSuccess,
  });

  @override
  String toString() {
    return 'Telemetry[Intent: $resolvedIntent | STT: ${sttLatencyMs}ms | Route: ${routingLatencyMs}ms | Skill: ${skillLatencyMs}ms | Total: ${totalLatencyMs}ms]';
  }
}

class TelemetryService {
  static final TelemetryService instance = TelemetryService._internal();
  TelemetryService._internal();

  final List<TelemetryRecord> _records = [];
  List<TelemetryRecord> get records => List.unmodifiable(_records);

  void record({
    required String command,
    required String intent,
    required int sttDurationMs,
    required int routingDurationMs,
    required int skillDurationMs,
    required bool success,
  }) {
    final total = sttDurationMs + routingDurationMs + skillDurationMs;
    final record = TelemetryRecord(
      timestamp: DateTime.now(),
      rawSpokenCommand: command,
      resolvedIntent: intent,
      sttLatencyMs: sttDurationMs,
      routingLatencyMs: routingDurationMs,
      skillLatencyMs: skillDurationMs,
      totalLatencyMs: total,
      isSuccess: success,
    );

    _records.add(record);
    developer.log(
      'BENCHMARK: $record',
      name: 'EvaluationMetrics',
    );
  }

  /// Calculates aggregate metrics for academic thesis write-up
  Map<String, double> computeEvaluationSummary() {
    if (_records.isEmpty) return {};

    final totalTrials = _records.length;
    final successfulTrials = _records.where((r) => r.isSuccess).length;
    final avgTotalLatency =
        _records.map((r) => r.totalLatencyMs).reduce((a, b) => a + b) / totalTrials;
    final avgSttLatency =
        _records.map((r) => r.sttLatencyMs).reduce((a, b) => a + b) / totalTrials;
    final avgSkillLatency =
        _records.map((r) => r.skillLatencyMs).reduce((a, b) => a + b) / totalTrials;

    return {
      'totalTrials': totalTrials.toDouble(),
      'accuracyRate': (successfulTrials / totalTrials) * 100.0,
      'avgTotalLatencyMs': avgTotalLatency,
      'avgSttLatencyMs': avgSttLatency,
      'avgSkillLatencyMs': avgSkillLatency,
    };
  }
}
