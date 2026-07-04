import 'package:flutter_test/flutter_test.dart';
import 'package:forty_in_sixty/challenge.dart';
import 'package:forty_in_sixty/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('saves and loads class attendance locally', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = AttendanceRepository();
    final attendances = [
      Attendance(
        id: '1',
        category: ClassCategory.strength,
        date: DateTime(2026, 7, 4),
      ),
      Attendance(
        id: '2',
        category: ClassCategory.mobility,
        date: DateTime(2026, 7, 5),
      ),
    ];

    await repository.save(attendances);
    final loaded = await repository.load();

    expect(loaded, hasLength(2));
    expect(loaded[0].id, '1');
    expect(loaded[0].category, ClassCategory.strength);
    expect(loaded[0].date, DateTime(2026, 7, 4));
    expect(loaded[1].id, '2');
    expect(loaded[1].category, ClassCategory.mobility);
    expect(loaded[1].date, DateTime(2026, 7, 5));
  });
}
