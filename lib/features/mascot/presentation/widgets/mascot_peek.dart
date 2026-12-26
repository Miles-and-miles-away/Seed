import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';

/// The box of each species at each stage, so that it stays smaller than the
/// sun although later stages fill more of their box.
const _sizes = {
  'seed': [77.0, 56.0, 60.0, 54.0],
  'coral': [77.0, 67.0, 60.0, 54.0],
  'fungi': [77.0, 67.0, 60.0, 54.0],
};
const _odds = 3;
const _wait = Duration(milliseconds: 800);
const _rest = Duration(milliseconds: 400);

/// On one visit in three, the mascot rises from behind [child] until its
/// mouth is clear, waves, and hides again. A visit starts each time the
/// ticker mode turns on, such as when the user opens the tab.
class MascotPeek extends ConsumerStatefulWidget {
  const MascotPeek({required this.child, this.random, super.key});

  final Widget child;
  final math.Random? random;

  @override
  ConsumerState<MascotPeek> createState() => _MascotPeekState();
}

class _MascotPeekState extends ConsumerState<MascotPeek>
    with SingleTickerProviderStateMixin {
  late final math.Random _random = widget.random ?? math.Random();
  late final _rise = AnimationController(vsync: this);
  late final _curve = CurvedAnimation(
    parent: _rise,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeIn,
  );
  Timer? _timer;
  bool _visiting = false;
  ({String speciesId, int stage})? _mascot;
  List<MascotGesture>? _play;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rise.duration = reduceMotionOf(context) ? Duration.zero : durationSlower;
    final visiting = TickerMode.valuesOf(context).enabled;
    if (visiting == _visiting) return;
    _visiting = visiting;
    _timer?.cancel();
    _hide();
    if (visiting && _random.nextInt(_odds) == 0) _timer = Timer(_wait, _peek);
  }

  void _hide() {
    _mascot = null;
    _play = null;
    _rise.value = 0;
  }

  void _peek() {
    final path = ref.read(activeMascotAssetPathProvider);
    final mascot = path == null ? null : drawnMascotStage(path);
    if (mascot == null) return;
    setState(() => _mascot = mascot);
    _rise.forward().then((_) {
      if (!mounted) return;
      setState(() => _play = const [MascotGesture.wave]);
      _timer = Timer(MascotGesture.wave.duration + _rest, () {
        _rise.reverse().then((_) {
          if (mounted) setState(_hide);
        });
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _curve.dispose();
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [if (_mascot case final mascot?) _peeker(mascot), widget.child],
    );
  }

  Widget _peeker(({String speciesId, int stage}) mascot) {
    final (:speciesId, :stage) = mascot;
    final size = _sizes[speciesId]![stage - 1];
    final chin = drawnMascotPainter(speciesId, stage).chin;
    return Positioned(
      top: -size * chin / DrawnMascotPainter.designSize,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: ScaleTransition(
            scale: _curve,
            alignment: Alignment.bottomCenter,
            child: DrawnMascot(
              speciesId: speciesId,
              stage: stage,
              size: size,
              grounded: false,
              play: _play,
            ),
          ),
        ),
      ),
    );
  }
}
