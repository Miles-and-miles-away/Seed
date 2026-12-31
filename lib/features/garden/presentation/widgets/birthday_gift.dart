import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';

/// A wrapped seed that waits for a tap.
class BirthdayGift extends StatelessWidget {
  const BirthdayGift({required this.onOpen, super.key});

  static const double _size = 48;
  static const Duration _rest = Duration(milliseconds: 1400);

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    const present = CustomPaint(
      size: Size.square(_size),
      painter: _PresentPainter(),
    );
    return Padding(
      padding: const EdgeInsets.all(spacingSm),
      child: IconButton.filledTonal(
        onPressed: onOpen,
        tooltip: AppLocalizations.of(context).gardenGiftWaits,
        icon: reduceMotionOf(context)
            ? present
            : RepaintBoundary(
                child: present
                    .animate(onPlay: (controller) => controller.repeat())
                    .shake(hz: 4, rotation: 0.08, duration: durationReveal)
                    .then(delay: _rest),
              ),
      ),
    );
  }
}

class _PresentPainter extends CustomPainter {
  const _PresentPainter();

  static const double _design = 72;
  static const Color _paper = Color(0xFF9B7BD4);
  static const Color _lid = Color(0xFFB497E6);
  static const Color _ribbon = Color(0xFFFFC933);
  static const Radius _corner = Radius.circular(4);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _design);
    final line = Paint()
      ..color = plantOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    void shape(Path path, Color colour) => canvas
      ..drawPath(path, Paint()..color = colour)
      ..drawPath(path, line);
    Path box(double left, double top, double right, double bottom) =>
        Path()..addRRect(RRect.fromLTRBR(left, top, right, bottom, _corner));
    shape(box(14, 34, 58, 66), _paper);
    shape(box(31, 34, 41, 66), _ribbon);
    shape(box(10, 24, 62, 36), _lid);
    shape(box(31, 24, 41, 36), _ribbon);
    for (final side in const [-1.0, 1.0]) {
      shape(
        Path()
          ..moveTo(36, 23)
          ..cubicTo(36 + side * 6, 4, 36 + side * 26, 4, 36 + side * 20, 18)
          ..quadraticBezierTo(36 + side * 14, 24, 36, 23)
          ..close(),
        _ribbon,
      );
    }
    shape(
      Path()..addOval(Rect.fromCircle(center: const Offset(36, 21), radius: 5)),
      _ribbon,
    );
  }

  @override
  bool shouldRepaint(_PresentPainter oldDelegate) => false;
}
