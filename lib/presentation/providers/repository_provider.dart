import 'remote_datasource_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:contacts_manager/domain/repositories/contact_repository.dart';
import 'package:contacts_manager/data/repositories/contact_repository_impl.dart';
import 'package:contacts_manager/presentation/providers/local_datasource_provider.dart';
import 'package:contacts_manager/presentation/providers/connectivity_sync_provider.dart';

final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  return ContactRepositoryImpl(
    remote: ref.watch(remoteDataSourceProvider),
    localDataSource: ref.watch(localDataSourceProvider),
    requestSync: ref.watch(connectivitySyncProvider).requestSync,
  );
});
