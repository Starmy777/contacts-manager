import 'contact_pages.dart';

import 'package:flutter_riverpod/legacy.dart';

import 'repository_provider.dart';
import 'sync_provider.dart';

final pageProvider = ChangeNotifierProvider<ContactPages>((ref) {
  final pages = ContactPages(ref.watch(contactRepositoryProvider));
  ref.listen(syncStatusProvider, (_, status) {
    if (status == SyncStatus.offline) pages.offline();
    if (status != SyncStatus.offline && status != SyncStatus.idle)
      pages.online();
  }, fireImmediately: true);
  return pages;
});
