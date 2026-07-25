import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forty_in_sixty/challenge.dart';
import 'package:forty_in_sixty/main.dart';
import 'package:forty_in_sixty/storage.dart';

void main() {
  testWidgets('logs strength attendance and updates progress', (tester) async {
    final repository = FakeAttendanceRepository();

    await tester.pumpWidget(
      FortyInSixtyApp(today: DateTime(2026, 7, 1), repository: repository),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 / 40'), findsOneWidget);
    expect(find.text('58 days left'), findsOneWidget);
    expect(find.text('Strength 0 / 24'), findsOneWidget);

    await tester.drag(find.byType(Scrollable), const Offset(0, -100));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Strength'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 40'), findsOneWidget);
    expect(find.text('Strength 1 / 24'), findsOneWidget);
    expect(repository.saved.single.category, ClassCategory.strength);
    expect(repository.saved.single.date, DateTime(2026, 7, 1));
  });

  testWidgets('shows singular day remaining on the final challenge day', (
    tester,
  ) async {
    await tester.pumpWidget(
      FortyInSixtyApp(
        today: DateTime(2026, 8, 27),
        repository: FakeAttendanceRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 day left'), findsOneWidget);
  });

  testWidgets('deletes attendance from history', (tester) async {
    final repository = FakeAttendanceRepository([
      Attendance(
        id: '1',
        category: ClassCategory.mobility,
        date: DateTime(2026, 7, 2),
      ),
    ]);

    await tester.pumpWidget(
      FortyInSixtyApp(today: DateTime(2026, 7, 2), repository: repository),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 / 40'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Jul 2, 2026'),
      200,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Jul 2, 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable), const Offset(0, 500));
    await tester.pumpAndSettle();

    expect(find.text('0 / 40'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No class attendance logged yet.'),
      200,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('No class attendance logged yet.'), findsOneWidget);
    expect(repository.saved, isEmpty);
  });

  testWidgets('collapses history until expanded', (tester) async {
    final repository = FakeAttendanceRepository([
      Attendance(
        id: '1',
        category: ClassCategory.strength,
        date: DateTime(2026, 7, 1),
      ),
      Attendance(
        id: '2',
        category: ClassCategory.strength,
        date: DateTime(2026, 7, 2),
      ),
      Attendance(
        id: '3',
        category: ClassCategory.mobility,
        date: DateTime(2026, 7, 3),
      ),
      Attendance(
        id: '4',
        category: ClassCategory.conditioning,
        date: DateTime(2026, 7, 4),
      ),
    ]);

    await tester.pumpWidget(
      FortyInSixtyApp(today: DateTime(2026, 7, 5), repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Jul 2, 2026'),
      200,
      scrollable: find.byType(Scrollable),
    );

    expect(find.text('Jul 4, 2026'), findsOneWidget);
    expect(find.text('Jul 3, 2026'), findsOneWidget);
    expect(find.text('Jul 2, 2026'), findsOneWidget);
    expect(find.text('Jul 1, 2026'), findsNothing);

    await tester.tap(find.text('Show all history'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Jul 1, 2026'),
      200,
      scrollable: find.byType(Scrollable),
    );

    expect(find.text('Jul 1, 2026'), findsOneWidget);
    expect(find.text('Show less history'), findsOneWidget);
  });

  testWidgets('orders same-day history by newest logged attendance', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository([
      Attendance(
        id: '1',
        category: ClassCategory.strength,
        date: DateTime(2026, 7, 5),
      ),
      Attendance(
        id: '2',
        category: ClassCategory.mobility,
        date: DateTime(2026, 7, 5),
      ),
      Attendance(
        id: '3',
        category: ClassCategory.conditioning,
        date: DateTime(2026, 7, 5),
      ),
    ]);

    await tester.pumpWidget(
      FortyInSixtyApp(today: DateTime(2026, 7, 5), repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable), const Offset(0, -500));
    await tester.pumpAndSettle();

    final rows = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    final titles = rows
        .map((row) => row.title)
        .whereType<Text>()
        .map((text) => text.data)
        .toList();

    expect(titles, ['Conditioning', 'Mobility', 'Strength']);
  });
}

class FakeAttendanceRepository extends AttendanceRepository {
  FakeAttendanceRepository([List<Attendance>? saved])
    : saved = saved == null ? [] : List.of(saved);

  List<Attendance> saved;

  @override
  Future<List<Attendance>> load() async => saved;

  @override
  Future<void> save(List<Attendance> attendances) async {
    saved = List.of(attendances);
  }
}
