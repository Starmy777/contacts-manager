import 'dart:async';
import 'package:go_router/go_router.dart';
import '../providers/page_provider.dart';
import '../../domain/entities/contact.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:contacts_manager/presentation/providers/contact_list_provider.dart';
import 'package:contacts_manager/presentation/providers/repository_provider.dart';

import '../providers/connectivity_sync_provider.dart';
import '../providers/sync_provider.dart';

class ContactListScreen extends ConsumerStatefulWidget {
  const ContactListScreen({super.key});

  @override
  ConsumerState<ContactListScreen> createState() => _ContactListScreenState();
}

class _ContactListScreenState extends ConsumerState<ContactListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _timer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _deleteContact(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Contact'),
        content: const Text('Are you sure you want to delete this contact?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirm != true) return;

    try {
      final repository = ref.read(contactRepositoryProvider);

      await repository.deleteContact(id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contact deleted successfully')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error deleting contact: $e')));
    }
  }

  Timer? _timer;
  void _change(String value) {
    _timer?.cancel();
    void apply() {
      if (mounted) ref.read(pageProvider).search(value.trim());
    }

    if (value.isEmpty) {
      apply();
      return;
    }
    _timer = Timer(const Duration(milliseconds: 350), apply);
  }

  Future<void> _refresh() async {
    final pages = ref.read(pageProvider);
    ref.read(connectivitySyncProvider).requestSync(refresh: true);
    if (pages.query.isNotEmpty)
      await pages.search(pages.query);
    else
      await pages.load(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final pages = ref.watch(pageProvider);
    final status = ref.watch(syncStatusProvider);
    final filtering = pages.query.isNotEmpty;
    final records = filtering
        ? ref.watch(contactSearchProvider(pages.query))
        : ref.watch(contactListProvider);
    final busy = filtering ? pages.searching : pages.loading;
    final failed = filtering ? pages.searchFailed : pages.failed;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (event) {
              if (!filtering &&
                  !pages.failed &&
                  event.metrics.axis == Axis.vertical &&
                  event.metrics.extentAfter < 240 &&
                  (event.scrollDelta ?? 0) > 0) {
                pages.load();
              }
              return false;
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _change,
                      decoration: InputDecoration(
                        hintText: 'Search name or email',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _change('');
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                if (status == SyncStatus.syncing)
                  const SliverToBoxAdapter(child: LinearProgressIndicator()),
                if (status == SyncStatus.offline || status == SyncStatus.failed)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        status == SyncStatus.offline
                            ? 'Offline • Changes are saved here.'
                            : 'Sync failed. Retrying automatically. Tap refresh to retry now.',
                      ),
                    ),
                  ),
                records.when(
                  loading: () => const SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, stack) => SliverToBoxAdapter(
                    child: TextButton(
                      onPressed: () {
                        if (filtering) {
                          ref.invalidate(contactSearchProvider(pages.query));
                        } else {
                          ref.invalidate(contactListProvider);
                        }
                      },
                      child: const Text('Could not read contacts. Retry'),
                    ),
                  ),
                  data: (rows) => rows.isEmpty
                      ? SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Text(
                              busy
                                  ? 'Loading contacts…'
                                  : failed
                                  ? 'No cached results'
                                  : filtering
                                  ? 'No matching contacts'
                                  : status == SyncStatus.offline
                                  ? 'No saved contacts yet. Add one offline or connect to download contacts.'
                                  : 'No contacts yet. Tap + to add one.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : SliverList.builder(
                          itemCount: rows.length,
                          itemBuilder: (_, i) => _row(rows[i]),
                        ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                    child: busy
                        ? const Center(child: CircularProgressIndicator())
                        : failed
                        ? TextButton(
                            onPressed: () => filtering
                                ? pages.search(pages.query)
                                : pages.load(),
                            child: const Text('Download failed • Retry'),
                          )
                        : !filtering && pages.more && pages.connected
                        ? TextButton(
                            onPressed: () => pages.load(),
                            child: const Text('Load more'),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add contact',
        onPressed: () => context.push('/new'),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _row(Contact c) {
    final status = switch (c.status) {
      ContactStatus.failed => 'Failed • retrying',
      ContactStatus.pending => 'Pending',
      ContactStatus.local => 'Saved locally',
      ContactStatus.synced => 'Synced',
    };
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        onTap: () => context.push('/contacts/${c.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 19,
                child: Text(
                  c.displayName.characters.first.toUpperCase(),
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.displayName,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    for (final value in [
                      c.email.isEmpty ? 'No email' : c.email,
                      c.phone.isEmpty ? 'No phone' : c.phone,
                    ])
                      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(
                      status,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: c.status == ContactStatus.failed
                            ? Theme.of(context).colorScheme.error
                            : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') {
                    context.push('/edit', extra: c);
                  } else if (c.id != null) {
                    _deleteContact(c.id!);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
