import 'package:flutter_riverpod/flutter_riverpod.dart';

// --- Data Models ---

class PileLogEntry {
  final double
      depth; // Penetration depth or current elevation? User said "Depth (ft)" in log.
  final int blowCount;
  final DateTime timestamp;
  final double stroke; // Calculated stroke for this interval

  PileLogEntry({
    required this.depth,
    required this.blowCount,
    required this.timestamp,
    required this.stroke,
  });
}

class SessionState {
  final String projectName;
  final String pileGroup;
  final String pileNumber;
  final double groundElevation;
  final double startDepth;

  final double currentDepth; // Current penetration depth relative to start
  final List<PileLogEntry> logs;

  // Real-time tracking for the current interval
  final int currentIntervalBlowCount;
  final double
      currentIntervalStrokeSum; // To average stroke over the interval? Or just latest?
  // User said: "Stroke logic 14490/BPM^2".
  // Usually for a log entry (1ft), you'd average the stroke or take the max/min.
  // I will average the stroke for the interval.
  final int strokeSampleCount;

  SessionState({
    this.projectName = '',
    this.pileGroup = '',
    this.pileNumber = '',
    this.groundElevation = 0.0,
    this.startDepth = 0.0,
    this.currentDepth = 0.0,
    this.logs = const [],
    this.currentIntervalBlowCount = 0,
    this.currentIntervalStrokeSum = 0.0,
    this.strokeSampleCount = 0,
  });

  SessionState copyWith({
    String? projectName,
    String? pileGroup,
    String? pileNumber,
    double? groundElevation,
    double? startDepth,
    double? currentDepth,
    List<PileLogEntry>? logs,
    int? currentIntervalBlowCount,
    double? currentIntervalStrokeSum,
    int? strokeSampleCount,
  }) {
    return SessionState(
      projectName: projectName ?? this.projectName,
      pileGroup: pileGroup ?? this.pileGroup,
      pileNumber: pileNumber ?? this.pileNumber,
      groundElevation: groundElevation ?? this.groundElevation,
      startDepth: startDepth ?? this.startDepth,
      currentDepth: currentDepth ?? this.currentDepth,
      logs: logs ?? this.logs,
      currentIntervalBlowCount:
          currentIntervalBlowCount ?? this.currentIntervalBlowCount,
      currentIntervalStrokeSum:
          currentIntervalStrokeSum ?? this.currentIntervalStrokeSum,
      strokeSampleCount: strokeSampleCount ?? this.strokeSampleCount,
    );
  }
}

// --- Notifier ---

class PileSessionNotifier extends StateNotifier<SessionState> {
  PileSessionNotifier() : super(SessionState());

  void startSession({
    required String projectName,
    required String pileGroup,
    required String pileNumber,
    required double groundElevation,
    required double startDepth,
  }) {
    state = SessionState(
      projectName: projectName,
      pileGroup: pileGroup,
      pileNumber: pileNumber,
      groundElevation: groundElevation,
      startDepth: startDepth,
      currentDepth: startDepth,
      logs: [],
    );
  }

  // Called when audio processor detects a blow with specific BPM/Stroke
  void recordBlow(double strokeHeight) {
    state = state.copyWith(
      currentIntervalBlowCount: state.currentIntervalBlowCount + 1,
      currentIntervalStrokeSum: state.currentIntervalStrokeSum + strokeHeight,
      strokeSampleCount: state.strokeSampleCount + 1,
    );
  }

  // Called when user presses "Increment" (driven 1 ft)
  void incrementDepth() {
    final double avgStroke = state.strokeSampleCount > 0
        ? state.currentIntervalStrokeSum / state.strokeSampleCount
        : 0.0;

    // Calculate display depth.
    // User: "start the log at the depth specified... taking groundline... subtracted starting depth"
    // Wait, usually:
    // Current Elevation = Ground Elevation - Penetration Depth.
    // User said: "It should start the log at the depth specified by the user by taking the groundline elevation specified by the user and subtracted the starting depth specified by the user."
    // This sounds like the "First Column" value is the Elevation.
    // But the column header says "Depth (ft)".
    // If I start at Depth 10, Ground 100. Elevation = 90.
    // Image 2 shows "Depth (ft) [1,234.56]". This looks like an elevation (large number) or a deep pile.
    // I will log the *Elevation* as the "Depth" column value based on the subtraction instruction.

    final currentElevation = state.groundElevation - state.currentDepth;

    final newLog = PileLogEntry(
      depth: currentElevation,
      blowCount: state.currentIntervalBlowCount,
      timestamp: DateTime.now(),
      stroke: avgStroke,
    );

    final newDepth = state.currentDepth + 1.0; // Driven 1 ft

    state = state.copyWith(
      logs: [newLog, ...state.logs], // Add to front for reverse chrono order
      currentDepth: newDepth,
      currentIntervalBlowCount: 0,
      currentIntervalStrokeSum: 0.0,
      strokeSampleCount: 0,
    );
  }
}

final pileSessionProvider =
    StateNotifierProvider<PileSessionNotifier, SessionState>((ref) {
  return PileSessionNotifier();
});
