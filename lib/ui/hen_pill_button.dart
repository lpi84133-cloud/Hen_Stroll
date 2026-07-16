import 'package:flutter/material.dart';

// ============================================================
// HenPillButton / HenSecondaryButton
// ============================================================
// Shared buttons for the SHELL screens (no-wifi, alerts opt-in).
// Both use the farm-warm gold gradient so they read as a coherent
// visual family and never blend into a dark background.
//
// The Skip / secondary button is a real gradient pill (NOT a low
// contrast text link) per gray_part_pitfalls.md §12.
// Labels use `height: 1.0` + CrossAxisAlignment.center to avoid
// baseline drift (pitfalls §13).
// ============================================================

class HenPillButton extends StatefulWidget {
  const HenPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.width,
    this.height = 54,
    this.compact = false,
  });

  final String label;
  final VoidCallback onTap;
  final double? width;
  final double height;
  final bool compact;

  @override
  State<HenPillButton> createState() => _HenPillButtonState();
}

class _HenPillButtonState extends State<HenPillButton>
    with SingleTickerProviderStateMixin {
  double _scale = 1.0;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (BuildContext context, Widget? child) {
        final double glow = 0.35 + _pulse.value * 0.4;
        return GestureDetector(
          onTapDown: (_) => setState(() => _scale = 0.96),
          onTapCancel: () => setState(() => _scale = 1.0),
          onTapUp: (_) {
            setState(() => _scale = 1.0);
            widget.onTap();
          },
          child: AnimatedScale(
            scale: _scale,
            duration: const Duration(milliseconds: 80),
            child: Container(
              width: widget.width,
              height: widget.height,
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 20 : 28,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: <Color>[Color(0xFFFFE259), Color(0xFFF6A21A)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(50),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: const Color(0xFFF6A21A).withValues(alpha: glow),
                    blurRadius: 22,
                    spreadRadius: 1,
                  ),
                  const BoxShadow(
                    color: Color(0x66000000),
                    offset: Offset(0, 3),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: widget.compact ? 16 : 19,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                      letterSpacing: 0.6,
                      shadows: const <Shadow>[
                        Shadow(
                          color: Color(0x99000000),
                          offset: Offset(0, 2),
                          blurRadius: 3,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Secondary / "Skip" button — same gradient family, slightly muted
/// palette so the visual weight of Accept > Skip comes from colour
/// choice, never from opacity.
class HenSecondaryButton extends StatefulWidget {
  const HenSecondaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.width,
    this.height = 48,
    this.compact = false,
  });

  final String label;
  final VoidCallback onTap;
  final double? width;
  final double height;
  final bool compact;

  @override
  State<HenSecondaryButton> createState() => _HenSecondaryButtonState();
}

class _HenSecondaryButtonState extends State<HenSecondaryButton> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.96),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTapUp: (_) {
        setState(() => _scale = 1.0);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 80),
        child: Container(
          width: widget.width,
          height: widget.height,
          padding: EdgeInsets.symmetric(horizontal: widget.compact ? 18 : 22),
          decoration: BoxDecoration(
            color: const Color(0xCC5A3A12),
            borderRadius: BorderRadius.circular(50),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.85), width: 2),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x77000000),
                offset: Offset(0, 3),
                blurRadius: 8,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Text(
                widget.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: widget.compact ? 15 : 17,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
