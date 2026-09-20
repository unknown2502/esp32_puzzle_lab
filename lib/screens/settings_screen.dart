import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_state.dart';
import '../services/audio_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  SettingsScreen
// ═══════════════════════════════════════════════════════════════════════════
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameState>(
      builder: (context, gs, _) => Scaffold(
        backgroundColor: const Color(0xFF07071A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F0F20),
          iconTheme: const IconThemeData(color: Colors.white70),
          title: const Row(children: [
            Icon(Icons.settings_rounded, color: Colors.white60, size: 22),
            SizedBox(width: 10),
            Text('Settings',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
          ]),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Audio section ────────────────────────────────────────
            _SectionHeader(label: 'AUDIO'),
            const SizedBox(height: 12),

            _SettingsTile(
              icon: gs.soundEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              iconColor: Colors.cyanAccent,
              title: 'Sound Effects',
              subtitle: gs.soundEnabled ? 'On' : 'Off',
              trailing: _Toggle(
                value: gs.soundEnabled,
                activeColor: Colors.cyanAccent,
                onChanged: (v) => gs.setSoundEnabled(v),
              ),
            ),

            const SizedBox(height: 28),

            // ── About section ────────────────────────────────────────
            _SectionHeader(label: 'ABOUT'),
            const SizedBox(height: 12),

            _SettingsTile(
              icon: Icons.info_outline_rounded,
              iconColor: Colors.white38,
              title: 'Version',
              subtitle: 'ESP32 Puzzle Lab',
              trailing: const Text('1.0.0',
                  style: TextStyle(color: Colors.white38, fontSize: 13)),
            ),

            const SizedBox(height: 28),

            // ── Danger zone ──────────────────────────────────────────
            _SectionHeader(label: 'DANGER ZONE', color: Colors.redAccent),
            const SizedBox(height: 12),

            _SettingsTile(
              icon: Icons.refresh_rounded,
              iconColor: Colors.redAccent,
              title: 'Reset Progress',
              subtitle: 'Clears all levels, coins and purchases',
              trailing: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side:
                      const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  AudioService.play('click.mp3');
                  _confirmReset(context, gs);
                },
                child: const Text('Reset',
                    style: TextStyle(fontSize: 13)),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, GameState gs) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.warning_amber_rounded,
              color: Colors.redAccent, size: 24),
          SizedBox(width: 10),
          Text('Reset Progress',
              style: TextStyle(color: Colors.white, fontSize: 17)),
        ]),
        content: const Text(
          'This will erase all your progress. This action cannot be undone.',
          style: TextStyle(color: Colors.white60, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () {
              AudioService.play('click.mp3');
              Navigator.pop(context, false);
            },
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              AudioService.play('click.mp3');
              Navigator.pop(context, true);
            },
            child: const Text('Reset',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (ok == true) await gs.resetProgress();
  }
}

// ── Section header ─────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String label;
  final Color  color;
  const _SectionHeader({required this.label, this.color = Colors.white38});

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 3, height: 14,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text(label,
            style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.8)),
      ]);
}

// ── Settings tile ──────────────────────────────────────────────────────────
class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color    iconColor;
  final String   title;
  final String   subtitle;
  final Widget   trailing;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: iconColor.withValues(alpha: 0.3)),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 11)),
          ]),
        ),
        const SizedBox(width: 12),
        trailing,
      ]),
    );
  }
}

// ── Custom toggle ──────────────────────────────────────────────────────────
class _Toggle extends StatelessWidget {
  final bool value;
  final Color activeColor;
  final ValueChanged<bool> onChanged;

  const _Toggle({
    required this.value,
    required this.activeColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AudioService.play('click.mp3');
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 50,
        height: 28,
        decoration: BoxDecoration(
          color: value
              ? activeColor.withValues(alpha: 0.25)
              : Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: value
                ? activeColor.withValues(alpha: 0.7)
                : Colors.white24,
            width: 1.5,
          ),
        ),
        child: Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            left: value ? 24 : 2,
            top: 2,
            child: Container(
              width: 20, height: 20,
              decoration: BoxDecoration(
                color: value ? activeColor : Colors.white38,
                shape: BoxShape.circle,
                boxShadow: value
                    ? [BoxShadow(
                        color: activeColor.withValues(alpha: 0.5),
                        blurRadius: 6)]
                    : [],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
