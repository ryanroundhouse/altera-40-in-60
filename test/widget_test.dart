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
    expect(find.text('Strength 0 / 24'), findsOneWidget);

    await tester.tap(find.text('Strength'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 40'), findsOneWidget);
    expect(find.text('Strength 1 / 24'), findsOneWidget);
    expect(repository.saved.single.category, ClassCategory.strength);
    expect(repository.saved.single.date, DateTime(2026, 7, 1));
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
    expect(find.text('Jul 2, 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('0 / 40'), findsOneWidget);
    expect(find.text('No class attendance logged yet.'), findsOneWidget);
    expect(repository.saved, isEmpty);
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
