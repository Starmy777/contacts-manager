import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../domain/entities/contact.dart' as domain;
import '../../models/contact_model.dart';
import '../../database/app_database.dart' as db;

class ContactLocalDataSource {
  final db.AppDatabase database;

  ContactLocalDataSource(this.database);

  domain.Contact _mapContact(db.Contact contact, [int retries = 0]) {
    return domain.Contact(
      id: contact.id,
      age: contact.age,
      gender: contact.gender ?? '',
      city: contact.city ?? '',
      state: contact.state ?? '',
      country: contact.country ?? '',
      status: !contact.isSynced
          ? (retries >= 3
                ? domain.ContactStatus.failed
                : domain.ContactStatus.pending)
          : (contact.id < 0
                ? domain.ContactStatus.local
                : domain.ContactStatus.synced),
      name: '${contact.firstName} ${contact.lastName}'.trim(),
      email: contact.email,
      phone: contact.phone,
      address: contact.address,
    );
  }

  Stream<List<domain.Contact>> watchContacts(String query) {
    final term = query.trim().toLowerCase();
    return database.watchRows().map(
      (rows) => rows
          .map((row) => _mapContact(row.$1, row.$2))
          .where(
            (c) =>
                term.isEmpty ||
                [
                  c.name,
                  c.email,
                  c.phone,
                ].any((v) => v.toLowerCase().contains(term)),
          )
          .toList(),
    );
  }

  Future<void> cache(List<ContactModel> page) async {
    await database.transaction(() async {
      final protected = await database.overrides();
      await database.batch((batch) {
        for (final c in page) {
          if (c.id <= 0 || protected.contains(c.id)) continue;
          // Repeated pages must not revive deleted contacts or overwrite local changes.
          batch.insert(
            database.contacts,
            db.ContactsCompanion.insert(
              id: Value(c.id),
              firstName: c.firstName,
              lastName: c.lastName,
              phone: c.phone,
              email: c.email,
              address: Value(c.address),
              image: Value(c.image),
              city: Value(c.city),
              state: Value(c.state),
              country: Value(c.country),
              age: Value(c.age),
              gender: Value(c.gender),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }
      });
    });
  }

  Future<List<domain.Contact>> getContacts() async {
    return (await database.getAllContacts()).map(_mapContact).toList();
  }

  Future<domain.Contact?> getContactById(int id) async {
    final row = await database.getContact(id);
    return row == null || row.isDeleted ? null : _mapContact(row);
  }

  Future<List<domain.Contact>> searchContacts(String query) async {
    return (await database.searchContacts(query)).map(_mapContact).toList();
  }

  Future<void> addContact(domain.Contact contact) {
    return database.transaction(() async {
      final id = await database.generateLocalContactId();
      await _save(contact, id, 'create');
    });
  }

  Future<void> updateContact(domain.Contact contact) {
    return database.transaction(() async {
      final id = contact.id;
      if (id == null || await getContactById(id) == null) {
        throw StateError('Contact no longer exists');
      }
      final pending = await database.getOperationsForContact(id);
      final creating = pending.any((op) => op.operation == 'create');
      // A locally created DummyJSON user has no persistent remote record.
      await _save(
        contact,
        id,
        creating ? 'create' : (id > 0 ? 'update' : null),
      );
    });
  }

  Future<void> _save(domain.Contact contact, int id, String? operation) async {
    final parts = contact.name.trim().split(RegExp(r'\s+'));
    final first = parts.first;
    final last = parts.skip(1).join(' ');
    if (id > 0) await database.preserve(id);
    await database.saveContact(
      db.ContactsCompanion.insert(
        id: Value(id),
        firstName: first,
        lastName: last,
        email: contact.email,
        phone: contact.phone,
        address: Value(contact.address),
        isSynced: Value(operation == null),
      ),
    );

    // Replace stale payloads with one new queue entry per contact.
    await database.removeSyncOperationsForContact(id);
    if (operation == null) return;
    await database.addSyncOperation(
      db.SyncQueueCompanion.insert(
        operation: operation,
        contactId: id,
        payload: Value(
          jsonEncode({
            'firstName': first,
            'lastName': last,
            'email': contact.email,
            'phone': contact.phone,
            'address': contact.address,
          }),
        ),
      ),
    );
  }

  Future<void> deleteContact(int id) {
    return database.transaction(() async {
      await database.removeSyncOperationsForContact(id);
      if (id < 0) {
        await database.deleteContactPermanently(id);
        return;
      }
      await database.preserve(id);
      await database.deleteContact(id);
      await database.addSyncOperation(
        db.SyncQueueCompanion.insert(operation: 'delete', contactId: id),
      );
    });
  }
}
