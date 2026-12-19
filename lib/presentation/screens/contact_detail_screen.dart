import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../providers/contact_list_provider.dart';

class ContactDetailScreen extends ConsumerWidget {
  final int id;
  const ContactDetailScreen({super.key, required this.id});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contact details')),
      body: ref
          .watch(contactListProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, stack) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(contactListProvider),
                child: const Text('Retry'),
              ),
            ),
            data: (rows) {
              final contact = rows.where((c) => c.id == id).firstOrNull;
              if (contact == null)
                return const Center(child: Text('Contact unavailable'));
              final fields = {
                'Phone': contact.phone,
                'Email': contact.email,
                'Address': [
                  contact.address ?? '',
                  contact.city,
                  contact.state,
                  contact.country,
                ].where((v) => v.isNotEmpty).join(', '),
                if ((contact.age ?? 0) > 0) 'Age': '${contact.age}',
                if (contact.gender.isNotEmpty) 'Gender': contact.gender,
                'Sync status': contact.status.name,
              };
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    contact.displayName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  for (final entry in fields.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.key,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          SelectableText(
                            entry.value.isEmpty ? 'Not provided' : entry.value,
                          ),
                        ],
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: () => context.push('/edit', extra: contact),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit contact'),
                  ),
                ],
              );
            },
          ),
    );
  }
}
