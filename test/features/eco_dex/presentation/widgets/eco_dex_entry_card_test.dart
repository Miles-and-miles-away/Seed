import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/eco_dex/domain/models/eco_dex_entry_state.dart';
import 'package:seed_app/features/eco_dex/presentation/providers/eco_dex_providers.dart';
import 'package:seed_app/features/eco_dex/presentation/widgets/eco_dex_entry_card.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;

import '../../../../helpers/test_helpers.dart';
import '../../eco_dex_fixtures.dart';

void main() {
  Widget wrap(Widget child) => createTestWidget(
    scaffold: true,
    child: Center(child: SizedBox(width: 100, height: 100, child: child)),
  );

  testWidgets('locked entry renders ??? label and lock icon', (tester) async {
    await tester.pumpWidget(
      wrap(
        EcoDexEntryCard(
          entryState: EcoDexEntryState(
            entry: ecoDexEntry('e1'),
            isDiscovered: false,
          ),
          locale: 'en',
        ),
      ),
    );

    expect(find.text('???'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
  });

  testWidgets('discovered entry shows the localized name', (tester) async {
    await tester.pumpWidget(
      wrap(
        EcoDexEntryCard(
          entryState: EcoDexEntryState(
            entry: ecoDexEntry('e1', nameEn: 'Bees'),
            isDiscovered: true,
          ),
          locale: 'en',
        ),
      ),
    );

    expect(find.text('Bees'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });

  testWidgets('the art is rastered, so a scroll does not redraw its paths', (
    tester,
  ) async {
    await tester.pumpWidget(
      createTestWidget(
        overrides: [
          ecoDexAvailableIconsProvider.overrideWith(
            (_) async => {'climate_01'},
          ),
        ],
        scaffold: true,
        child: EcoDexEntryCard(
          entryState: EcoDexEntryState(
            entry: ecoDexEntry('climate_01'),
            isDiscovered: true,
          ),
          locale: 'en',
        ),
      ),
    );
    await tester.pump();

    expect(
      tester.widget<SvgPicture>(find.byType(SvgPicture)).renderingStrategy,
      RenderingStrategy.raster,
    );
  });

  final scalers = {
    '1.0': TextScaler.noScaling,
    '1.3': const TextScaler.linear(1.3),
    '2.0': const TextScaler.linear(2),
    'Android nonlinear 200%': const NonlinearScaler200(),
  };
  for (final MapEntry(key: name, value: scaler) in scalers.entries) {
    testWidgets('a two-line name fits the grid cell at text scale $name', (
      tester,
    ) async {
      // The cell a 4-column grid gives a card on a 320pt phone.
      const cellWidth = 63.0;
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: MediaQuery(
            data: MediaQueryData(textScaler: scaler),
            child: Center(
              child: SizedBox(
                width: cellWidth,
                height: EcoDexEntryCard.heightFor(scaler),
                child: EcoDexEntryCard(
                  entryState: EcoDexEntryState(
                    entry: ecoDexEntry('e1', nameEn: 'Circular Economy Vision'),
                    isDiscovered: true,
                  ),
                  locale: 'en',
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a locked card reads as an undiscovered button', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      wrap(
        EcoDexEntryCard(
          entryState: EcoDexEntryState(
            entry: ecoDexEntry('e1'),
            isDiscovered: false,
          ),
          locale: 'en',
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byIcon(Icons.lock_outline)),
      isSemantics(label: 'Undiscovered', isButton: true, hasTapAction: true),
    );
    final scheme = Theme.of(tester.element(find.text('???'))).colorScheme;
    expect(
      tester.widget<Icon>(find.byIcon(Icons.lock_outline)).color,
      scheme.onSurfaceVariant,
    );
    semantics.dispose();
  });
}
