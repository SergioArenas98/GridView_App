import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/features/calendar/presentation/widgets/calendar_scroll_anchor.dart';

// Standalone tests for the list anchor retained by the historical review tools.
void main() {
  group('CalendarScrollAnchor.jumpToItem', () {
    Widget host(CalendarScrollAnchor anchor) => MaterialApp(
      home: NotificationListener<ScrollNotification>(
        onNotification: anchor.handleScrollNotification,
        child: ListView.builder(
          controller: anchor.controller,
          itemCount: 200,
          itemBuilder: (BuildContext context, int i) => SizedBox(
            key: i == 150 ? anchor.anchorKey : null,
            height: 60,
            child: Text('item $i'),
          ),
        ),
      ),
    );

    CalendarScrollAnchor anchorFor(WidgetTester tester) {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      return CalendarScrollAnchor(
        controller: controller,
        anchorKey: GlobalKey(),
        noticeKey: GlobalKey(),
      );
    }

    testWidgets('converges on an unbuilt item without animation', (
      WidgetTester tester,
    ) async {
      final CalendarScrollAnchor anchor = anchorFor(tester);
      await tester.pumpWidget(host(anchor));
      anchor.jumpToItem(index: 150, itemCount: 200);
      // No animation: a few plain frames, never a settle on a ticker.
      for (int i = 0; i < 4; i++) {
        await tester.pump();
      }
      expect(find.text('item 150'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('runs even after earlier user scrolling (the user asked)', (
      WidgetTester tester,
    ) async {
      final CalendarScrollAnchor anchor = anchorFor(tester);
      await tester.pumpWidget(host(anchor));
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(anchor.userScrolled, isTrue);

      anchor.jumpToItem(index: 150, itemCount: 200);
      await tester.pumpAndSettle();
      expect(find.text('item 150'), findsOneWidget);
    });

    testWidgets('a drag between its passes cancels the rest', (
      WidgetTester tester,
    ) async {
      final CalendarScrollAnchor anchor = anchorFor(tester);
      await tester.pumpWidget(host(anchor));
      anchor.jumpToItem(index: 150, itemCount: 200);
      final double estimate = anchor.controller.position.pixels;
      expect(estimate, greaterThan(0), reason: 'first pass jumped at once');

      await tester.drag(find.byType(ListView), const Offset(0, 200));
      final double dragged = anchor.controller.position.pixels;
      await tester.pumpAndSettle();
      expect(anchor.controller.position.pixels, dragged);
    });

    testWidgets('a jump spends a still-pending automatic decision', (
      WidgetTester tester,
    ) async {
      final CalendarScrollAnchor anchor = anchorFor(tester);
      await tester.pumpWidget(host(anchor));
      expect(anchor.decided, isFalse);
      anchor.jumpToItem(index: 40, itemCount: 200);
      await tester.pumpAndSettle();
      final double jumped = anchor.controller.position.pixels;
      expect(anchor.decided, isTrue);

      anchor.revealItem(index: 150, itemCount: 200);
      anchor.revealNotice();
      await tester.pumpAndSettle();
      expect(anchor.controller.position.pixels, jumped);
    });
  });
}
