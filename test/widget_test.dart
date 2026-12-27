import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:college_360/features/auth/presentation/college_login_screen.dart';
import 'package:college_360/main.dart';

void main() {
  testWidgets(
    'College 360 shows offline sign-in when Supabase is unconfigured',
    (tester) async {
      await tester.pumpWidget(const College360App());
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(
        find.textContaining('Supabase keys are not passed'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('offline entry works at 320px with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var entered = false;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: CollegeLoginScreen(
          onSignedIn: (_) {},
          onContinueOffline: () => entered = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final offlineButton = find.text('Continue in offline preview');
    await tester.ensureVisible(offlineButton);
    await tester.tap(offlineButton);
    expect(entered, isTrue);
    expect(tester.takeException(), isNull);
  });
}
