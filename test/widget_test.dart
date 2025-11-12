import 'package:flutter_test/flutter_test.dart';
import 'package:safeher_app/main.dart';

void main() {
  testWidgets('Login page UI and navigation test', (WidgetTester tester) async {
    // Launch app
    await tester.pumpWidget(const MyApp());

    // Check initial UI elements
    expect(find.text('SafeHer Login'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    // Enter mock login details
    await tester.enterText(find.byType(TextField).first, 'user@example.com');
    await tester.enterText(find.byType(TextField).last, '12345');

    // Tap login button
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // Verify navigation to HomePage
    expect(find.text('Welcome to SafeHer!'), findsOneWidget);
  });
}
