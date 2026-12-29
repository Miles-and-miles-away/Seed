import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/app_constants.dart';

/// Blocks another sign-in attempt for a short time after a failure.
mixin AuthCooldown<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  Timer? _cooldownTimer;
  bool isCooldown = false;

  void startCooldown() {
    setState(() => isCooldown = true);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(
      const Duration(seconds: AppConstants.authCooldownSeconds),
      () {
        if (mounted) setState(() => isCooldown = false);
      },
    );
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }
}
