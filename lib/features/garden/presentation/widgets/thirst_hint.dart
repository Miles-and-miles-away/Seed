import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_panel.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Asks for a tap on a thirsty plant, or shows the way to the nearest one
/// while the camera has none in view.
class ThirstHint extends StatefulWidget {
  const ThirstHint({
    required this.camera,
    required this.thirsty,
    required this.welcomeBack,
    required this.onGo,
    super.key,
  });

  final GardenCamera camera;

  /// Never empty.
  final List<GardenTile> thirsty;

  /// Whether to greet a user who comes back after some days.
  final bool welcomeBack;
  final ValueChanged<GardenTile> onGo;

  @override
  State<ThirstHint> createState() => _ThirstHintState();
}

class _ThirstHintState extends State<ThirstHint> {
  ({GardenTile bed, IconData arrow, int count})? _way;

  @override
  void initState() {
    super.initState();
    widget.camera.addListener(_look);
    _lookAfterLayout();
  }

  @override
  void didUpdateWidget(ThirstHint old) {
    super.didUpdateWidget(old);
    _lookAfterLayout();
  }

  @override
  void dispose() {
    widget.camera.removeListener(_look);
    super.dispose();
  }

  void _lookAfterLayout() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _look();
  });

  void _look() {
    final way = _wayToNearest();
    if (way != _way) setState(() => _way = way);
  }

  ({GardenTile bed, IconData arrow, int count})? _wayToNearest() {
    ({GardenTile bed, Offset way})? nearest;
    final counts = <IconData, int>{};
    for (final bed in widget.thirsty) {
      final way = widget.camera.wayTo(
        Offset(bed.x.toDouble(), bed.y.toDouble()),
      );
      if (way == null) return null;
      counts.update(_arrowOf(way), (count) => count + 1, ifAbsent: () => 1);
      if (nearest == null || way.distance < nearest.way.distance) {
        nearest = (bed: bed, way: way);
      }
    }
    if (nearest == null) return null;
    final (:bed, :way) = nearest;
    final arrow = _arrowOf(way);
    return (bed: bed, arrow: arrow, count: counts[arrow]!);
  }

  static IconData _arrowOf(Offset way) => way.dx.abs() > way.dy.abs()
      ? (way.dx < 0 ? Icons.west : Icons.east)
      : (way.dy < 0 ? Icons.north : Icons.south);

  @override
  Widget build(BuildContext context) => widget.welcomeBack
      ? Column(
          children: [
            PhraseText(
              AppLocalizations.of(context).gardenWelcomeBack,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            _buildHint(context),
          ],
        )
      : _buildHint(context);

  Widget _buildHint(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final way = _way;
    if (way == null) return PanelHint(l10n.gardenTapThirsty);
    return FilledButton.tonalIcon(
      onPressed: () => widget.onGo(way.bed),
      style: FilledButton.styleFrom(
        minimumSize: const Size.square(kMinInteractiveDimension),
        padding: const EdgeInsets.symmetric(
          horizontal: spacingLg,
          vertical: spacingSm,
        ),
      ),
      icon: Icon(way.arrow),
      label: Text(l10n.gardenThirstyAway(way.count)),
    );
  }
}
