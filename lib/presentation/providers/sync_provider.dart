import 'package:flutter_riverpod/legacy.dart';

import '../../data/services/connectivity_sync_service.dart';

export '../../data/services/connectivity_sync_service.dart' show SyncStatus;

final syncStatusProvider = StateProvider<SyncStatus>((ref) {
  return SyncStatus.idle;
});
