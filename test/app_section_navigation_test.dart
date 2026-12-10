import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_pulse/models/app_section.dart';

void main() {
  Widget buildTestHarness({required Size surfaceSize}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: surfaceSize),
        child: StatefulBuilder(
          builder: (context, setState) {
            var selectedIndex = 0;
            return Scaffold(
              body: Center(
                child: Text('Active: ${AppSection.fromIndex(selectedIndex).label}'),
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) {
                  setState(() {
                    selectedIndex = AppSection.fromIndex(index).index;
                  });
                },
                destinations: AppSection.values
                    .map(
                      (section) => NavigationDestination(
                        icon: Icon(section.icon),
                        selectedIcon: Icon(section.selectedIcon),
                        label: section.label,
                      ),
                    )
                    .toList(),
              ),
            );
          },
        ),
      ),
    );
  }

  testWidgets(
    'renders all four AppSection labels without overflow on narrow viewport',
    (tester) async {
      final flutterErrors = <FlutterErrorDetails>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        flutterErrors.add(details);
      };
      addTearDown(() => FlutterError.onError = previousOnError);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestHarness(surfaceSize: const Size(360, 800)));
      await tester.pumpAndSettle();

      for (final section in AppSection.values) {
        expect(find.text(section.label), findsOneWidget);
      }

      // Verify tapping a destination updates active state cleanly.
      await tester.tap(find.text(AppSection.tenants.label));
      await tester.pumpAndSettle();
      expect(find.text('Active: Tenants'), findsOneWidget);

      // Verify out-of-bounds index safely falls back to dashboard.
      expect(AppSection.fromIndex(-1), AppSection.dashboard);
      expect(AppSection.fromIndex(99), AppSection.dashboard);

      final hasOverflow = flutterErrors.any(
        (err) => err.exceptionAsString().contains('overflowed'),
      );
      expect(hasOverflow, isFalse);
    },
  );
}
