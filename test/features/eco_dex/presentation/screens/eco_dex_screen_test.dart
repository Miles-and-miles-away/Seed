import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/eco_dex/data/eco_dex_entries_data.dart';
import 'package:seed_app/features/eco_dex/presentation/providers/eco_dex_providers.dart';
import 'package:seed_app/features/eco_dex/presentation/screens/eco_dex_screen.dart';
import 'package:seed_app/features/eco_dex/presentation/widgets/eco_dex_category_section.dart';
import 'package:seed_app/features/eco_dex/presentation/widgets/eco_dex_entry_card.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

import '../../../../helpers/test_helpers.dart';
import '../../eco_dex_fixtures.dart';

final _data = EcoDexData(
  categories: const [forestsCategory, oceansCategory],
  entries: [
    ecoDexEntry('oak', nameEn: 'Oak'),
    ecoDexEntry('pine', nameEn: 'Pine'),
    ecoDexEntry('kelp', nameEn: 'Kelp', category: 'oceans'),
  ],
);

Widget _wrap(
  Widget child, {
  Future<EcoDexData> Function(Ref ref)? data,
  List<String> discovered = const ['oak'],
  Locale locale = const Locale('en'),
}) => createTestWidget(
  overrides: [
    userOverride(const AppUserModel(uid: 'u', email: 'e')),
    ecoDexDataProvider.overrideWith(data ?? (_) async => _data),
    ecoDexDiscoveredProvider.overrideWith((_) => discovered),
    ecoDexAvailableIconsProvider.overrideWith((_) async => <String>{}),
  ],
  locale: locale,
  scaffold: true,
  child: child,
);

void main() {
  group('EcoDexScreen', () {
    testWidgets('shows a section for each category', (tester) async {
      sizeViewport(tester);
      await tester.pumpWidget(_wrap(const EcoDexScreen()));
      expect(find.byType(SkeletonGrid), findsOne);
      await tester.pump();

      // The first frame with data holds everything, so nothing moves later.
      expect(find.text('1/2'), findsOne);
      expect(find.text('0/1'), findsOne);
      expect(find.byType(EcoDexCategorySection), findsNWidgets(2));
      expect(find.text('Forests'), findsOne);
      expect(find.text('Oceans'), findsOne);
      expect(find.byType(EcoDexEntryCard), findsNWidgets(3));
    });

    testWidgets('a failed load offers a retry that reloads', (tester) async {
      sizeViewport(tester);
      var loads = 0;
      await tester.pumpWidget(
        _wrap(
          const EcoDexScreen(),
          data: (_) async =>
              ++loads == 1 ? throw StateError('no asset') : _data,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(ErrorDisplay), findsOne);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.byType(ErrorDisplay), findsNothing);
      expect(find.text('Forests'), findsOne);
    });
  });

  group('EcoDexCategorySection', () {
    Widget section({Locale locale = const Locale('en')}) => _wrap(
      CustomScrollView(
        slivers: [
          EcoDexCategorySection(
            category: forestsCategory,
            locale: locale.languageCode,
          ),
        ],
      ),
      locale: locale,
    );

    testWidgets('shows only its own entries and its progress', (tester) async {
      sizeViewport(tester);
      await tester.pumpWidget(section());
      await tester.pump();
      await tester.pump();

      expect(find.text('Forests'), findsOne);
      expect(find.text('1/2'), findsOne);
      expect(find.byType(EcoDexEntryCard), findsNWidgets(2));
      expect(find.text('Oak'), findsOne);
      expect(find.text('Pine'), findsNothing);
      expect(find.text('Kelp'), findsNothing);
    });

    testWidgets('uses the category name of the locale', (tester) async {
      sizeViewport(tester);
      await tester.pumpWidget(section(locale: const Locale('ja')));
      await tester.pump();
      await tester.pump();

      expect(find.text('森'), findsOne);
    });
  });
}
