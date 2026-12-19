import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/connectivity_sync_service.dart';
import 'contact_sync_service_provider.dart';
import 'sync_provider.dart';

final connectivitySyncProvider = Provider<ConnectivitySyncService>((ref) {
  final service = ConnectivitySyncService(
    syncService: ref.watch(contactSyncServiceProvider),
    connectivity: Connectivity(),
    onStatusChanged: (status) {
      ref.read(syncStatusProvider.notifier).state = status;
    },
  );
  ref.onDispose(service.dispose);
  service.startListening();
  return service;
});
