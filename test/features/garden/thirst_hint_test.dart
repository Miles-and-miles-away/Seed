import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';
import 'package:seed_app/features/garden/presentation/widgets/thirst_hint.dart';

const GardenTile _here = (x: 1, y: 1);
const GardenTile _near = (x: 9, y: 1);
const GardenTile _far = (x: 9, y: 9);
const GardenTile _beside = (x: 11, y: 1);
const _inView = 'Tap a plant with a water drop to water it';

void main() {
  late GardenCamera camera;
  final asked = <GardenTile>[];

  setUp(() {
    asked.clear();
    camera = GardenCamera()
      ..show(
        GardenView.fit(
          const Size(390, 576),
          GardenWorld({
            for (final place in GardenPlace.values)
              place: (cols: maxBiomeSide, rows: maxBiomeSide),
          }),
        ),
        mascot: const Offset(1, 1),
      );
    addTearDown(camera.dispose);
  });

  Future<void> pump(WidgetTester tester, List<GardenTile> thirsty) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ThirstHint(
            camera: camera,
            thirsty: thirsty,
            welcomeBack: false,
            onGo: asked.add,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('no way is shown while a thirsty plant is in view', (
    tester,
  ) async {
    await pump(tester, [_far, _here]);
    expect(find.text(_inView), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  for (final thirsty in [
    [_far, _near],
    [_near, _far],
  ]) {
    testWidgets('the way leads to the nearest of $thirsty', (tester) async {
      await pump(tester, thirsty);
      expect(find.text(_inView), findsNothing);
      expect(find.byIcon(Icons.east), findsOneWidget);
      await tester.tap(find.text('1 thirsty plant this way'));
      expect(asked, [_near]);
    });
  }

  testWidgets('the count leaves out a plant in another direction', (
    tester,
  ) async {
    await pump(tester, [_near, _beside, _far]);
    expect(find.byIcon(Icons.east), findsOneWidget);
    expect(find.text('2 thirsty plants this way'), findsOneWidget);
  });
}
