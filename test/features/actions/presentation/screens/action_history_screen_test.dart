import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/actions/data/models/action_log_model.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/actions/presentation/screens/action_history_screen.dart';
import 'package:seed_app/features/actions/presentation/widgets/action_log_item.dart';
import 'package:seed_app/features/actions/presentation/widgets/sdg_badge.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/widgets/error_display.dart';

import '../../../../helpers/test_helpers.dart';

final _now = DateTime(2026, 4, 19, 18);

ActionLogModel _log(
  String id, {
  required DateTime at,
  int points = 20,
  String name = 'Walk',
  List<String> sdgs = const [],
}) => ActionLogModel(
  id: id,
  actionId: 'walk',
  actionName: name,
  category: 'transport',
  points: points,
  loggedAt: at,
  relatedSdgs: sdgs,
);

Widget _wrap(
  Stream<List<ActionLogModel>> Function(Ref ref) logs, {
  List<ActionModel> library = const [],
}) => createTestWidget(
  overrides: [
    userActionLogsProvider.overrideWith(logs),
    actionLibraryProvider.overrideWith((_) async => library),
    clockProvider.overrideWithValue(() => _now),
  ],
  locale: const Locale('en'),
  child: const ActionHistoryScreen(),
);

void main() {
  testWidgets('shows the empty state when nothing is logged', (tester) async {
    await tester.pumpWidget(_wrap((_) => Stream.value([])));
    await tester.pump();

    expect(find.text('No actions logged yet. Start your journey!'), findsOne);
    expect(find.byType(ActionLogItem), findsNothing);
  });

  testWidgets('groups logs by day, newest day first, with day totals', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        (_) => Stream.value([
          _log('a', at: DateTime(2026, 4, 18, 9), points: 5),
          _log('b', at: DateTime(2026, 4, 19, 8)),
          _log('c', at: DateTime(2026, 4, 19, 12), points: 10),
        ]),
      ),
    );
    await tester.pump();

    expect(find.text('30 pts'), findsOne);
    expect(find.text('5 pts'), findsOne);
    expect(find.byType(ActionLogItem), findsNWidgets(3));
    expect(
      tester.getTopLeft(find.text('Today')).dy,
      lessThan(tester.getTopLeft(find.text('Yesterday')).dy),
    );
  });

  testWidgets('shows the library name in the current language', (tester) async {
    await tester.pumpWidget(
      _wrap(
        (_) => Stream.value([_log('a', at: _now, name: '歩く')]),
        library: const [
          ActionModel(
            id: 'walk',
            nameEn: 'Walk to work',
            nameJa: '歩く',
            category: 'transport',
            points: 20,
            co2Grams: 500,
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Walk to work'), findsOne);
    expect(find.text('歩く'), findsNothing);
  });

  testWidgets('shows SDG badges on a log that has goals', (tester) async {
    await tester.pumpWidget(
      _wrap(
        (_) => Stream.value([
          _log('a', at: _now, sdgs: const ['13', '11']),
          _log('b', at: _now),
        ]),
      ),
    );
    await tester.pump();

    expect(find.byType(SdgBadgeRow), findsOne);
    expect(find.widgetWithText(SdgNumberBadge, '11'), findsOne);
    expect(find.widgetWithText(SdgNumberBadge, '13'), findsOne);
  });

  testWidgets('a full page asks for the next page', (tester) async {
    late ProviderContainer container;
    await tester.pumpWidget(
      _wrap((ref) {
        container = ref.container;
        return Stream.value([
          for (var i = 0; i < actionHistoryPageSize; i++)
            _log('$i', at: _now.subtract(Duration(days: i))),
        ]);
      }),
    );
    await tester.pump();
    expect(container.read(actionHistoryPagesProvider), 1);

    await tester.dragUntilVisible(
      find.byType(CircularProgressIndicator),
      find.byType(ListView),
      const Offset(0, -2000),
      maxIteration: 200,
    );
    await tester.pump();

    expect(container.read(actionHistoryPagesProvider), greaterThan(1));
  });

  testWidgets('loading the next page keeps the scroll position', (
    tester,
  ) async {
    late ProviderContainer container;
    await tester.pumpWidget(
      _wrap((ref) async* {
        container = ref.container;
        final pages = ref.watch(actionHistoryPagesProvider);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        yield [
          for (var i = 0; i < pages * actionHistoryPageSize; i++)
            _log(
              '$i',
              at: _now.subtract(Duration(days: i)),
              name: 'Walk $i',
            ),
        ];
      }),
    );
    expect(find.byType(CircularProgressIndicator), findsOne);
    await tester.pump(const Duration(milliseconds: 10));

    final lastOfFirstPage = find.text('Walk ${actionHistoryPageSize - 1}');
    for (
      var i = 0;
      i < 50 && container.read(actionHistoryPagesProvider) == 1;
      i++
    ) {
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pump();
    }
    await tester.pump();
    expect(lastOfFirstPage, findsOne);
    expect(find.byType(CircularProgressIndicator), findsOne);

    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();
    expect(lastOfFirstPage, findsOne);
    expect(find.text('Walk $actionHistoryPageSize'), findsOne);
    expect(container.read(actionHistoryPagesProvider), 2);
  });

  testWidgets('a failed load offers a retry that reloads', (tester) async {
    var loads = 0;
    await tester.pumpWidget(
      _wrap((_) {
        loads++;
        return loads == 1
            ? Stream.error(StateError('offline'))
            : Stream.value([_log('a', at: _now)]);
      }),
    );
    await tester.pump();
    expect(find.byType(ErrorDisplay), findsOne);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(ErrorDisplay), findsNothing);
    expect(find.byType(ActionLogItem), findsOne);
  });
}
