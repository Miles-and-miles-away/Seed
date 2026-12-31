// Mocks are the only way to make a query report it came from the cache.
// ignore_for_file: subtype_of_sealed_class, avoid_implementing_value_types

import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/actions/data/datasources/action_library_remote_datasource.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

class _MockFirestore extends Mock implements FirebaseFirestore {}

class _MockCollection extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class _MockQuery extends Mock implements Query<Map<String, dynamic>> {}

class _MockSnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

void main() {
  setUpAll(() => registerFallbackValue(const GetOptions()));

  late FakeFirebaseFirestore fakeFirestore;
  late ActionLibraryRemoteDataSource dataSource;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    dataSource = ActionLibraryRemoteDataSource(firestore: fakeFirestore);
  });

  Future<void> seedAction(
    String id, {
    bool isActive = true,
    int sortOrder = 0,
  }) async {
    await fakeFirestore
        .collection(AppConstants.collectionActionLibrary)
        .doc(id)
        .set({
          'nameEn': 'Action $id',
          'nameJa': 'Action $id JA',
          'category': 'energy',
          'points': 10,
          'co2Grams': 100,
          'isActive': isActive,
          'sortOrder': sortOrder,
          'relatedSdgs': ['7'],
        });
  }

  group('ActionLibraryRemoteDataSource', () {
    group('getActions', () {
      test('returns active actions ordered by sortOrder', () async {
        await seedAction('z', sortOrder: 3);
        await seedAction('a', sortOrder: 1);
        await seedAction('m', sortOrder: 2);
        await seedAction('inactive', isActive: false);

        final result = await dataSource.getActions();

        expect(result.map((a) => a.id), ['a', 'm', 'z']);
      });

      test('returns empty list when no actions', () async {
        final result = await dataSource.getActions();

        expect(result, isEmpty);
      });

      group('server reads', () {
        late Directory dir;
        late List<Source> sources;
        late DateTime now;
        late bool cached;
        late bool offline;
        Completer<void>? server;

        setUp(() async {
          dir = await Directory.systemTemp.createTemp('action_library');
          addTearDown(() => dir.delete(recursive: true));
          sources = [];
          now = DateTime(2026, 6, 17, 9);
          cached = true;
          offline = false;
          server = null;
        });

        /// A data source as a fresh app start makes it.
        ActionLibraryRemoteDataSource start({
          Future<Directory> Function()? directory,
        }) {
          final firestore = _MockFirestore();
          final collection = _MockCollection();
          final query = _MockQuery();
          when(
            () => firestore.collection(AppConstants.collectionActionLibrary),
          ).thenReturn(collection);
          when(
            () => collection.where(AppConstants.fieldIsActive, isEqualTo: true),
          ).thenReturn(query);
          when(
            () => query.orderBy(AppConstants.fieldSortOrder),
          ).thenReturn(query);
          when(() => query.get(any())).thenAnswer((invocation) async {
            final source =
                (invocation.positionalArguments.first as GetOptions).source;
            sources.add(source);
            if (source == Source.server) await server?.future;
            if (source == Source.server && offline) {
              throw FirebaseException(plugin: 'firestore', code: 'unavailable');
            }
            final docs = await fakeFirestore
                .collection(AppConstants.collectionActionLibrary)
                .get();
            final snapshot = _MockSnapshot();
            when(
              () => snapshot.docs,
            ).thenReturn(source == Source.cache && !cached ? [] : docs.docs);
            return snapshot;
          });
          return ActionLibraryRemoteDataSource(
            firestore: firestore,
            clock: () => now,
            directory:
                directory ?? () async => Directory('${dir.path}/support'),
          );
        }

        /// Opens the app and returns how often it read the server.
        Future<int> open([ActionLibraryRemoteDataSource? source]) async {
          sources.clear();
          final actions = await (source ?? start()).getActions();
          expect(actions, hasLength(1));
          await Future<void>.delayed(const Duration(milliseconds: 100));
          expect(sources.first, Source.cache);
          return sources.where((s) => s == Source.server).length;
        }

        setUp(() => seedAction('a'));

        test('happen on the first open of a day only', () async {
          expect(await open(), 1);
          expect(await open(), 0);
          now = DateTime(2026, 6, 17, 23, 59);
          expect(await open(), 0);
          now = DateTime(2026, 6, 18, 0, 1);
          expect(await open(), 1);
          expect(await open(), 0);
        });

        test('happen on a new day in an app that stayed open', () async {
          final source = start();
          expect(await open(source), 1);
          expect(await open(source), 0);
          now = DateTime(2026, 6, 18, 8);
          expect(await open(source), 1);
        });

        test('repeat until one succeeds', () async {
          offline = true;
          expect(await open(), 1);
          expect(await open(), 1);
          offline = false;
          expect(await open(), 1);
          expect(await open(), 0);
        });

        test('happen at once on an empty cache, which counts', () async {
          cached = false;
          expect(await open(), 1);
          cached = true;
          expect(await open(), 0);
          cached = false;
          expect(await open(), 1);
        });

        test('stay possible for a repair, which counts too', () async {
          final source = start();
          await source.getServerActions();
          await source.getServerActions();
          expect(sources, [Source.server, Source.server]);
          expect(await open(source), 0);
          expect(await open(), 0);
        });

        test('share one read when opens overlap', () async {
          for (final hasCache in [true, false]) {
            cached = hasCache;
            sources.clear();
            now = now.add(const Duration(days: 1));
            final source = start();
            await Future.wait([source.getActions(), source.getActions()]);
            await Future<void>.delayed(const Duration(milliseconds: 100));
            expect(sources.where((s) => s == Source.server), hasLength(1));
          }
        });

        test(
          'do not hold up an open, and count for the day they began',
          () async {
            server = Completer<void>();
            now = DateTime(2026, 6, 17, 23, 59);
            final source = start();
            expect(await open(source), 1);
            now = DateTime(2026, 6, 18, 0, 1);
            server!.complete();
            await Future<void>.delayed(const Duration(milliseconds: 100));
            expect(await open(source), 1);
          },
        );

        test('use the app clock', () {
          final container = ProviderContainer(
            overrides: [
              firestoreProvider.overrideWithValue(fakeFirestore),
              clockProvider.overrideWithValue(() => now),
            ],
          );
          addTearDown(container.dispose);
          expect(container.read(actionLibraryDataSourceProvider).clock(), now);
        });

        test('do not wait for the disk', () async {
          final disk = Completer<Directory>();
          final source = start(directory: () => disk.future);
          expect(await source.getServerActions(), hasLength(1));
          expect(await open(source), 0);
        });
      });
    });
  });
}
