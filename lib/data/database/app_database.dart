import 'package:drift/drift.dart';

part 'app_database.g.dart';

class Contacts extends Table {
  IntColumn get id => integer()();

  TextColumn get firstName => text()();

  TextColumn get lastName => text()();

  TextColumn get email => text()();

  TextColumn get phone => text()();

  TextColumn get image => text().nullable()();

  IntColumn get age => integer().nullable()();

  TextColumn get gender => text().nullable()();

  TextColumn get address => text().nullable()();

  TextColumn get city => text().nullable()();

  TextColumn get state => text().nullable()();

  TextColumn get country => text().nullable()();

  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  BoolColumn get isSynced => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get operation => text()();

  IntColumn get contactId => integer()();

  TextColumn get payload => text().nullable()();

  IntColumn get retryCount => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [Contacts, SyncQueue])
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 2;

  // DummyJSON forgets successful edits, so keep local ownership after upload.
  Future<void> _createOverrides() => customStatement(
    'CREATE TABLE IF NOT EXISTS local_overrides (id INTEGER PRIMARY KEY)',
  );
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createOverrides();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await _createOverrides();
        // Older rows have no edit history. Preserve them conservatively.
        await customStatement(
          'INSERT OR IGNORE INTO local_overrides SELECT id FROM contacts WHERE id > 0',
        );
      }
    },
  );
  Future<void> preserve(int id) => customStatement(
    'INSERT OR IGNORE INTO local_overrides(id) VALUES (?)',
    [id],
  );
  Future<Set<int>> overrides() async {
    final rows = await customSelect('SELECT id FROM local_overrides').get();
    return rows.map((r) => r.read<int>('id')).toSet();
  }

  Future<List<Contact>> getAllContacts() {
    return (select(
      contacts,
    )..where((tbl) => tbl.isDeleted.equals(false))).get();
  }

  Future<Contact?> getContact(int contactId) {
    return (select(
      contacts,
    )..where((tbl) => tbl.id.equals(contactId))).getSingleOrNull();
  }

  Future<List<Contact>> searchContacts(String query) {
    return (select(contacts)..where(
          (tbl) =>
              tbl.isDeleted.equals(false) &
              (tbl.firstName.contains(query) |
                  tbl.lastName.contains(query) |
                  tbl.phone.contains(query) |
                  tbl.email.contains(query)),
        ))
        .get();
  }

  Future<void> saveContact(ContactsCompanion contact) async {
    await into(contacts).insertOnConflictUpdate(contact);
  }

  Future<void> deleteContact(int contactId) async {
    await (update(contacts)..where((tbl) => tbl.id.equals(contactId))).write(
      const ContactsCompanion(isDeleted: Value(true), isSynced: Value(false)),
    );
  }

  Future<int> addSyncOperation(SyncQueueCompanion operation) {
    return into(syncQueue).insert(operation);
  }

  Future<List<SyncQueueData>> getPendingOperations() {
    return (select(
      syncQueue,
    )..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)])).get();
  }

  Future<void> removeSyncOperation(int operationId) async {
    await (delete(syncQueue)..where((tbl) => tbl.id.equals(operationId))).go();
  }

  Future<void> markContactsSynced(int contactId) async {
    await (update(contacts)..where((tb1) => tb1.id.equals(contactId))).write(
      const ContactsCompanion(isSynced: Value(true)),
    );
  }

  Future<void> incrementRetryCount(int operationId) async {
    final operation = await (select(
      syncQueue,
    )..where((tb1) => tb1.id.equals(operationId))).getSingleOrNull();

    if (operation != null) {
      await (update(
        syncQueue,
      )..where((tb1) => tb1.id.equals(operationId))).write(
        SyncQueueCompanion(retryCount: Value(operation.retryCount + 1)),
      );
    }
  }

  Future<int> getPendingOperationCount() async {
    final operations = await getPendingOperations();
    return operations.length;
  }

  Future<List<SyncQueueData>> getOperationsForContact(int contactId) {
    return (select(
      syncQueue,
    )..where((tbl) => tbl.contactId.equals(contactId))).get();
  }

  Future<void> removeSyncOperationsForContact(int contactId) async {
    await (delete(
      syncQueue,
    )..where((tbl) => tbl.contactId.equals(contactId))).go();
  }

  Future<void> deleteContactPermanently(int contactId) async {
    await (delete(contacts)..where((tbl) => tbl.id.equals(contactId))).go();
  }

  // One active queue entry per contact. Watching the join also observes retries.
  Stream<List<(Contact, int)>> watchRows() {
    final query =
        select(contacts).join([
            leftOuterJoin(
              syncQueue,
              syncQueue.contactId.equalsExp(contacts.id),
            ),
          ])
          ..where(contacts.isDeleted.equals(false))
          ..orderBy([OrderingTerm.asc(contacts.id)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          (
            row.readTable(contacts),
            row.readTableOrNull(syncQueue)?.retryCount ?? 0,
          ),
      ],
    );
  }

  Future<int> generateLocalContactId() async {
    final query = select(contacts)
      ..where((tbl) => tbl.id.isSmallerThanValue(0))
      ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)])
      ..limit(1);
    final existing = await query.getSingleOrNull();
    return (existing?.id ?? 0) - 1;
  }
}
