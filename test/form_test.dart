import 'package:contacts_manager/presentation/screens/contact_form_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('empty form shows inline errors before saving', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ContactFormScreen())),
    );
    final save = find.text('Save Contact');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Please enter name'), findsOneWidget);
    expect(find.text('Please enter email'), findsOneWidget);
    expect(find.text('Please enter phone number'), findsOneWidget);
  });
}
