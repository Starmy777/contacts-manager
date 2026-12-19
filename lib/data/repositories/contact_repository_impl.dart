import '../datasources/remote/contact_remote_datasource.dart';
import 'package:contacts_manager/domain/entities/contact.dart';
import 'package:contacts_manager/domain/repositories/contact_repository.dart';

import 'package:contacts_manager/data/datasources/local/contact_local_datasource.dart';

class ContactRepositoryImpl implements ContactRepository {
  final ContactLocalDataSource localDataSource;
  final ContactRemoteDataSource remote;
  final void Function() requestSync;

  ContactRepositoryImpl({
    required this.localDataSource,
    required this.remote,
    required this.requestSync,
  });

  @override
  Future<bool> fetchPage(int skip, int limit) async {
    final page = await remote.getContacts(skip: skip, limit: limit);
    await localDataSource.cache(page);
    return page.length == limit;
  }

  @override
  Future<void> cacheSearch(String query) async {
    if (query.trim().isEmpty) return;
    await localDataSource.cache(await remote.searchContacts(query));
  }

  @override
  Stream<List<Contact>> watchContacts(String query) {
    return localDataSource.watchContacts(query);
  }

  // FETCH CONTACTS FROM LOCAL DATABASE

  @override
  Future<List<Contact>> getContacts() async {
    return await localDataSource.getContacts();
  }

  // FETCH A SINGLE CONTACT FROM LOCAL DATABASE

  @override
  Future<Contact?> getContactById(int id) async {
    return await localDataSource.getContactById(id);
  }

  // SEARCH CONTACTS IN LOCAL DATABASE

  @override
  Future<List<Contact>> searchContacts(String query) async {
    return await localDataSource.searchContacts(query);
  }

  // ADD CONTACT

  @override
  Future<void> addContact(Contact contact) async {
    await localDataSource.addContact(contact);
    requestSync();
  }

  // UPDATE CONTACT

  @override
  Future<void> updateContact(Contact contact) async {
    await localDataSource.updateContact(contact);
    requestSync();
  }

  // DELETE CONTACT

  @override
  Future<void> deleteContact(int id) async {
    await localDataSource.deleteContact(id);
    requestSync();
  }
}
