import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/module_model.dart';
import '../services/game_state.dart';
import '../services/audio_service.dart';
import 'workspace_screen.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  ModuleScreen — lists the levels inside one module.
// ═══════════════════════════════════════════════════════════════════════════
class ModuleScreen extends StatelessWidget {
  final ModuleModel module;
  const ModuleScreen({super.key, required this.module});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameState>(
      builder: (context, gs, _) {
        // Progress: sum of educational completions + circuit completions.
        final int eduTotal    = module.levels.length;
        final int eduDone     = gs.completedModuleLevelCount(module.id);
        final allCircuit      = [for (final s in module.stages) for (final l in s.levels) l];
        final int circTotal   = allCircuit.length;
        final int circDone    = allCircuit.where((l) => gs.isCompleted(l.levelIndex)).length;
        // Also count educational levels embedded inside stages
        final allStageEdu = [for (final s in module.stages) for (final l in s.educationalLevels) l];
        final stageEduTotal = allStageEdu.length;
        final stageEduDone  = allStageEdu.where((l) =>
            gs.isModuleLevelCompleted(module.id, l.level)).length;
        final int totalCount  = eduTotal + circTotal + stageEduTotal;
        final int completedCount = eduDone + circDone + stageEduDone;

        String tag;
        if (module.isMixed)        { tag = 'LEARN & BUILD'; }
        else if (module.isCircuit) { tag = 'CIRCUIT MODULE'; }
        else                       { tag = 'MODULE'; }

        return Scaffold(
          backgroundColor: const Color(0xFF0A0A1A),
          body: SafeArea(
            child: Column(
              children: [
                _ModuleHeader(
                  tag: tag,
                  title: module.title,
                  subtitle: '$completedCount / $totalCount levels completed',
                  color: module.color,
                ),
                Expanded(
                  child: module.isMixed
                      ? _buildMixedBody(gs)
                      : module.isCircuit
                          ? _buildCircuitBody(gs)
                          : _buildEducationalBody(gs),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Mixed module: educational lessons first, then circuit stages.
  Widget _buildMixedBody(GameState gs) {
    final allCircuit = [for (final s in module.stages) for (final l in s.levels) l];
    // Items: each educational ModuleLevel, then a stage-section widget per stage.
    final int eduCount  = module.levels.length;
    final int stageCount = module.stages.length;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: eduCount + stageCount,
      itemBuilder: (context, i) {
        if (i < eduCount) {
          // Educational quiz lesson
          final level     = module.levels[i];
          final unlocked  = gs.isModuleLevelUnlocked(module.id, level.level);
          final completed = gs.isModuleLevelCompleted(module.id, level.level);
          return TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 400),
            tween: Tween(begin: 0.0, end: 1.0),
            curve: Curves.easeOutCubic,
            builder: (context, val, child) => Opacity(
              opacity: val,
              child: Transform.translate(
                  offset: Offset(0, 30 * (1.0 - val)), child: child),
            ),
            child: _ModuleLevelCard(
              module: module,
              level: level,
              unlocked: unlocked,
              completed: completed,
            ),
          );
        }
        // Circuit stage section
        final si = i - eduCount;
        return _CircuitStageSection(
          module: module,
          stage: module.stages[si],
          allLevels: allCircuit,
          gameState: gs,
        );
      },
    );
  }

  // Educational-only module: list of teaching + quiz levels.
  Widget _buildEducationalBody(GameState gs) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: module.levels.length,
      itemBuilder: (context, i) {
        final level = module.levels[i];
        final unlocked = gs.isModuleLevelUnlocked(module.id, level.level);
        final completed = gs.isModuleLevelCompleted(module.id, level.level);
        return TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 400),
          tween: Tween(begin: 0.0, end: 1.0),
          curve: Curves.easeOutCubic,
          builder: (context, val, child) {
            return Opacity(
              opacity: val,
              child: Transform.translate(
                offset: Offset(0, 30 * (1.0 - val)),
                child: child,
              ),
            );
          },
          child: _ModuleLevelCard(
            module: module,
            level: level,
            unlocked: unlocked,
            completed: completed,
          ),
        );
      },
    );
  }

