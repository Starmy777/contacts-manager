import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:contacts_manager/data/datasources/remote/contact_remote_datasource.dart';
import 'api_provider.dart';

final remoteDataSourceProvider = Provider<ContactRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);

  return ContactRemoteDataSource(apiClient);
});
