import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/services/action_scorer.dart';
import 'package:seed_app/shared/models/custom_action_model.dart';

/// One action logged on this device that the server does not have yet.
class OutboxEntry {
  const OutboxEntry({
    required this.logId,
    required this.action,
    required this.languageCode,
    required this.loggedAtMs,
    required this.utcOffsetMinutes,
    this.note,
    this.countsAsUnique = true,
    this.uniqueKey,
    this.customAction,
    this.reason,
  });

  factory OutboxEntry.fromJson(Map<String, dynamic> json) => OutboxEntry(
    logId: json['logId'] as String,
    action: ActionModel.fromJson(
      Map<String, dynamic>.from(json['action'] as Map),
    ),
    languageCode: json['languageCode'] as String,
    loggedAtMs: json['loggedAtMs'] as int,
    utcOffsetMinutes: json['utcOffsetMinutes'] as int,
    note: json['note'] as String?,
    countsAsUnique: json['countsAsUnique'] as bool? ?? true,
    uniqueKey: json['uniqueKey'] as String?,
    customAction: switch (json['customAction']) {
      final Map<dynamic, dynamic> map => CustomAction.fromJson(
        Map<String, dynamic>.from(map),
      ),
      _ => null,
    },
    reason: json['reason'] as String?,
  );

  final String logId;
  final ActionModel action;
  final String languageCode;
  final int loggedAtMs;
  final int utcOffsetMinutes;
  final String? note;
  final bool countsAsUnique;
  final String? uniqueKey;

  /// The banked-saving template the server must create with the log.
  final CustomAction? customAction;

  /// Why the server refused the entry; set only on rejected entries.
  final String? reason;

  DateTime get loggedAt => DateTime.fromMillisecondsSinceEpoch(loggedAtMs);

  OutboxEntry rejectedFor(String why) => OutboxEntry(
    logId: logId,
    action: action,
    languageCode: languageCode,
    loggedAtMs: loggedAtMs,
    utcOffsetMinutes: utcOffsetMinutes,
    note: note,
    countsAsUnique: countsAsUnique,
    uniqueKey: uniqueKey,
    customAction: customAction,
    reason: why,
  );

  ScoringInput toInput() => ScoringInput(
    action: action,
    logId: logId,
    instant: loggedAt,
    utcOffsetMinutes: utcOffsetMinutes,
    languageCode: languageCode,
    note: note,
    countsAsUnique: countsAsUnique,
    uniqueKey: uniqueKey,
  );

  Map<String, dynamic> toJson() => {
    'logId': logId,
    'action': action.toJson(),
    'languageCode': languageCode,
    'loggedAtMs': loggedAtMs,
    'utcOffsetMinutes': utcOffsetMinutes,
    if (note != null) 'note': note,
    'countsAsUnique': countsAsUnique,
    if (uniqueKey != null) 'uniqueKey': uniqueKey,
    if (customAction case final custom?) 'customAction': custom.toJson(),
    if (reason != null) 'reason': reason,
  };
}

/// The outbox file: waiting entries oldest first, and the refused ones.
class OutboxContents {
  const OutboxContents({
    this.pending = const [],
    this.rejected = const [],
    this.rejectedSeen = 0,
  });

  final List<OutboxEntry> pending;
  final List<OutboxEntry> rejected;

  /// How many of [rejected] the user has already dismissed.
  final int rejectedSeen;

  OutboxContents copyWith({
    List<OutboxEntry>? pending,
    List<OutboxEntry>? rejected,
    int? rejectedSeen,
  }) => OutboxContents(
    pending: pending ?? this.pending,
    rejected: rejected ?? this.rejected,
    rejectedSeen: rejectedSeen ?? this.rejectedSeen,
  );
}

/// Persists one user's [OutboxContents] on this device.
abstract interface class OutboxStore {
  Future<OutboxContents> load();

  /// Throws when the write fails, so a log is never silently lost.
  Future<void> save(OutboxContents contents);

  Future<void> delete();
}

const _formatVersion = 1;

/// [OutboxStore] backed by one JSON file per user in the app support
/// directory, written through a temporary file and a rename.
class FileOutboxStore implements OutboxStore {
  FileOutboxStore(
    String userId, {
    Future<Directory> Function() directory = getApplicationSupportDirectory,
  }) : _name = 'action_outbox_$userId.json',
       _directory = directory;

  final String _name;
  final Future<Directory> Function() _directory;
  Future<void> _writes = Future.value();

  Future<File> _file(String name) async =>
      File('${(await _directory()).path}/$name');

  @override
  Future<OutboxContents> load() async {
    final file = await _file(_name);
    try {
      return _decode(await file.readAsString());
    } on PathNotFoundException {
      return const OutboxContents();
    } on Object catch (e, stackTrace) {
      // Kept for recovery by hand; the app continues with an empty outbox.
      final kept = '$_name.corrupt-${DateTime.now().millisecondsSinceEpoch}';
      appLogger.error(
        'Outbox file unreadable, kept as $kept',
        error: e,
        stackTrace: stackTrace,
      );
      await file.rename((await _file(kept)).path);
      return const OutboxContents();
    }
  }

  @override
  Future<void> save(OutboxContents contents) {
    final write = _writes.then((_) => _write(contents));
    _writes = write.then((_) {}, onError: (_) {});
    return write;
  }

  Future<void> _write(OutboxContents contents) async {
    final directory = await _directory();
    await directory.create(recursive: true);
    final temp = await _file('$_name.tmp');
    await temp.writeAsString(_encode(contents), flush: true);
    await temp.rename((await _file(_name)).path);
  }

  @override
  Future<void> delete() async {
    await _writes;
    final file = await _file(_name);
    if (file.existsSync()) await file.delete();
  }
}

String _encode(OutboxContents contents) => jsonEncode({
  'v': _formatVersion,
  'pending': [for (final e in contents.pending) e.toJson()],
  'rejected': [for (final e in contents.rejected) e.toJson()],
  'rejectedSeen': contents.rejectedSeen,
});

OutboxContents _decode(String text) {
  final json = jsonDecode(text) as Map<String, dynamic>;
  if (json['v'] != _formatVersion) {
    throw FormatException('Unknown outbox format ${json['v']}');
  }
  List<OutboxEntry> entries(String key) => [
    for (final e in json[key] as List)
      OutboxEntry.fromJson(Map<String, dynamic>.from(e as Map)),
  ];
  return OutboxContents(
    pending: entries('pending'),
    rejected: entries('rejected'),
    rejectedSeen: json['rejectedSeen'] as int? ?? 0,
  );
}