  // Circuit module: stages of circuit-building levels (launch the workspace).
  Widget _buildCircuitBody(GameState gs) {
    // Flatten every circuit level across stages, in order, so unlock state
    // can be sequenced across the whole module (stage 2 follows stage 1).
    final allLevels = [
      for (final s in module.stages)
        for (final l in s.levels) l,
    ];
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: module.stages.length,
      itemBuilder: (context, si) {
        return _CircuitStageSection(
          module: module,
          stage: module.stages[si],
          allLevels: allLevels,
          gameState: gs,
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  CircuitStageSection — one stage's header + its circuit level cards.
// ═══════════════════════════════════════════════════════════════════════════
class _CircuitStageSection extends StatelessWidget {
  final ModuleModel module;
  final ModuleStage stage;
  final List<CircuitModuleLevel> allLevels; // flat, across all stages
  final GameState gameState;

  const _CircuitStageSection({
    required this.module,
    required this.stage,
    required this.allLevels,
    required this.gameState,
  });

  @override
  Widget build(BuildContext context) {
    // Map each circuit level's global levelIndex -> its position in the
    // module so unlock state can chain across stages (stage 2 follows 1).
    final posByIndex = <int, int>{
      for (int i = 0; i < allLevels.length; i++)
        allLevels[i].levelIndex: i,
    };
    final stageIndex = module.stages.indexOf(stage);
    bool isPrevStageDone() {
      if (stageIndex <= 0) return true;
      final prevStage = module.stages[stageIndex - 1];
      final prevEduDone = prevStage.educationalLevels.isEmpty ||
          prevStage.educationalLevels.every((l) => gameState.isModuleLevelCompleted(module.id, l.level));
      final prevCircDone = prevStage.levels.isEmpty ||
          prevStage.levels.every((l) => gameState.isCompleted(l.levelIndex));
      return prevEduDone && prevCircDone;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 18,
                  decoration: BoxDecoration(
                    color: module.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 10),
                Text(stage.title.toUpperCase(),
                    style: TextStyle(
                        color: module.color,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5)),
              ],
            ),
          ),
          if (!stage.educationalAfterCircuit) ...[
            // ── Educational (lesson + quiz) levels ──────────────────
            ...List.generate(stage.educationalLevels.length, (ei) {
              final eduLvl   = stage.educationalLevels[ei];
              final prevEduDone = ei == 0 ||
                  gameState.isModuleLevelCompleted(
                      module.id, stage.educationalLevels[ei - 1].level);
              final unlocked = isPrevStageDone() && prevEduDone;
              final completed =
                  gameState.isModuleLevelCompleted(module.id, eduLvl.level);
              return _ModuleLevelCard(
                module: module,
                level: eduLvl,
                unlocked: unlocked,
                completed: completed,
                label: 'LEVEL ${ei + 1}',
              );
            }),
            // ── Circuit levels ─────────────────────────────────────
            for (final lvl in stage.levels)
              _CircuitLevelCard(
                module: module,
                level: lvl,
                unlocked: _isCircuitLevelUnlocked(lvl, posByIndex),
                completed: gameState.isCompleted(lvl.levelIndex),
              ),
          ] else ...[
            // ── Circuit levels FIRST ───────────────────────────────
            for (final lvl in stage.levels)
              _CircuitLevelCard(
                module: module,
                level: lvl,
                unlocked: _isCircuitLevelUnlocked(lvl, posByIndex),
                completed: gameState.isCompleted(lvl.levelIndex),
              ),
            // ── Educational (quiz) levels SECOND ───────────────────
            ...List.generate(stage.educationalLevels.length, (ei) {
              final eduLvl = stage.educationalLevels[ei];
              final circuitDone = stage.levels.isEmpty ||
                  stage.levels.every((l) => gameState.isCompleted(l.levelIndex));
              final prevEduDone = ei == 0 ||
                  gameState.isModuleLevelCompleted(
                      module.id, stage.educationalLevels[ei - 1].level);
              final unlocked = circuitDone && prevEduDone;
              final completed =
                  gameState.isModuleLevelCompleted(module.id, eduLvl.level);
              return _ModuleLevelCard(
                module: module,
                level: eduLvl,
                unlocked: unlocked,
                completed: completed,
                label: 'LEVEL ${stage.levels.length + ei + 1}',
              );
            }),
          ],
        ],
      ),
    );
  }

  bool _isCircuitLevelUnlocked(
      CircuitModuleLevel lvl, Map<int, int> posByIndex) {
    final pos = posByIndex[lvl.levelIndex];
    if (pos == null) return false;
    if (!stage.educationalAfterCircuit && stage.educationalLevels.isNotEmpty) {
      final thisStageEduDone = stage.educationalLevels
          .every((e) => gameState.isModuleLevelCompleted(module.id, e.level));
      if (!thisStageEduDone) return false;
    }
    if (pos == 0) {
      if (stage.educationalLevels.isEmpty || stage.educationalAfterCircuit) {
        final stageIndex = module.stages.indexOf(stage);
        if (stageIndex <= 0) return true;
        final prevStage = module.stages[stageIndex - 1];
        final prevEduDone = prevStage.educationalLevels.isEmpty ||
            prevStage.educationalLevels.every((l) => gameState.isModuleLevelCompleted(module.id, l.level));
        final prevCircDone = prevStage.levels.isEmpty ||
            prevStage.levels.every((l) => gameState.isCompleted(l.levelIndex));
        return prevEduDone && prevCircDone;
      }
      return true;
    }
    return gameState.isCompleted(allLevels[pos - 1].levelIndex);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  CircuitLevelCard — one circuit level row; launches the workspace.
// ═══════════════════════════════════════════════════════════════════════════
class _CircuitLevelCard extends StatefulWidget {
  final ModuleModel module;
  final CircuitModuleLevel level;
  final bool unlocked;
  final bool completed;
  const _CircuitLevelCard({
    required this.module,
    required this.level,
    required this.unlocked,
    required this.completed,
  });

  @override
  State<_CircuitLevelCard> createState() => _CircuitLevelCardState();
}

class _CircuitLevelCardState extends State<_CircuitLevelCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.level.color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: MouseRegion(
        onEnter:
            widget.unlocked ? (_) => setState(() => _isHovered = true) : null,
        onExit:
            widget.unlocked ? (_) => setState(() => _isHovered = false) : null,
        child: GestureDetector(
          onTapDown:
              widget.unlocked ? (_) => setState(() => _isPressed = true) : null,
          onTapUp:
              widget.unlocked ? (_) => setState(() => _isPressed = false) : null,
          onTapCancel: widget.unlocked
              ? () => setState(() => _isPressed = false)
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            transform: Matrix4.diagonal3Values(
              _isPressed ? 0.98 : (_isHovered ? 1.02 : 1.0),
              _isPressed ? 0.98 : (_isHovered ? 1.02 : 1.0),
              1.0,
            ),
            transformAlignment: Alignment.center,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: widget.unlocked
                    ? () {
                        AudioService.play('click.mp3');
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WorkspaceScreen(
                                levelIndex: widget.level.levelIndex),
                          ),
                        );
                      }
                    : () => _showLockedSnackbar(context),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: widget.unlocked
                          ? [
                              const Color(0xFF101026),
                              const Color(0xFF101026)
                                  .withValues(alpha: _isHovered ? 0.8 : 0.6),
                            ]
                          : [const Color(0xFF1A1A1A), const Color(0xFF1A1A1A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: widget.unlocked
                          ? accent.withValues(alpha: _isHovered ? 0.75 : 0.45)
                          : Colors.white10,
                      width: _isHovered ? 2.0 : 1.5,
                    ),
                    boxShadow: widget.unlocked
                        ? [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.22),
                              blurRadius: _isHovered ? 26 : 18,
                              spreadRadius: _isHovered ? 3 : 2,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : [],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: widget.unlocked
                              ? accent.withValues(alpha: 0.12)
                              : Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: widget.unlocked
                                ? accent.withValues(alpha: 0.5)
                                : Colors.white12,
                          ),
                        ),
                        child: Icon(
                          widget.unlocked ? widget.level.icon : Icons.lock_outline,
                          color: widget.unlocked ? accent : Colors.white38,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'LEVEL ${widget.level.stageLevel}',
                              style: TextStyle(
                                  color: widget.unlocked
                                      ? accent
                                      : Colors.white38,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5),
                            ),
                            const SizedBox(height: 2),
                            Text(widget.level.title,
                                style: TextStyle(
                                    color: widget.unlocked
                                        ? Colors.white
                                        : Colors.white38,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(
                              widget.unlocked
                                  ? 'Wire it up in the workspace · completes on success'
                                  : 'Complete the previous level to unlock',
                              style: TextStyle(
                                  color: widget.unlocked
                                      ? Colors.white54
                                      : Colors.white38,
                                  fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      if (widget.completed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.greenAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color:
                                    Colors.greenAccent.withValues(alpha: 0.5)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check,
                                  color: Colors.greenAccent, size: 12),
                              SizedBox(width: 3),
                              Text('Done',
                                  style: TextStyle(
                                      color: Colors.greenAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )
                      else
                        Icon(
                          widget.unlocked
                              ? Icons.arrow_forward_ios
                              : Icons.lock_outline,
                          color: widget.unlocked ? accent : Colors.white24,
                          size: 16,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showLockedSnackbar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: const Color(0xFF1E1E2E),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
      content: Row(children: [
        const Icon(Icons.lock_outline, color: Colors.white54, size: 18),
        const SizedBox(width: 10),
        const Text('Complete the previous level first to unlock this one',
            style: TextStyle(color: Colors.white70, fontSize: 13)),
      ]),
    ));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ModuleLevelScreen — teaching content followed by a 3-question quiz.
// ═══════════════════════════════════════════════════════════════════════════
class ModuleLevelScreen extends StatefulWidget {
  final ModuleModel module;
  final ModuleLevel level;
  const ModuleLevelScreen({
    super.key,
    required this.module,
    required this.level,
  });

  @override
  State<ModuleLevelScreen> createState() => _ModuleLevelScreenState();
}

class _ModuleLevelScreenState extends State<ModuleLevelScreen> {
  // 0          = learning phase
  // 1..n       = answering quiz question (index = value - 1)
  // -1         = results phase
  int _phase = 0;
  int _selectedOption = -1;
  bool _answered = false;
  int _score = 0;
  bool _rewardAwarded = false;

  bool get _isResults => _phase == -1;
  int get _questionIndex => _phase - 1;
  bool get _isQuiz => _phase >= 1;

  void _startQuiz() {
    if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
    setState(() {
      _phase = 1;
      _selectedOption = -1;
      _answered = false;
    });
  }

  void _selectOption(int index) {
    if (_answered) return;
    final q = widget.level.questions[_questionIndex];
    final correct = index == q.correctIndex;
    if (correct) {
      _score++;
      if (GameState.instance.soundEnabled) AudioService.play('success.mp3');
    } else {
      if (GameState.instance.soundEnabled) AudioService.play('fail.mp3');
    }
    setState(() {
      _selectedOption = index;
      _answered = true;
    });
  }

  void _next() {
    if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
    if (_questionIndex + 1 < widget.level.questions.length) {
      setState(() {
        _phase++;
        _selectedOption = -1;
        _answered = false;
      });
    } else {
      // Move to results and award the reward once.
      if (!_rewardAwarded) {
        _rewardAwarded = true;
        GameState.instance
            .completeModuleLevel(widget.module.id, widget.level.level, widget.level.reward);
      }
      setState(() => _phase = -1);
    }
  }

  void _restartQuiz() {
    if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
    setState(() {
      _phase = 0;
      _selectedOption = -1;
      _answered = false;
      _score = 0;
      _rewardAwarded = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ────────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
              decoration: BoxDecoration(
                color: const Color(0xFF0F0F20).withValues(alpha: 0.85),
                border: Border(
                    bottom: BorderSide(color: widget.level.color, width: 1.5)),
                boxShadow: [
                  BoxShadow(
                      color: widget.level.color.withValues(alpha: 0.15),
                      blurRadius: 16),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white70, size: 20),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: widget.level.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: widget.level.color.withValues(alpha: 0.4)),
                    ),
                    child:
                        Icon(widget.level.icon, color: widget.level.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('LEVEL ${widget.level.level}',
                            style: TextStyle(
                                color: widget.level.color,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5)),
                        Text(widget.level.title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  if (_isQuiz || _isResults)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Text(
                        _isResults
                            ? '$_score/${widget.level.questions.length}'
                            : 'Q${_questionIndex + 1}/${widget.level.questions.length}',
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
            ),

            // ── Body ─────────────────────────────────────────────────
            Expanded(
              child: _isResults
                  ? _buildResults()
                  : _isQuiz
                      ? _buildQuestion()
                      : _buildLearning(),
            ),
          ],
        ),
      ),
    );
  }

  // ── Learning phase ────────────────────────────────────────────────────
  Widget _buildLearning() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            itemCount: widget.level.content.length + 1,
            itemBuilder: (context, i) {
              if (i < widget.level.content.length) {
                return _ContentSectionCard(
                    section: widget.level.content[i],
                    accent: widget.level.color);
              }
              return const SizedBox(height: 8);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    widget.level.color.withValues(alpha: 0.9),
                    widget.level.color.withValues(alpha: 0.65),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: widget.level.color.withValues(alpha: 0.3),
                      blurRadius: 18,
                      spreadRadius: 1),
                ],
              ),
              child: MaterialButton(
                onPressed: _startQuiz,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.quiz_rounded, color: Colors.black87),
                    const SizedBox(width: 10),
                    Text(
                      'Start Quiz · ${widget.level.questions.length} questions',
                      style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 15,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Quiz phase ───────────────────────────────────────────────────────
  Widget _buildQuestion() {
    final q = widget.level.questions[_questionIndex];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text(
          q.question,
          style: const TextStyle(
              color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 18),
        ...List.generate(q.options.length, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _QuizOptionTile(
              text: q.options[i],
              index: i,
              selected: _selectedOption == i,
              answered: _answered,
              isCorrect: i == q.correctIndex,
              accent: widget.level.color,
              onTap: () => _selectOption(i),
            ),
          );
        }),
        if (_answered) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (_selectedOption == q.correctIndex)
                  ? Colors.greenAccent.withValues(alpha: 0.08)
                  : Colors.redAccent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: (_selectedOption == q.correctIndex)
                    ? Colors.greenAccent.withValues(alpha: 0.4)
                    : Colors.redAccent.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _selectedOption == q.correctIndex
                      ? Icons.check_circle_rounded
                      : Icons.info_rounded,
                  size: 20,
                  color: _selectedOption == q.correctIndex
                      ? Colors.greenAccent
                      : Colors.redAccent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    q.explanation,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 13, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.level.color,
                foregroundColor: Colors.black87,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _next,
              child: Text(
                _questionIndex + 1 < widget.level.questions.length
                    ? 'Next Question'
                    : 'See Results',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ── Results phase ───────────────────────────────────────────────────
  Widget _buildResults() {
    final total = widget.level.questions.length;
    final pct = (_score / total * 100).round();
    final passed = _score == total;
    final allStageEdu = [for (final s in widget.module.stages) for (final l in s.educationalLevels) l];
    final hasNext = widget.level.level < widget.module.levels.length ||
        (allStageEdu.isNotEmpty && widget.level.level < allStageEdu.length);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.level.color.withValues(alpha: 0.10),
                border: Border.all(
                    color: widget.level.color.withValues(alpha: 0.5), width: 2),
              ),
              child: Icon(
                passed
                    ? Icons.emoji_events_rounded
                    : Icons.check_circle_outline_rounded,
                color: widget.level.color,
                size: 48,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              passed ? 'Perfect!' : 'Quiz Complete',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'You scored $_score out of $total ($pct%)',
              style: const TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: Colors.amber.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.monetization_on,
                      color: Colors.amber, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '+${widget.level.reward} coins earned',
                    style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            if (hasNext) ...[
              const SizedBox(height: 8),
              Text(
                'Level ${widget.level.level} complete — next level unlocked!',
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                'You finished all levels in this stage!',
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _restartQuiz,
                    child: const Text('Retry'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.level.color,
                      foregroundColor: Colors.black87,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Back to Module',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Reusable header used by the module + module-list screens.
// ═══════════════════════════════════════════════════════════════════════════
class _ModuleHeader extends StatelessWidget {
  final String tag;
  final String title;
  final String subtitle;
  final Color color;
  const _ModuleHeader({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 20, 24, 20),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F20).withValues(alpha: 0.85),
        border: Border(bottom: BorderSide(color: color, width: 1.5)),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.15), blurRadius: 16)],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white70, size: 20),
            tooltip: 'Back',
            onPressed: () {
              AudioService.play('click.mp3');
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tag,
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2)),
                const SizedBox(height: 2),
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.45),
                        fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Module-level card (one row inside a module's level list).
// ═══════════════════════════════════════════════════════════════════════════
class _ModuleLevelCard extends StatefulWidget {
  final ModuleModel module;
  final ModuleLevel level;
  final bool unlocked;
  final bool completed;
  final String? label;
  const _ModuleLevelCard({
    required this.module,
    required this.level,
    required this.unlocked,
    required this.completed,
    this.label,
  });

  @override
  State<_ModuleLevelCard> createState() => _ModuleLevelCardState();
}

class _ModuleLevelCardState extends State<_ModuleLevelCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.level.color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: MouseRegion(
        onEnter:
            widget.unlocked ? (_) => setState(() => _isHovered = true) : null,
        onExit:
            widget.unlocked ? (_) => setState(() => _isHovered = false) : null,
        child: GestureDetector(
          onTapDown:
              widget.unlocked ? (_) => setState(() => _isPressed = true) : null,
          onTapUp:
              widget.unlocked ? (_) => setState(() => _isPressed = false) : null,
          onTapCancel: widget.unlocked
              ? () => setState(() => _isPressed = false)
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            transform: Matrix4.diagonal3Values(
              _isPressed ? 0.98 : (_isHovered ? 1.02 : 1.0),
              _isPressed ? 0.98 : (_isHovered ? 1.02 : 1.0),
              1.0,
            ),
            transformAlignment: Alignment.center,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: widget.unlocked
                    ? () {
                        AudioService.play('click.mp3');
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ModuleLevelScreen(
                              module: widget.module,
                              level: widget.level,
                            ),
                          ),
                        );
                      }
                    : () => _showLockedSnackbar(context),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: widget.unlocked
                          ? [
                              const Color(0xFF101026),
                              const Color(0xFF101026)
                                  .withValues(alpha: _isHovered ? 0.8 : 0.6),
                            ]
                          : [const Color(0xFF1A1A1A), const Color(0xFF1A1A1A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: widget.unlocked
                          ? accent.withValues(alpha: _isHovered ? 0.75 : 0.45)
                          : Colors.white10,
                      width: _isHovered ? 2.0 : 1.5,
                    ),
                    boxShadow: widget.unlocked
                        ? [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.22),
                              blurRadius: _isHovered ? 26 : 18,
                              spreadRadius: _isHovered ? 3 : 2,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : [],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: widget.unlocked
                              ? accent.withValues(alpha: 0.12)
                              : Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: widget.unlocked
                                ? accent.withValues(alpha: 0.5)
                                : Colors.white12,
                          ),
                        ),
                        child: Icon(
                          widget.unlocked
                              ? widget.level.icon
                              : Icons.lock_outline,
                          color: widget.unlocked ? accent : Colors.white38,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.label ?? 'LESSON ${widget.level.level}',
                                style: TextStyle(
                                    color: widget.unlocked
                                        ? accent
                                        : Colors.white38,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5)),
                            const SizedBox(height: 2),
                            Text(widget.level.title,
                                style: TextStyle(
                                    color: widget.unlocked
                                        ? Colors.white
                                        : Colors.white38,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(
                              widget.unlocked
                                  ? '${widget.level.content.isNotEmpty ? "${widget.level.content.length} sections · " : ""}${widget.level.questions.length} questions · +${widget.level.reward} coins'
                                  : (widget.label != null
                                      ? 'Complete Stage Level ${widget.level.level - 1} to unlock'
                                      : 'Complete Lesson ${widget.level.level - 1} to unlock'),
                              style: TextStyle(
                                  color: widget.unlocked
                                      ? Colors.white54
                                      : Colors.white38,
                                  fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      if (widget.completed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.greenAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color:
                                    Colors.greenAccent.withValues(alpha: 0.5)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check,
                                  color: Colors.greenAccent, size: 12),
                              SizedBox(width: 3),
                              Text('Done',
                                  style: TextStyle(
                                      color: Colors.greenAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )
                      else
                        Icon(
                          widget.unlocked
                              ? Icons.arrow_forward_ios
                              : Icons.lock_outline,
                          color: widget.unlocked ? accent : Colors.white24,
                          size: 16,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showLockedSnackbar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: const Color(0xFF1E1E2E),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
      content: Row(children: [
        const Icon(Icons.lock_outline, color: Colors.white54, size: 18),
        const SizedBox(width: 10),
        Text(
            'Complete Lesson ${widget.level.level - 1} first to unlock this lesson',
            style: const TextStyle(color: Colors.white70, fontSize: 13)),
      ]),
    ));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Content section card (one teaching block).
// ═══════════════════════════════════════════════════════════════════════════
class _ContentSectionCard extends StatelessWidget {
  final ContentSection section;
  final Color accent;
  const _ContentSectionCard({required this.section, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF101026),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.18), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 18,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(section.heading,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(section.body,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 13, height: 1.5)),
          if (section.bullets.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...section.bullets.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.7),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(b,
                            style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12.5,
                                height: 1.4)),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Quiz option tile.
// ═══════════════════════════════════════════════════════════════════════════
class _QuizOptionTile extends StatelessWidget {
  final String text;
  final int index;
  final bool selected;
  final bool answered;
  final bool isCorrect;
  final Color accent;
  final VoidCallback onTap;

  const _QuizOptionTile({
    required this.text,
    required this.index,
    required this.selected,
    required this.answered,
    required this.isCorrect,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color borderColor = Colors.white12;
    Color bgColor = Colors.white.withValues(alpha: 0.04);
    Color textColor = Colors.white;
    IconData? trailingIcon;

    if (answered) {
      if (isCorrect) {
        borderColor = Colors.greenAccent;
        bgColor = Colors.greenAccent.withValues(alpha: 0.12);
        textColor = Colors.greenAccent;
        trailingIcon = Icons.check_circle_rounded;
      } else if (selected) {
        borderColor = Colors.redAccent;
        bgColor = Colors.redAccent.withValues(alpha: 0.12);
        textColor = Colors.redAccent;
        trailingIcon = Icons.cancel_rounded;
      } else {
        borderColor = Colors.white12;
        textColor = Colors.white54;
      }
    } else if (selected) {
      borderColor = accent;
      bgColor = accent.withValues(alpha: 0.10);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: answered ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 1.5),
                  color: answered && isCorrect
                      ? Colors.greenAccent.withValues(alpha: 0.15)
                      : (answered && selected
                          ? Colors.redAccent.withValues(alpha: 0.15)
                          : Colors.transparent),
                ),
                child: Text(
                  String.fromCharCode('A'.codeUnitAt(0) + index),
                  style: TextStyle(
                      color: textColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(text,
                    style:
                        TextStyle(color: textColor, fontSize: 14, height: 1.3)),
              ),
              if (trailingIcon != null)
                Icon(trailingIcon, color: textColor, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
