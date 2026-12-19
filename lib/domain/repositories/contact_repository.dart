import 'package:contacts_manager/domain/entities/contact.dart';

abstract class ContactRepository {
  Future<bool> fetchPage(int skip, int limit);
  Future<void> cacheSearch(String query);
  Stream<List<Contact>> watchContacts(String query);

  Future<List<Contact>> getContacts();

  Future<Contact?> getContactById(int id);

  Future<void> addContact(Contact contact);

  Future<void> updateContact(Contact contact);

  Future<void> deleteContact(int id);

  Future<List<Contact>> searchContacts(String query);
}
