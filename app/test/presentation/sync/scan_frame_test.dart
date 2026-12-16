import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/sync/widgets/scan_frame.dart';

void main() {
  Future<void> pumpFrame(
    WidgetTester tester,
    ScanStatus status, {
    bool still = false,
  }) async {
    // Phone width: the narrowest the scanner is used at.
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: OrbitTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(320, 640),
            disableAnimations: still,
          ),
          child: Scaffold(body: ScanFrame(status: status)),
        ),
      ),
    );
  }

  testWidgets('looking: the line keeps sweeping, no check', (tester) async {
    await pumpFrame(tester, ScanStatus.searching);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.binding.hasScheduledFrame, isTrue);
    expect(find.bySemanticsLabel('Code found'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('found: the check pops in and the frame settles', (tester) async {
    await pumpFrame(tester, ScanStatus.searching);
    await pumpFrame(tester, ScanStatus.found);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Code found'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('another code: no check', (tester) async {
    await pumpFrame(tester, ScanStatus.wrong);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Code found'), findsNothing);
  });

  testWidgets('reduced motion: nothing moves, the check still shows', (
    tester,
  ) async {
    await pumpFrame(tester, ScanStatus.searching, still: true);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await pumpFrame(tester, ScanStatus.found, still: true);
    await tester.pump();
    expect(find.bySemanticsLabel('Code found'), findsOneWidget);
  });
}
