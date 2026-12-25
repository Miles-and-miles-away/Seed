import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/confetti_painter.dart';

const double celebrationArtSize = 180;

/// A happy moment for something new in the garden. Resolves true when the
/// user takes the step of [actionLabel].
Future<bool> showGardenCelebration(
  BuildContext context, {
  required String title,
  required String actionLabel,
  required Widget art,
  String? laterLabel,
}) async {
  HapticFeedback.mediumImpact().ignore();
  var acted = false;
  await showCelebrationOverlay(
    context,
    (onDismiss) => CelebrationOverlay(
      children: [
        const Positioned.fill(child: TimedConfettiLayer()),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(spacingXxl),
            child: Column(
              children: [
                Expanded(
                  child: CelebrationScrollBody(
                    children: [
                      const SizedBox.shrink(),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: opacityStrong),
                          borderRadius: borderRadiusLg,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(spacingMd),
                          child: MediaQuery.withNoTextScaling(
                            child: CelebrationTitle(title),
                          ),
                        ),
                      ),
                      art,
                      const SizedBox.shrink(),
                    ],
                  ),
                ),
                const SizedBox(height: spacingMd),
                CelebrationButton(
                  label: actionLabel,
                  onPressed: () {
                    acted = true;
                    onDismiss();
                  },
                ),
                if (laterLabel != null)
                  TextButton(
                    onPressed: onDismiss,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: Text(laterLabel, textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  return acted;
}
