import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/shared/widgets/empty_state.dart';

/// An [EmptyState] that the active mascot keeps company, or the [icon]
/// while there is no mascot.
class MascotEmptyState extends ConsumerWidget {
  const MascotEmptyState({
    required this.icon,
    required this.message,
    super.key,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asset = ref.watch(activeMascotAssetPathProvider);
    return EmptyState(
      icon: icon,
      message: message,
      art: asset == null
          ? null
          : MascotAvatar(assetPath: asset, animate: false),
    );
  }
}
