import 'dart:convert';
import 'package:contacts_manager/data/database/app_database.dart'
    show AppDatabase;
import 'package:contacts_manager/data/datasources/local/contact_local_datasource.dart';
import 'package:contacts_manager/data/datasources/remote/contact_remote_datasource.dart';
import 'package:contacts_manager/data/models/contact_model.dart';
import 'package:contacts_manager/data/repositories/contact_repository_impl.dart';
import 'package:contacts_manager/data/services/contact_sync_service.dart';
import 'package:contacts_manager/domain/entities/contact.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';
import 'package:mocktail/mocktail.dart';

class Remote extends Mock implements ContactRemoteDataSource {}

void main() {
  late AppDatabase db;
  late Remote remote;
  late ContactRepositoryImpl repo;
  late ContactSyncService sync;
  final sample = ContactModel.fromJson({
    'id': 1,
    'firstName': 'Jo',
    'lastName': 'Lee',
    'email': 'jo@example.com',
    'phone': '9876543210',
  });
  const draft = Contact(
    name: 'Mira Rao',
    email: 'mira@example.org',
    phone: '9876543210',
  );
  const edit = Contact(
    id: 1,
    name: 'Local name',
    email: 'jo@example.com',
    phone: '9876543210',
  );
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    remote = Remote();
    repo = ContactRepositoryImpl(
      localDataSource: ContactLocalDataSource(db),
      remote: remote,
      requestSync: () {},
    );
    sync = ContactSyncService(database: db, remoteDataSource: remote);
  });
  tearDown(() async {
    await db.close();
  });
  Future<void> seed() async {
    when(
      () => remote.getContacts(skip: 0, limit: 20),
    ).thenAnswer((_) async => [sample]);
    expect(await repo.fetchPage(0, 20), isFalse);
  }

  test(
    'offline create, edit and delete coalesce without network calls',
    () async {
      await repo.addContact(draft);
      final row = (await repo.watchContacts('MIRA RAO').first).single;
      expect(row.status, ContactStatus.pending);
      expect(row.id, lessThan(0));
      await repo.updateContact(
        Contact(
          id: row.id,
          name: 'Mira S',
          email: draft.email,
          phone: draft.phone,
        ),
      );
      final op = (await db.getPendingOperations()).single;
      expect(op.operation, 'create');
      expect(jsonDecode(op.payload!)['lastName'], 'S');
      await repo.deleteContact(row.id!);
      expect(await repo.getContacts(), isEmpty);
      expect(await db.getPendingOperations(), isEmpty);
      verifyZeroInteractions(remote);
    },
  );
  test(
    'edit followed by delete leaves only a delete, even after a repeated page',
    () async {
      await seed();
      await repo.updateContact(edit);
      await seed();
      expect((await repo.getContactById(1))!.name, 'Local name');
      await repo.deleteContact(1);
      expect((await db.getPendingOperations()).single.operation, 'delete');
      when(() => remote.deleteContact(1)).thenAnswer((_) async {});
      expect(await sync.syncContacts(), isTrue);
      await seed();
      expect(await repo.getContacts(), isEmpty);
      expect(await db.getPendingOperations(), isEmpty);
    },
  );
  test(
    'failed upload is retained, throttled, visible and can recover',
    () async {
      await repo.addContact(draft);
      when(() => remote.addContact(any())).thenThrow(Exception('offline'));
      expect(await sync.syncContacts(), isFalse);
      expect(sync.nextRetry, isNotNull);
      await sync.syncContacts();
      verify(() => remote.addContact(any())).called(1);
      await sync.syncContacts(refresh: true);
      await sync.syncContacts(refresh: true);
      expect(
        (await repo.watchContacts('').first).single.status,
        ContactStatus.failed,
      );
      when(() => remote.addContact(any())).thenAnswer((_) async => sample);
      expect(await sync.syncContacts(refresh: true), isTrue);
      expect(await db.getPendingOperations(), isEmpty);
      expect((await repo.getContacts()).single.id, lessThan(0));
    },
  );
  test(
    'a failure on page two keeps the first page available offline',
    () async {
      await seed();
      when(
        () => remote.getContacts(skip: 20, limit: 20),
      ).thenThrow(Exception('offline'));
      await expectLater(repo.fetchPage(20, 20), throwsException);
      expect((await repo.watchContacts('JO@').first).single.name, 'Jo Lee');
    },
  );
  test('old upload completion cannot clear a newer edit', () async {
    await seed();
    await repo.updateContact(edit);
    when(() => remote.updateContact(1, any())).thenAnswer((_) async {
      await repo.updateContact(
        const Contact(
          id: 1,
          name: 'New',
          email: 'new@example.org',
          phone: '1234567890',
        ),
      );
      return sample;
    });
    await sync.syncContacts();
    expect((await db.getPendingOperations()).single.payload, contains('New'));
    expect(
      (await repo.watchContacts('').first).single.status,
      ContactStatus.pending,
    );
  });
  test('retry delay doubles and caps at one minute', () {
    expect(
      [for (var n = 1; n <= 7; n++) ContactSyncService.backoff(n).inSeconds],
      [2, 4, 8, 16, 32, 60, 60],
    );
  });
  test('contact JSON round trip includes address', () {
    expect(ContactModel.fromJson(sample.toJson()), sample);
  });
}
