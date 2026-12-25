import 'module_model.dart';

/// Describes one required wire connection for a level.
/// Supports two cases:
///   1. ESP32 pin → component terminal  (use [esp32Pin])
///   2. Component terminal → component terminal  (use [fromComponentName] / [fromTerminal])
class RequiredConnection {
  // ── Case 1: ESP32 pin → component ────────────────────────────────
  final String? esp32Pin;        // e.g. "2", "GND", "3V3" — null for comp-to-comp

  // ── Case 2: component → component ────────────────────────────────
  final String? fromComponentName;  // source component name
  final String? fromTerminal;       // source terminal "A" or "B"

  // ── Common destination ────────────────────────────────────────────
  final String componentName;    // destination component name
  final String terminal;         // destination terminal "A" or "B"
  final String description;      // human-readable hint

  const RequiredConnection({
    this.esp32Pin,
    this.fromComponentName,
    this.fromTerminal,
    required this.componentName,
    required this.terminal,
    required this.description,
  }) : assert(
          (esp32Pin != null) != (fromComponentName != null),
          'Exactly one of esp32Pin or fromComponentName must be provided',
        );
}

class LevelModel {
  final int level;
  final String title;
  final String description;
  final String blockCodeDescription;
  final List<String> requiredComponents;
  final List<String> requiredBlocks;
  final List<RequiredConnection> requiredConnections;
  final int reward;

  /// When true WorkspaceScreen jumps directly to SimulationScreen after
  /// successful circuit validation, bypassing the Block Code step entirely.
  final bool skipBlockCode;

  /// When true the workspace circuit is pre-seeded and locked — the user
  /// cannot add/remove components or draw/delete wires. They can only view
  /// the circuit and proceed to the Block Code screen.
  final bool lockCircuit;

  /// When true this level is a quiz-only level (no circuit, no block code).
  /// The level shows quiz questions directly from [questions].
  final bool isQuizLevel;

  /// Minimum number of correct answers required to pass the quiz.
  /// Only used when [isQuizLevel] is true.
  final int quizPassThreshold;

  /// Quiz questions for quiz-based levels.
  /// Only used when [isQuizLevel] is true.
  final List<QuizQuestion> questions;

  const LevelModel({
    required this.level,
    required this.title,
    required this.description,
    this.blockCodeDescription = '',
    required this.requiredComponents,
    required this.requiredBlocks,
    required this.requiredConnections,
    required this.reward,
    this.skipBlockCode = false,
    this.lockCircuit = false,
    this.isQuizLevel = false,
    this.quizPassThreshold = 0,
    this.questions = const [],
  });
}
