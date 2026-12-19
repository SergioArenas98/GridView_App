import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/features/calendar/presentation/widgets/calendar_scroll_anchor.dart';

// Standalone tests for the list anchor retained by the historical review tools.
void main() {
  group('CalendarScrollAnchor', () {
    Widget host(CalendarScrollAnchor anchor, {required bool reveal}) {
      return MaterialApp(
        home: Builder(
          builder: (BuildContext context) {
            if (reveal) anchor.revealItem(index: 150, itemCount: 200);
            return NotificationListener<ScrollNotification>(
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
            );
          },
        ),
      );
    }

    CalendarScrollAnchor anchorFor(ScrollController controller) =>
        CalendarScrollAnchor(
          controller: controller,
          anchorKey: GlobalKey(),
          noticeKey: GlobalKey(),
        );

    testWidgets('without interference it converges on the item', (
      WidgetTester tester,
    ) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final CalendarScrollAnchor anchor = anchorFor(controller);
      await tester.pumpWidget(host(anchor, reveal: true));
      await tester.pumpAndSettle();

      expect(find.text('item 150'), findsOneWidget);
      expect(controller.position.pixels, greaterThan(0));
    });

    testWidgets('a drag between its passes cancels the remaining passes', (
      WidgetTester tester,
    ) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final CalendarScrollAnchor anchor = anchorFor(controller);
      // The first frame runs the first pass: item 150 is not built, so the
      // list jumps to an estimate and schedules another pass.
      await tester.pumpWidget(host(anchor, reveal: true));
      final double estimate = controller.position.pixels;
      expect(estimate, greaterThan(0));

      // The user drags before the next frame's pass runs.
      await tester.drag(find.byType(ListView), const Offset(0, 200));
      final double dragged = controller.position.pixels;
      expect(anchor.userScrolled, isTrue);

      await tester.pumpAndSettle();
      expect(
        controller.position.pixels,
        dragged,
        reason: 'no later pass moved the list after the user scrolled',
      );
    });

    testWidgets('a restored position is kept, with no scroll gesture at all', (
      WidgetTester tester,
    ) async {
      // A list rebuilt with a new controller restores its offset from page
      // storage: no user notification is ever dispatched, yet the position is
      // not the controller's initial offset, so it is the user's to keep.
      Widget storedList(ScrollController controller) => MaterialApp(
        home: ListView.builder(
          key: const PageStorageKey<String>('stored'),
          controller: controller,
          itemCount: 200,
          itemBuilder: (BuildContext context, int i) =>
              SizedBox(height: 60, child: Text('item $i')),
        ),
      );
      final ScrollController first = ScrollController();
      addTearDown(first.dispose);
      await tester.pumpWidget(storedList(first));
      first.jumpTo(400);
      await tester.pump();

      final ScrollController second = ScrollController();
      addTearDown(second.dispose);
      final CalendarScrollAnchor anchor = anchorFor(second);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              anchor.revealItem(index: 150, itemCount: 200);
              return ListView.builder(
                key: const PageStorageKey<String>('stored'),
                controller: second,
                itemCount: 200,
                itemBuilder: (BuildContext context, int i) => SizedBox(
                  key: i == 150 ? anchor.anchorKey : null,
                  height: 60,
                  child: Text('item $i'),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(anchor.userScrolled, isFalse);
      expect(second.position.pixels, 400);
      expect(find.text('item 150'), findsNothing);
    });

    testWidgets('the decision is taken once and a scroll first keeps it', (
      WidgetTester tester,
    ) async {
      final ScrollController controller = ScrollController();
      addTearDown(controller.dispose);
      final CalendarScrollAnchor anchor = anchorFor(controller);
      await tester.pumpWidget(host(anchor, reveal: false));
      await tester.drag(find.byType(ListView), const Offset(0, -120));
      await tester.pumpAndSettle();
      final double scrolled = controller.position.pixels;

      anchor.revealItem(index: 150, itemCount: 200);
      await tester.pumpAndSettle();
      expect(anchor.decided, isTrue);
      expect(controller.position.pixels, scrolled);

      anchor.revealNotice();
      anchor.revealItem(index: 150, itemCount: 200);
      await tester.pumpAndSettle();
      expect(controller.position.pixels, scrolled);
    });
  });
}
