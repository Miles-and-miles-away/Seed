import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/services/action_outbox_store.dart';
import 'package:seed_app/shared/models/custom_action_model.dart';

const _walk = ActionModel(
  id: 'walk',
  nameEn: 'Walk',
  nameJa: '歩く',
  category: 'transport',
  points: 20,
  co2Grams: 500,
);

OutboxEntry _entry(String id, {CustomAction? custom}) => OutboxEntry(
  logId: id,
  action: _walk,
  languageCode: 'ja',
  loggedAtMs: 1000,
  utcOffsetMinutes: 540,
  note: 'note $id',
  uniqueKey: 'key',
  customAction: custom,
);

void main() {
  late Directory dir;
  FileOutboxStore store() => FileOutboxStore('u1', directory: () async => dir);

  setUp(() => dir = Directory.systemTemp.createTempSync('outbox_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('a missing file gives an empty outbox', () async {
    final contents = await store().load();
    expect(contents.pending, isEmpty);
    expect(contents.rejected, isEmpty);
  });

  test('entries survive a new store instance, in order', () async {
    const custom = CustomAction(
      id: 'c1',
      name: 'Banked',
      co2Grams: 300,
      points: 6,
      category: 'transport',
      relatedSdgs: ['13'],
    );
    await store().save(
      OutboxContents(
        pending: [
          _entry('a'),
          _entry('b', custom: custom),
          _entry('c'),
        ],
        rejected: [_entry('x').rejectedFor('expired')],
        rejectedSeen: 1,
      ),
    );

    final loaded = await store().load();
    expect([for (final e in loaded.pending) e.logId], ['a', 'b', 'c']);
    expect(loaded.pending[1].customAction, custom);
    expect(loaded.pending[0].note, 'note a');
    expect(loaded.pending[0].utcOffsetMinutes, 540);
    expect(loaded.pending[0].action, _walk);
    expect(loaded.rejected.single.reason, 'expired');
    expect(loaded.rejectedSeen, 1);
  });

  test('a corrupt file gives an empty outbox and is kept aside', () async {
    File('${dir.path}/action_outbox_u1.json').writeAsStringSync('{oops');

    final contents = await store().load();

    expect(contents.pending, isEmpty);
    final names = dir.listSync().map((f) => f.uri.pathSegments.last);
    expect(names.single, startsWith('action_outbox_u1.json.corrupt-'));
  });

  test('a file that is not text is kept aside too', () async {
    File('${dir.path}/action_outbox_u1.json').writeAsBytesSync([0xff, 0xfe]);

    final contents = await store().load();

    expect(contents.pending, isEmpty);
    final names = dir.listSync().map((f) => f.uri.pathSegments.last);
    expect(names.single, startsWith('action_outbox_u1.json.corrupt-'));
  });

  test('delete removes the file', () async {
    final s = store();
    await s.save(OutboxContents(pending: [_entry('a')]));
    await s.delete();
    expect((await store().load()).pending, isEmpty);
  });
}
