import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart'
    show nuzzle, sleep;
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/features/mascot/presentation/drawn/reveal_effects.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_cheer.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_housing.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_speech_bubble.dart';

const double _heroSize = 150;
const int _labStreak = 6;
const double _replayGapSeconds = 1.5;

/// Replays [gesture] over the idle breathing, with a pause between.
MascotRoutine _replay(MascotGesture gesture) =>
    (pose, seconds) => gesture.move(
      breathe(pose, seconds),
      math.min(
        seconds % (gesture.seconds + _replayGapSeconds) / gesture.seconds,
        1,
      ),
    );

// No finger holds the mascot here, so it leans to a fixed side.
MascotPose _nuzzleRight(MascotPose pose, double seconds) =>
    nuzzle(pose.copyWith(gaze: const Offset(1, 0)), seconds);

/// Turns to the back and to the front again, with a rest at each. The mirror
/// swaps edge on, as in the garden.
MascotPose _turnRound(MascotPose pose, double seconds) {
  final spin = (1.5 - (seconds % 4 - 1.5).abs()).clamp(0.0, 1.0);
  final away = spin > 0.5;
  final mirrored = ((seconds + 3.5) ~/ 4).isOdd;
  return breathe(pose, seconds).copyWith(
    away: away,
    slide: math.sin(spin * math.pi) * (away == mirrored ? 1 : -1),
    mirrored: mirrored,
  );
}

/// Debug-only preview of the code-drawn mascots and their routines.
class MascotLabScreen extends StatefulWidget {
  const MascotLabScreen({super.key});

  @override
  State<MascotLabScreen> createState() => _MascotLabScreenState();
}

class _MascotLabScreenState extends State<MascotLabScreen> {
  static const Map<String, MascotGesture> _gestures = {
    'wink': MascotGesture.wink,
    'yawn': MascotGesture.yawn,
    'smile once': MascotGesture.smile,
    'giggle': MascotGesture.giggle,
    'look around': MascotGesture.lookAround,
    'hum': MascotGesture.hum,
    'nod': MascotGesture.nod,
    'grow': MascotGesture.grow,
    'proud': MascotGesture.proud,
    'sparkle': MascotGesture.sparkle,
    'sleepy eyes': MascotGesture.sleepyEyes,
    'leaf rustle': MascotGesture.rustle,
    'fish dart': MascotGesture.fishDart,
    'spore puff': MascotGesture.sporePuff,
    'point and wink': MascotGesture.pointWink,
    'perch': MascotGesture.perch,
    'kiss': MascotGesture.kiss,
    'hat tip': MascotGesture.hatTip,
  };
  static final Map<String, MascotRoutine?> _routines = {
    'idle': null,
    'dance': dance,
    'cheer': cheer,
    'evolve': evolve,
    'hatch': hatch,
    'stroll': stroll,
    'sow': (pose, seconds) => sow(pose, seconds / _taskSeconds % 1),
    'pour': (pose, seconds) => pour(pose, seconds / _taskSeconds % 1),
    'turn': _turnRound,
    'sleep': sleep,
    'nuzzle': _nuzzleRight,
    for (final MapEntry(key: name, value: gesture) in _gestures.entries)
      name: _replay(gesture),
  };
  static const List<String> _scenes = ['smile', 'greet', 'first log', 'jump'];
  static const Set<String> _bubbleScenes = {'greet', 'first log'};
  static const double _taskSeconds = 2.5;
  static const double _castSize = 72;
  static const double _thumbSize = 48;

  String _speciesId = drawnSpeciesIds.first;
  int _stage = 2;
  String _routine = _routines.keys.first;
  int _plays = 0;

  Iterable<String> get _names => [..._routines.keys, ..._scenes].where(
    (name) =>
        (_gestures[name]?.fits(_speciesId, _stage) ?? true) &&
        (name != 'evolve' || _stage > 1) &&
        (name != 'hatch' || _stage == 1),
  );

  void _select(String speciesId, int stage) => setState(() {
    _speciesId = speciesId;
    _stage = stage;
    if (!_names.contains(_routine)) _routine = _routines.keys.first;
  });

