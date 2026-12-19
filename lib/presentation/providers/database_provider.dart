import '../../data/database/open_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:contacts_manager/data/database/app_database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(openContactsDatabase());

  ref.onDispose(database.close);

  return database;
});
