import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:contacts_manager/data/datasources/local/contact_local_datasource.dart';
import 'package:contacts_manager/presentation/providers/database_provider.dart';

final localDataSourceProvider = Provider<ContactLocalDataSource>((ref) {
  final database = ref.watch(databaseProvider);

  return ContactLocalDataSource(database);
});
