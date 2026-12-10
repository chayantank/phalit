import 'package:app/views/slow.dart';
import 'package:flutter_test/flutter_test.dart';

/// Waits for the engine calls that run off the UI thread, then draws their results. Their replies arrive on the real
/// event loop (hence runAsync); the futures complete in the test's fake-async zone (hence pump).
Future<void> settle(WidgetTester t) async {
  await t.pump();
  for (var i = 0; Slow.busy; i++) {
    if (i == 2000) fail('engine calls still running after 10 s');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await t.pump();
    if (!Slow.busy) await t.pump(); // the views' setState from the completed call; may start another
  }
}

/// [WidgetTester.pumpAndSettle] for views with engine calls off the UI thread: their progress bar never settles, so
/// wait for the calls, then run the other animations out (a tab's slide, which may start another call).
Future<void> settleAll(WidgetTester t) async {
  for (var i = 0; i < 50; i++) {
    await settle(t);
    if (!t.binding.hasScheduledFrame) return;
    await t.pump(const Duration(milliseconds: 100));
  }
}
