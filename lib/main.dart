import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'domain/entities/contact.dart';
import 'presentation/screens/contact_list_screen.dart';
import 'presentation/screens/contact_form_screen.dart';
import 'presentation/screens/contact_detail_screen.dart';

void main() => runApp(const ProviderScope(child: MyApp()));

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, state) => const ContactListScreen()),
      GoRoute(path: '/new', builder: (_, state) => const ContactFormScreen()),
      GoRoute(
        path: '/edit',
        builder: (_, state) =>
            ContactFormScreen(contact: state.extra! as Contact),
      ),
      GoRoute(
        path: '/contacts/:id',
        builder: (_, state) =>
            ContactDetailScreen(id: int.parse(state.pathParameters['id']!)),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class MyApp extends ConsumerWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Contacts Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xff166653),
        useMaterial3: true,
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
