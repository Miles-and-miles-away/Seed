import 'dart:io' show FileSystemException;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/home/presentation/widgets/refused_actions_banner.dart';
import 'package:seed_app/features/home/presentation/widgets/sync_icon_button.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/widgets/messages.dart';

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

class _LoggedOnlineOutbox extends ActionOutbox {
  @override
  OutboxState build() => OutboxState(
    contents: OutboxContents(pending: [_entry('a')]),
    loggedOnline: const {'a'},
  );
}

class _SyncedOnTapOutbox extends _FailedOutbox {
  int drains = 0;

  @override
  Future<void> drain({bool retryNow = false}) async {
    drains++;
    state = OutboxState();
  }
}

class _RejectedOnTapOutbox extends _FailedOutbox {
  @override
  Future<void> drain({bool retryNow = false}) async {
    state = OutboxState(
      contents: OutboxContents(
        rejected: [_entry('a').copyWith(reason: 'refused')],
      ),
    );
  }
}

class _ReadOnlyStore extends MemoryOutboxStore {
  _ReadOnlyStore(super.contents);

  @override
  Future<void> save(OutboxContents contents) =>
      Future.error(const FileSystemException('read-only'));
}

void main() {
  late MemoryOutboxStore store;

  Future<void> pumpButton(
    WidgetTester tester,
    OutboxContents contents, {
    List<Override> overrides = const [],
    MemoryOutboxStore? customStore,
  }) async {
    store = customStore ?? MemoryOutboxStore(contents);
    await tester.pumpWidget(
      createTestWidget(
        child: const Column(
          children: [SyncIconButton(), RefusedActionsBanner()],
        ),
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

  testWidgets('hides with an empty outbox', (tester) async {
    await pumpButton(tester, const OutboxContents());
    expect(find.byIcon(Icons.sync), findsNothing);
  });

  testWidgets('shows with a badge while actions wait', (tester) async {
    await pumpButton(
      tester,
      OutboxContents(pending: [_entry('a'), _entry('b')]),
    );
    expect(find.byIcon(Icons.sync), findsOneWidget);
    expect(find.byType(Badge), findsOneWidget);
    expect(
      find.byTooltip(
        '2 actions saved on this device. They sync automatically.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('hides while only actions logged online wait', (tester) async {
    await pumpButton(
      tester,
      const OutboxContents(),
      overrides: [actionOutboxProvider.overrideWith(_LoggedOnlineOutbox.new)],
    );
    expect(find.byIcon(Icons.sync), findsNothing);
  });

  testWidgets('offers a retry after a failed sync', (tester) async {
    await pumpButton(
      tester,
      const OutboxContents(),
      overrides: [actionOutboxProvider.overrideWith(_FailedOutbox.new)],
    );
    expect(find.byTooltip('Sync failed. Tap to retry.'), findsOneWidget);
  });

  testWidgets('warns when the oldest actions near the age limit', (
    tester,
  ) async {
    await pumpButton(
      tester,
      OutboxContents(pending: [_entry('old', daysAgo: 28), _entry('new')]),
    );
    expect(
      find.byTooltip('Go online within 2 days to keep 1 action.'),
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
      await pumpButton(
        tester,
        OutboxContents(
          pending: [
            _entry('old', age: age),
            _entry('new'),
          ],
        ),
      );
      expect(find.byTooltip(text), findsOneWidget);
    });
  }

  testWidgets('gives no warning 4 days before the limit', (tester) async {
    await pumpButton(
      tester,
      OutboxContents(pending: [_entry('old', daysAgo: 26)]),
    );
    expect(
      find.byTooltip('1 action saved on this device. It syncs automatically.'),
      findsOneWidget,
    );
  });

  testWidgets('ignores taps during a sync', (tester) async {
    await pumpButton(
      tester,
      const OutboxContents(),
      overrides: [actionOutboxProvider.overrideWith(_SyncingOldOutbox.new)],
    );
    expect(find.byTooltip('Syncing 1 action'), findsOneWidget);
    final button = tester.widget<IconButton>(find.byType(IconButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('a tap retries now and reports the sync', (tester) async {
    late _SyncedOnTapOutbox outbox;
    await pumpButton(
      tester,
      const OutboxContents(),
      overrides: [
        actionOutboxProvider.overrideWith(() => outbox = _SyncedOnTapOutbox()),
      ],
    );
    await tester.tap(find.byIcon(Icons.sync));
    await tester.pump();

    expect(outbox.drains, 1);
    expect(find.text('All actions synced.'), findsOneWidget);
    expect(find.byIcon(Icons.sync), findsNothing);
  });

  testWidgets('a tap that ends in a refusal reports only the refusal', (
    tester,
  ) async {
    await pumpButton(
      tester,
      const OutboxContents(),
      overrides: [actionOutboxProvider.overrideWith(_RejectedOnTapOutbox.new)],
    );
    await tester.tap(find.byIcon(Icons.sync));
    await tester.pump();
    await tester.pump();

    expect(find.text('All actions synced.'), findsNothing);
    expect(find.textContaining('could not be synced.'), findsOneWidget);
  });

  testWidgets('a tap while offline says the actions still wait', (
    tester,
  ) async {
    await pumpButton(tester, OutboxContents(pending: [_entry('a')]));
    await tester.tap(find.byIcon(Icons.sync));
    await tester.pump();

    expect(
      findMessage('1 action saved on this device. It syncs automatically.'),
      findsOneWidget,
    );
  });

  testWidgets('reports refused actions once', (tester) async {
    await pumpButton(
      tester,
      OutboxContents(rejected: [_entry('a').copyWith(reason: 'expired')]),
    );
    expect(find.textContaining('could not be synced.'), findsOneWidget);
    expect(find.textContaining('Walk'), findsOneWidget);
    expect(find.textContaining('30 days'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(store.contents.rejected, hasLength(1));

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be synced.'), findsNothing);
    expect(store.contents.rejected, isEmpty);

    final seen = store.contents;
    await tester.pumpWidget(const SizedBox());
    await pumpButton(tester, seen);
    expect(find.textContaining('could not be synced.'), findsNothing);
  });

  for (final (count, more) in [
    (2, null),
    (3, 'and 1 more'),
    (20, 'and 18 more'),
  ]) {
    testWidgets('names two of $count refused actions', (tester) async {
      await pumpButton(
        tester,
        OutboxContents(
          rejected: [
            for (var i = 0; i < count; i++)
              _entry('$i').copyWith(reason: 'expired'),
          ],
        ),
      );

      expect(find.textContaining('Walk'), findsNWidgets(2));
      expect(
        find.textContaining(RegExp('^and ')),
        more == null ? findsNothing : findsOneWidget,
      );
      if (more != null) expect(find.text(more), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(MaterialBanner), findsNothing);
      expect(store.contents.rejected, isEmpty);
    });
  }

  testWidgets('a screen reader announces refused actions', (tester) async {
    await pumpButton(
      tester,
      OutboxContents(rejected: [_entry('a').copyWith(reason: 'expired')]),
    );
    expect(
      find.ancestor(
        of: find.byType(MaterialBanner),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.liveRegion ?? false),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a refusal holds back no other message', (tester) async {
    await pumpButton(
      tester,
      OutboxContents(rejected: [_entry('a').copyWith(reason: 'expired')]),
    );
    showMessage(
      ScaffoldMessenger.of(tester.element(find.byType(SyncIconButton))),
      'Action logged!',
    );
    await tester.pumpAndSettle();
    expect(findMessage('Action logged!'), findsOneWidget);
    expect(find.textContaining('could not be synced.'), findsOneWidget);
    expect(store.contents.rejected, hasLength(1));
  });

  testWidgets('a refusal the app closed on is reported again', (tester) async {
    final refused = OutboxContents(
      rejected: [_entry('a').copyWith(reason: 'expired')],
    );
    await pumpButton(tester, refused);
    final kept = store.contents;
    await tester.pumpWidget(const SizedBox());

    await pumpButton(tester, kept);
    expect(find.textContaining('could not be synced.'), findsOneWidget);
  });

  testWidgets('a failed save of the acknowledgement is handled', (
    tester,
  ) async {
    await pumpButton(
      tester,
      const OutboxContents(),
      customStore: _ReadOnlyStore(
        OutboxContents(rejected: [_entry('a').copyWith(reason: 'expired')]),
      ),
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    expect(find.textContaining('could not be synced.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
