import 'package:flutter_test/flutter_test.dart';
import 'package:my_pulse/main.dart';

void main() {
  testWidgets('MyPulse renders summary header and navigation shell on launch',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyPulseApp());
    await tester.pumpAndSettle();

    expect(find.text('December 2026 so far'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Analytics'), findsWidgets);
    expect(find.text('Tenants'), findsOneWidget);
  });
}