  @override
  Widget build(BuildContext context) {
    final drawn = drawnMascotPath(_speciesId, _stage);
    final hero = MascotImage(
      assetPath: drawn,
      width: _heroSize,
      height: _heroSize,
      hero: true,
      wavesOnTap: true,
      routine: _routines[_routine],
    );
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        key: ValueKey('$_speciesId $_stage $_plays'),
        padding: const EdgeInsets.all(spacingLg),
        children: [
          MascotHousing(
            child: _bubbleScenes.contains(_routine)
                ? _Scene(scene: _routine, assetPath: drawn)
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      switch (_routine) {
                        'hatch' => HatchingEgg(size: _heroSize, child: hero),
                        'evolve' => EvolutionSmoke(
                          size: _heroSize,
                          before: MascotImage(
                            assetPath: drawnMascotPath(_speciesId, _stage - 1),
                            width: _heroSize,
                            height: _heroSize,
                          ),
                          after: hero,
                        ),
                        _ when _scenes.contains(_routine) => _Scene(
                          scene: _routine,
                          assetPath: drawn,
                        ),
                        _ => hero,
                      },
                      MascotAvatar(
                        assetPath: drawn,
                        size: _thumbSize,
                        animate: false,
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: spacingLg),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: spacingSm,
            children: [
              for (final name in _names)
                ChoiceChip(
                  label: Text(name),
                  selected: name == _routine,
                  onSelected: (_) => setState(() {
                    _routine = name;
                    _plays++;
                  }),
                ),
            ],
          ),
          const SizedBox(height: spacingLg),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final speciesId in drawnSpeciesIds)
                for (
                  var stage = 1;
                  stage <= DrawnMascotPainter.stageCount;
                  stage++
                )
                  InkWell(
                    onTap: () => _select(speciesId, stage),
                    child: MascotImage(
                      assetPath: drawnMascotPath(speciesId, stage),
                      width: _castSize,
                      height: _castSize,
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The smile, the daily greeting, the first log of the day or the goal jump,
/// played once as the app shows them.
class _Scene extends ConsumerStatefulWidget {
  const _Scene({required this.scene, required this.assetPath});

  final String scene;
  final String assetPath;

  @override
  ConsumerState<_Scene> createState() => _SceneState();
}

class _SceneState extends ConsumerState<_Scene>
    with SingleTickerProviderStateMixin {
  late final _hop = AnimationController(
    vsync: this,
    duration: mascotHopDuration,
  );
  List<MascotGesture>? _play;
  bool _speaking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.scene == 'smile') {
        ref.read(mascotSmileTriggerProvider.notifier).triggerSmile();
      }
      if (widget.scene == 'jump') _hop.forward();
      setState(() {
        _speaking = true;
        if (widget.scene == 'greet') _play = const [MascotGesture.wave];
      });
    });
  }

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hero = MascotImage(
      assetPath: widget.assetPath,
      width: _heroSize,
      height: _heroSize,
      hero: true,
      hopOnLoad: widget.scene == 'jump',
      play: _play,
      routine: widget.scene == 'first log' ? dance : null,
    );
    if (widget.scene == 'smile') return hero;
    if (widget.scene == 'greet') {
      return MascotWithBubble(
        assetPath: widget.assetPath,
        size: _heroSize,
        mascot: hero,
        details: const SizedBox(height: _heroSize / 2),
        bubble: _speaking
            ? (tail) => SpeechBubble(
                tail: tail,
                title: l10n.mascotGreetingWelcome,
                text: l10n.mascotGreetingStreak(_labStreak),
              )
            : null,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: _heroSize / 2),
      child: widget.scene == 'jump'
          ? AnimatedBuilder(
              animation: _hop,
              builder: (_, child) => Transform.translate(
                offset: Offset(
                  0,
                  -_heroSize / 2 * mascotHopLift.evaluate(_hop),
                ),
                child: child,
              ),
              child: hero,
            )
          : MascotWithBubble(
              assetPath: widget.assetPath,
              size: _heroSize,
              mascot: hero,
              bubble: _speaking
                  ? (tail) => SpeechBubble(
                      text: l10n.mascotCheerStreak(_labStreak),
                      tail: tail,
                    )
                  : null,
            ),
    );
  }
}
