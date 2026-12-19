import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/contact_sync_service.dart';
import 'database_provider.dart';
import 'remote_datasource_provider.dart';

final contactSyncServiceProvider = Provider<ContactSyncService>((ref) {
  return ContactSyncService(
    database: ref.watch(databaseProvider),
    remoteDataSource: ref.watch(remoteDataSourceProvider),
  );
});
