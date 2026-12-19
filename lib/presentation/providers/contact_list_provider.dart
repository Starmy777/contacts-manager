import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/contact.dart';
import 'repository_provider.dart';

final contactListProvider = StreamProvider<List<Contact>>((ref) {
  return ref.watch(contactRepositoryProvider).watchContacts('');
});

final contactSearchProvider = StreamProvider.autoDispose
    .family<List<Contact>, String>((ref, query) {
      return ref.watch(contactRepositoryProvider).watchContacts(query);
    });
