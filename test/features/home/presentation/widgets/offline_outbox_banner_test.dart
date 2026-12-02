import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/home/presentation/widgets/offline_outbox_banner.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

import '../../../../helpers/test_helpers.dart';

final _now = DateTime(2026, 6, 30, 12);

const _walk = ActionModel(
  id: 'walk',
  nameEn: 'Walk',
  nameJa: '歩く',
  category: 'transport',
  points: 20,
  co2Grams: 500,
);

OutboxEntry _entry(String id, {int daysAgo = 0, Duration? age}) => OutboxEntry(
  logId: id,
  action: _walk,
  languageCode: 'en',
  loggedAtMs: _now
      .subtract(age ?? Duration(days: daysAgo))
      .millisecondsSinceEpoch,
  utcOffsetMinutes: 0,
);

class _SyncingOldOutbox extends ActionOutbox {
  @override
  OutboxState build() => OutboxState(
    contents: OutboxContents(pending: [_entry('old', daysAgo: 29)]),
    syncing: true,
  );
}

class _FailedOutbox extends ActionOutbox {
  @override
  OutboxState build() => OutboxState(
    contents: OutboxContents(pending: [_entry('a')]),
    failed: true,
  );
}

void main() {
  late MemoryOutboxStore store;

  Future<void> pumpBanner(
    WidgetTester tester,
    OutboxContents contents, {
    List<Override> overrides = const [],
  }) async {
    store = MemoryOutboxStore(contents);
    await tester.pumpWidget(
      createTestWidget(
        child: const OfflineOutboxBanner(),
        scaffold: true,
        locale: const Locale('en'),
        outbox: outboxOverrides(store: store, offline: true),
        overrides: [
          userIdProvider.overrideWithValue('u1'),
          currentUserDataProvider.overrideWith((_) => Stream.value({})),
          clockProvider.overrideWithValue(() => _now),
          ...overrides,
        ],
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows nothing with an empty outbox', (tester) async {
    await pumpBanner(tester, const OutboxContents());
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('says how many actions wait on this device', (tester) async {
    await pumpBanner(
      tester,
      OutboxContents(pending: [_entry('a'), _entry('b')]),
    );
    expect(
      find.text(
        '2 actions saved on this device. They sync when you are back online.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.close), findsNothing);
  });

  testWidgets('warns when the oldest actions near the age limit', (
    tester,
  ) async {
    await pumpBanner(
      tester,
      OutboxContents(pending: [_entry('old', daysAgo: 28), _entry('new')]),
    );
    expect(
      find.text('Go online within 2 days to keep 1 action.'),
      findsOneWidget,
    );
  });

  for (final (age, text) in [
    (const Duration(days: 27), 'Go online within 3 days to keep 1 action.'),
    (const Duration(days: 29), 'Go online within 1 day to keep 1 action.'),
    (
      const Duration(days: 29, hours: 23, minutes: 30),
      'Go online within 1 day to keep 1 action.',
    ),
  ]) {
    testWidgets('warns at an age of $age', (tester) async {
      await pumpBanner(
        tester,
        OutboxContents(
          pending: [
            _entry('old', age: age),
            _entry('new'),
          ],
        ),
      );
      expect(find.text(text), findsOneWidget);
    });
  }

  testWidgets('gives no warning 4 days before the limit', (tester) async {
    await pumpBanner(
      tester,
      OutboxContents(pending: [_entry('old', daysAgo: 26)]),
    );
    expect(find.textContaining('saved on this device'), findsOneWidget);
  });

  testWidgets('shows the sync, not the age warning, during a sync', (
    tester,
  ) async {
    await pumpBanner(
      tester,
      const OutboxContents(),
      overrides: [actionOutboxProvider.overrideWith(_SyncingOldOutbox.new)],
    );
    expect(find.text('Syncing 1 action'), findsOneWidget);
  });

  testWidgets('says that a failed sync will be tried again', (tester) async {
    await pumpBanner(
      tester,
      const OutboxContents(),
      overrides: [actionOutboxProvider.overrideWith(_FailedOutbox.new)],
    );
    expect(
      find.text('1 action could not sync yet. Seed will try again.'),
      findsOneWidget,
    );
  });

  testWidgets('reports refused actions until the user closes it', (
    tester,
  ) async {
    await pumpBanner(
      tester,
      OutboxContents(rejected: [_entry('a').rejectedFor('expired')]),
    );
    expect(find.text('1 offline action could not be synced.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.byType(Card), findsNothing);
    expect(store.contents.rejectedSeen, 1);
  });
}
