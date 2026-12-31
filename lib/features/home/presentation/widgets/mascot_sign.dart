import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';

const _maxTextScale = 1.3;
const _boardWidth = 220.0;
const _tilt = 0.025;
const _wood = Color(0xFFE2B27C);
const _darkWood = Color(0xFFC98F5A);
const _ink = Color(0xFF4A2F1B);
const _grass = Color(0xFF7DB65A);
const _petal = Color(0xFFF6A5B8);
const _pollen = Color(0xFFF7D154);

/// A wooden sign in the place of a mascot that sleeps in the garden. A user
/// who comes [back] after some days gets a second board above it.
class MascotSign extends StatelessWidget {
  const MascotSign({
    required this.size,
    required this.back,
    required this.onTap,
    super.key,
  });

  final double size;
  final bool back;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: size,
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: CustomPaint(
              painter: _PostPainter(flower: back),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: _maxTextScale,
                child: Padding(
                  padding: const EdgeInsets.only(top: spacingLg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (back) ...[
                        _Board(l10n.homeWelcomeBack, tilt: _tilt),
                        const SizedBox(height: spacingSm),
                      ] else
                        const SizedBox(height: spacingLg),
                      _Board(l10n.homeMascotAsleep, tilt: -_tilt),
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
}

class _Board extends StatelessWidget {
  const _Board(this.text, {required this.tilt});

  final String text;
  final double tilt;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: tilt,
    child: Container(
      constraints: const BoxConstraints(maxWidth: _boardWidth),
      padding: const EdgeInsets.symmetric(
        horizontal: spacingLg,
        vertical: spacingSm,
      ),
      decoration: BoxDecoration(
        color: _wood,
        border: Border.all(color: _ink, width: 2),
        borderRadius: borderRadiusSm,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: _ink,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ),
  );
}

class _PostPainter extends CustomPainter {
  const _PostPainter({required this.flower});

  static const double _postWidth = 14;

  final bool flower;

  @override
  void paint(Canvas canvas, Size size) {
    final foot = Offset(size.width / 2, size.height - 8);
    final outline = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final post = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        foot.dx - _postWidth / 2,
        4,
        foot.dx + _postWidth / 2,
        foot.dy,
      ),
      const Radius.circular(4),
    );
    canvas
      ..drawOval(
        Rect.fromCenter(center: foot, width: 120, height: 16),
        Paint()..color = _grass,
      )
      ..drawRRect(post, Paint()..color = _darkWood)
      ..drawRRect(post, outline);
    if (!flower) return;
    final bloom = foot + const Offset(34, -24);
    canvas.drawLine(
      foot + const Offset(32, 0),
      bloom,
      Paint()
        ..color = _grass
        ..strokeWidth = 3,
    );
    for (var i = 0; i < 5; i++) {
      final petal = bloom + Offset.fromDirection(i * 1.2566 - 1.5708, 5);
      canvas
        ..drawCircle(petal, 4.5, outline)
        ..drawCircle(petal, 4.5, Paint()..color = _petal);
    }
    canvas.drawCircle(bloom, 3.5, Paint()..color = _pollen);
  }

  @override
  bool shouldRepaint(_PostPainter old) => old.flower != flower;
}
