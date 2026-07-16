import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../analytics/insight.dart';
import '../app_assets.dart';
import '../game/game_screen.dart';
import 'info_stage.dart' show PrivacyPolicyScreen, SupportScreen;

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int _best = 0;

  @override
  void initState() {
    super.initState();
    Insight.screen('menu');
    _loadBest();
  }

  Future<void> _loadBest() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _best = prefs.getInt('best_score') ?? 0);
  }

  Future<void> _play() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
    _loadBest();
  }

  void _openPrivacy() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
    );
  }

  void _openSupport() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SupportScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(A.bg1, fit: BoxFit.cover),
          Container(color: Colors.black.withValues(alpha: 0.15)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  Image.asset(A.gameName, width: 260),
                  const SizedBox(height: 8),
                  _bestBadge(),
                  const Spacer(flex: 2),
                  _MenuButton(
                    label: 'PLAY',
                    icon: Icons.play_arrow_rounded,
                    primary: true,
                    onTap: _play,
                  ),
                  const SizedBox(height: 16),
                  _MenuButton(
                    label: 'Privacy Policy',
                    icon: Icons.privacy_tip_outlined,
                    onTap: _openPrivacy,
                  ),
                  const SizedBox(height: 12),
                  _MenuButton(
                    label: 'Support',
                    icon: Icons.support_agent_rounded,
                    onTap: _openSupport,
                  ),
                  const Spacer(flex: 1),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bestBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        'Best: $_best',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final Color bg = primary ? const Color(0xFFF6A21A) : Colors.white;
    final Color fg = primary ? Colors.white : const Color(0xFF5A3A12);
    return SizedBox(
      width: double.infinity,
      height: primary ? 64 : 54,
      child: ElevatedButton.icon(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: primary ? Colors.white : const Color(0xFFF6A21A),
              width: 2,
            ),
          ),
        ),
        icon: Icon(icon, size: primary ? 30 : 24),
        label: Text(
          label,
          style: TextStyle(
            fontSize: primary ? 24 : 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
