import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/game_state.dart';

/// Animated daily reward streak dialog shown when a reward is claimable.
class DailyRewardDialog extends StatefulWidget {
  final int streak;
  final int reward;
  const DailyRewardDialog({super.key, required this.streak, required this.reward});

  @override
  State<DailyRewardDialog> createState() => _DailyRewardDialogState();
}

class _DailyRewardDialogState extends State<DailyRewardDialog>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final AnimationController _coinPulse;
  late final AnimationController _shimmerCtrl;
  bool _claimed = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600),
    )..forward();
    _coinPulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _shimmerCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _coinPulse.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  Future<void> _claim() async {
    if (_claimed) return;
    setState(() => _claimed = true);
    await GameState.instance.claimDailyReward();
    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutBack),
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 360,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A1A3A), Color(0xFF0D0D1E)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.amber.withValues(alpha: 0.5),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.amber.withValues(alpha: 0.15),
                blurRadius: 40,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Title
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Colors.amber, Colors.white, Colors.amber],
              ).createShader(bounds),
              child: const Text(
                'DAILY REWARD',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Welcome back!',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13),
            ),

            const SizedBox(height: 24),

            // Streak flame + day circles
            _buildStreakRow(),

            const SizedBox(height: 24),

            // Coin reward
            AnimatedBuilder(
              animation: _coinPulse,
              builder: (context, child) {
                final scale = 1.0 + _coinPulse.value * 0.08;
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.amber.withValues(alpha: 0.2),
                          Colors.amber.withValues(alpha: 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.amber.withValues(alpha: 0.6)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withValues(alpha: 0.15),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.monetization_on, color: Colors.amber, size: 32),
                      const SizedBox(width: 12),
                      Text(
                        '+${widget.reward}',
                        style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'coins',
                        style: TextStyle(color: Colors.amber, fontSize: 14),
                      ),
                    ]),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Claim button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _claimed
                      ? Colors.greenAccent.withValues(alpha: 0.8)
                      : Colors.amber,
                  foregroundColor: const Color(0xFF0D0D1E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                onPressed: _claimed ? null : _claim,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _claimed
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle, size: 22),
                            SizedBox(width: 8),
                            Text('CLAIMED!',
                                style: TextStyle(fontWeight: FontWeight.bold,
                                    fontSize: 16, letterSpacing: 2)),
                          ],
                        )
                      : const Text('CLAIM REWARD',
                          style: TextStyle(fontWeight: FontWeight.bold,
                              fontSize: 16, letterSpacing: 2)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildStreakRow() {
    return Column(children: [
      // Streak flame
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.local_fire_department,
            color: Colors.deepOrangeAccent, size: 28),
        const SizedBox(width: 6),
        Text(
          '${widget.streak}-Day Streak',
          style: const TextStyle(
            color: Colors.deepOrangeAccent,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ]),
      const SizedBox(height: 16),
      // 7-day progress circles
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(7, (i) {
          final dayNum = i + 1;
          final isActive = dayNum <= (widget.streak % 7 == 0 ? 7 : widget.streak % 7);
          final isToday = dayNum == (widget.streak % 7 == 0 ? 7 : widget.streak % 7);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isActive
                      ? LinearGradient(
                          colors: isToday
                              ? [Colors.amber, Colors.deepOrange]
                              : [Colors.amber.withValues(alpha: 0.6), Colors.orange.withValues(alpha: 0.4)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isActive ? null : Colors.white.withValues(alpha: 0.08),
                  border: Border.all(
                    color: isActive
                        ? Colors.amber.withValues(alpha: 0.8)
                        : Colors.white.withValues(alpha: 0.15),
                    width: isToday ? 2.5 : 1.5,
                  ),
                  boxShadow: isToday
                      ? [BoxShadow(color: Colors.amber.withValues(alpha: 0.4), blurRadius: 12)]
                      : [],
                ),
                child: Center(
                  child: isActive
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : Text(
                          '$dayNum',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.35),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'D$dayNum',
                style: TextStyle(
                  color: isActive ? Colors.amber : Colors.white.withValues(alpha: 0.25),
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ]),
          );
        }),
      ),
    ]);
  }
}
