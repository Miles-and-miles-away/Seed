import 'dart:async';

import 'package:flutter/services.dart';

/// Mirrors the haptics setting; the app root keeps it current.
bool hapticsEnabled = true;

/// A routine success, such as a logged action.
void hapticLight() {
  if (hapticsEnabled) unawaited(HapticFeedback.lightImpact());
}

/// A rare event, such as a celebration.
void hapticMedium() {
  if (hapticsEnabled) unawaited(HapticFeedback.mediumImpact());
}
