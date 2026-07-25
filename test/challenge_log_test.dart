import 'package:flutter_test/flutter_test.dart';
import 'package:forty_in_sixty/challenge.dart';

void main() {
  test('reports total progress and pace for class attendance', () {
    final log = ChallengeLog([
      Attendance(category: ClassCategory.strength, date: DateTime(2026, 6, 29)),
      Attendance(category: ClassCategory.mobility, date: DateTime(2026, 6, 30)),
      Attendance(
        category: ClassCategory.conditioning,
        date: DateTime(2026, 7, 1),
      ),
      Attendance(category: ClassCategory.strength, date: DateTime(2026, 7, 2)),
      Attendance(category: ClassCategory.strength, date: DateTime(2026, 7, 3)),
    ]);

    final progress = log.progress(on: DateTime(2026, 7, 3));

    expect(progress.totalCount, 5);
    expect(progress.totalTarget, 40);
    expect(progress.totalPace.status, PaceStatus.ahead);
    expect(progress.totalPace.classDifference, 1);
  });

  test('reports inclusive challenge days remaining at period boundaries', () {
    final log = ChallengeLog([]);

    expect(log.progress(on: DateTime(2026, 6, 28)).daysRemaining, 60);
    expect(log.progress(on: DateTime(2026, 6, 29)).daysRemaining, 60);
    expect(log.progress(on: DateTime(2026, 8, 27)).daysRemaining, 1);
    expect(log.progress(on: DateTime(2026, 8, 28)).daysRemaining, 0);
  });

  test(
    'requires total attendance and every category target for completion',
    () {
      final log = ChallengeLog([
        ...List.generate(
          28,
          (_) => Attendance(
            category: ClassCategory.strength,
            date: DateTime(2026, 7, 1),
          ),
        ),
        ...List.generate(
          6,
          (_) => Attendance(
            category: ClassCategory.mobility,
            date: DateTime(2026, 7, 2),
          ),
        ),
        ...List.generate(
          6,
          (_) => Attendance(
            category: ClassCategory.conditioning,
            date: DateTime(2026, 7, 3),
          ),
        ),
      ]);

      final progress = log.progress(on: DateTime(2026, 8, 27));

      expect(progress.totalCount, 36);
      expect(progress.categoryProgress[ClassCategory.strength]!.count, 28);
      expect(progress.categoryProgress[ClassCategory.strength]!.target, 24);
      expect(progress.categoryProgress[ClassCategory.mobility]!.count, 6);
      expect(progress.categoryProgress[ClassCategory.mobility]!.target, 8);
      expect(progress.categoryProgress[ClassCategory.conditioning]!.count, 6);
      expect(progress.categoryProgress[ClassCategory.conditioning]!.target, 8);
      expect(progress.isComplete, isFalse);
    },
  );

  test('does not count category overage toward total progress', () {
    final log = ChallengeLog([
      ...List.generate(
        9,
        (_) => Attendance(
          category: ClassCategory.mobility,
          date: DateTime(2026, 7, 1),
        ),
      ),
      Attendance(category: ClassCategory.strength, date: DateTime(2026, 7, 2)),
    ]);

    final progress = log.progress(on: DateTime(2026, 7, 2));

    expect(progress.totalCount, 9);
    expect(progress.categoryProgress[ClassCategory.mobility]!.count, 9);
    expect(progress.categoryProgress[ClassCategory.mobility]!.target, 8);
    expect(progress.categoryProgress[ClassCategory.strength]!.count, 1);
  });

  test('allows forgotten in-period attendance after the challenge ends', () {
    final tracker = ChallengeTracker.empty();

    final beforeStart = tracker.addAttendance(
      category: ClassCategory.strength,
      attendanceDate: DateTime(2026, 6, 29),
      today: DateTime(2026, 6, 28),
    );
    final afterEnd = tracker.addAttendance(
      category: ClassCategory.mobility,
      attendanceDate: DateTime(2026, 7, 12),
      today: DateTime(2026, 8, 28),
    );
    final outsidePeriod = tracker.addAttendance(
      category: ClassCategory.conditioning,
      attendanceDate: DateTime(2026, 8, 28),
      today: DateTime(2026, 8, 28),
    );

    expect(beforeStart, isNull);
    expect(afterEnd, isNotNull);
    expect(outsidePeriod, isNull);
    expect(tracker.progress(on: DateTime(2026, 8, 28)).totalCount, 1);
  });

  test('edits and deletes existing class attendance', () {
    final tracker = ChallengeTracker.empty();
    final attendance = tracker.addAttendance(
      category: ClassCategory.strength,
      attendanceDate: DateTime(2026, 7, 4),
      today: DateTime(2026, 7, 4),
    );

    final edited = tracker.editAttendance(
      attendance!.id,
      category: ClassCategory.mobility,
      attendanceDate: DateTime(2026, 7, 5),
    );
    final afterEdit = tracker.progress(on: DateTime(2026, 7, 5));

    expect(edited, isTrue);
    expect(afterEdit.categoryProgress[ClassCategory.strength]!.count, 0);
    expect(afterEdit.categoryProgress[ClassCategory.mobility]!.count, 1);

    final deleted = tracker.deleteAttendance(attendance.id);

    expect(deleted, isTrue);
    expect(tracker.progress(on: DateTime(2026, 7, 5)).totalCount, 0);
  });
}
