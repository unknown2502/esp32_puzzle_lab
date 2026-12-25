import 'package:flutter/material.dart';

/// One teaching block inside a module level: a heading, a paragraph,
/// and an optional list of bullet points.
class ContentSection {
  final String heading;
  final String body;
  final List<String> bullets;

  const ContentSection({
    required this.heading,
    required this.body,
    this.bullets = const [],
  });
}

/// A multiple-choice quiz question shown at the end of a module level.
/// [options] holds the answer choices and [correctIndex] is the 0-based
/// index of the right answer. [explanation] is revealed after answering.
class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

/// One "level" inside an educational learning module. Contains the teaching
/// content ([content] sections) and the quiz ([questions]) shown at the end.
class ModuleLevel {
  final int level;
  final String title;
  final IconData icon;
  final Color color;
  final List<ContentSection> content;
  final List<QuizQuestion> questions;
  final int reward;

  const ModuleLevel({
    required this.level,
    required this.title,
    required this.icon,
    required this.color,
    required this.content,
    required this.questions,
    required this.reward,
  });
}

/// A level inside a *circuit* module's stage. Instead of teaching + quiz, it
/// references an existing circuit level ([levelIndex] into the global
/// `levels` list) that the player builds via the workspace flow.
class CircuitModuleLevel {
  final int stageLevel; // 1-based position within its stage
  final String title;
  final IconData icon;
  final Color color;
  final int levelIndex; // global index into lib/data/levels.dart

  const CircuitModuleLevel({
    required this.stageLevel,
    required this.title,
    required this.icon,
    required this.color,
    required this.levelIndex,
  });
}

/// A stage groups educational lessons and circuit-building levels together.
class ModuleStage {
  final String id;
  final String title;
  /// Optional educational (teach + quiz) levels shown as Level 1, 2… at the
  /// top of this stage before the circuit levels.
  final List<ModuleLevel> educationalLevels;
  final List<CircuitModuleLevel> levels;
  /// When true, circuit levels are displayed first (e.g. Level 1), followed
  /// by educational/quiz levels (e.g. Level 2).
  final bool educationalAfterCircuit;

  const ModuleStage({
    required this.id,
    required this.title,
    this.educationalLevels = const [],
    required this.levels,
    this.educationalAfterCircuit = false,
  });
}

/// A themed learning module. It is EITHER:
///   - an educational module ([levels] = teaching + quiz levels), OR
///   - a circuit module ([stages] = circuit-building levels grouped in stages).
/// Exactly one of [levels] / [stages] is meant to be non-empty.
class ModuleModel {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<ModuleLevel> levels; // educational levels
  final List<ModuleStage> stages; // circuit stages

  const ModuleModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.levels = const [],
    this.stages = const [],
  });

  /// True when the module has circuit stages (may also have educational levels).
  bool get isCircuit => stages.isNotEmpty;

  /// True when the module has educational (quiz) levels.
  bool get hasEducational => levels.isNotEmpty;

  /// True when the module has both educational levels and circuit stages.
  bool get isMixed => levels.isNotEmpty && stages.isNotEmpty;
}
