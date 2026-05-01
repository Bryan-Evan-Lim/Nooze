// Basic smoke test for WakeForce
import 'package:flutter_test/flutter_test.dart';
import 'package:nooze/main.dart';

void main() {
  testWidgets('WakeForce app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const NoozeApp(showOnboarding: false));
    expect(find.text('WakeForce'), findsWidgets);
  });
}
