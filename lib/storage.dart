import 'dart:convert';

import 'package:forty_in_sixty/challenge.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AttendanceRepository {
  const AttendanceRepository();

  static const _storageKey = 'class_attendance';

  Future<List<Attendance>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_storageKey);
    if (encoded == null || encoded.isEmpty) {
      return [];
    }

    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .cast<Map<String, dynamic>>()
        .map(
          (attendance) => Attendance(
            id: attendance['id'] as String,
            category: ClassCategory.values.byName(
              attendance['category'] as String,
            ),
            date: DateTime.parse(attendance['date'] as String),
          ),
        )
        .toList();
  }

  Future<void> save(List<Attendance> attendances) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      attendances
          .map(
            (attendance) => {
              'id': attendance.id,
              'category': attendance.category.name,
              'date': attendance.date.toIso8601String(),
            },
          )
          .toList(),
    );
    await preferences.setString(_storageKey, encoded);
  }
}
