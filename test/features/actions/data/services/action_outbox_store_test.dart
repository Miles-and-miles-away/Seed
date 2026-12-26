import 'dart:convert';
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
  mascotId: 'm1',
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
        rejected: [_entry('x').copyWith(reason: 'expired')],
      ),
    );

    final loaded = await store().load();
    expect([for (final e in loaded.pending) e.logId], ['a', 'b', 'c']);
    expect(loaded.pending[1].customAction, custom);
    expect(loaded.pending[0].note, 'note a');
    expect(loaded.pending[0].utcOffsetMinutes, 540);
    expect(loaded.pending[0].action, _walk);
    expect(loaded.rejected.single.reason, 'expired');
    expect(loaded.pending[0].mascotId, 'm1');
    expect(loaded.pending[0].toInput().mascotId, 'm1');
  });

  test('reported entries of an older file are dropped', () async {
    await store().save(
      OutboxContents(
        rejected: [
          _entry('told').copyWith(reason: 'expired'),
          _entry('new').copyWith(reason: 'expired'),
        ],
      ),
    );
    final file = File('${dir.path}/action_outbox_u1.json');
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    file.writeAsStringSync(jsonEncode({...json, 'rejectedSeen': 1}));

    expect((await store().load()).rejected.single.logId, 'new');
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

  test('a bad entry is skipped and the good ones are kept', () async {
    await store().save(OutboxContents(pending: [_entry('a'), _entry('b')]));
    final file = File('${dir.path}/action_outbox_u1.json');
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    (json['pending'] as List)[0] = {'logId': 1};
    file.writeAsStringSync(jsonEncode(json));

    await store().load();
    final loaded = await store().load();

    expect([for (final e in loaded.pending) e.logId], ['b']);
    final names = dir.listSync().map((f) => f.uri.pathSegments.last);
    expect(names, hasLength(2));
    expect(
      names.firstWhere((n) => n.contains('corrupt')),
      startsWith('action_outbox_u1.json.corrupt-'),
    );
  });

  test(
    'a read error or an unknown version throws and keeps the file',
    () async {
      final path = '${dir.path}/action_outbox_u1.json';
      Directory(path).createSync();
      await expectLater(store().load(), throwsA(isA<FileSystemException>()));
      Directory(path).deleteSync();

      File(path).writeAsStringSync('{"v": 99, "pending": []}');
      await expectLater(store().load(), throwsFormatException);
      expect(dir.listSync().single.path, path);
    },
  );

  test('delete removes every file of the user and no other', () async {
    final s = store();
    await s.save(OutboxContents(pending: [_entry('a')]));
    for (final name in [
      'action_outbox_u1.json.tmp',
      'action_outbox_u1.json.corrupt-1',
      'action_outbox_u12.json',
    ]) {
      File('${dir.path}/$name').writeAsStringSync('{}');
    }

    await s.delete();

    final names = dir.listSync().map((f) => f.uri.pathSegments.last);
    expect(names, ['action_outbox_u12.json']);
  });
}
