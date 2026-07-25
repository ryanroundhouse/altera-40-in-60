enum ClassCategory { strength, mobility, conditioning }

enum PaceStatus { behind, onTrack, ahead }

class Attendance {
  Attendance({String? id, required this.category, required DateTime date})
    : id = id ?? '',
      date = DateTime(date.year, date.month, date.day);

  final String id;
  final ClassCategory category;
  final DateTime date;

  Attendance copyWith({ClassCategory? category, DateTime? date}) {
    return Attendance(
      id: id,
      category: category ?? this.category,
      date: date ?? this.date,
    );
  }
}

class ChallengeLog {
  ChallengeLog(Iterable<Attendance> attendances)
    : _attendances = List.unmodifiable(attendances);

  static final DateTime startDate = DateTime(2026, 6, 29);
  static final DateTime endDate = DateTime(2026, 8, 27);
  static const int totalTarget = 40;
  static const Map<ClassCategory, int> categoryTargets = {
    ClassCategory.strength: 24,
    ClassCategory.mobility: 8,
    ClassCategory.conditioning: 8,
  };

  final List<Attendance> _attendances;

  ChallengeProgress progress({required DateTime on}) {
    final today = DateTime(on.year, on.month, on.day);
    final categoryProgress = {
      for (final entry in categoryTargets.entries)
        entry.key: CategoryProgress(
          count: _attendances
              .where((attendance) => attendance.category == entry.key)
              .length,
          target: entry.value,
        ),
    };
    final totalCount = categoryProgress.values.fold<int>(
      0,
      (total, progress) => total + progress.count.clamp(0, progress.target),
    );

    return ChallengeProgress(
      totalCount: totalCount,
      totalTarget: totalTarget,
      daysRemaining: _daysRemaining(on: today),
      totalPace: _paceFor(actual: totalCount, target: totalTarget, on: today),
      categoryProgress: categoryProgress,
    );
  }

  int _daysRemaining({required DateTime on}) {
    if (on.isBefore(startDate)) {
      return 60;
    }
    if (on.isAfter(endDate)) {
      return 0;
    }
    return endDate.difference(on).inDays + 1;
  }

  PaceProgress _paceFor({
    required int actual,
    required int target,
    required DateTime on,
  }) {
    final elapsedDays = on.difference(startDate).inDays + 1;
    final expected = target * (elapsedDays / 60);
    final difference = actual - expected;

    if (difference >= 1) {
      return PaceProgress(
        status: PaceStatus.ahead,
        classDifference: difference.floor(),
      );
    }
    if (difference <= -1) {
      return PaceProgress(
        status: PaceStatus.behind,
        classDifference: difference.abs().floor(),
      );
    }
    return const PaceProgress(status: PaceStatus.onTrack, classDifference: 0);
  }
}

class ChallengeTracker {
  ChallengeTracker.empty() : _attendances = [];
  ChallengeTracker(Iterable<Attendance> attendances)
    : _attendances = List.of(attendances) {
    final numericIds = _attendances
        .map((attendance) => int.tryParse(attendance.id))
        .whereType<int>();
    if (numericIds.isNotEmpty) {
      _nextId = numericIds.reduce((a, b) => a > b ? a : b) + 1;
    }
  }

  final List<Attendance> _attendances;
  int _nextId = 1;

  List<Attendance> get attendances => List.unmodifiable(_attendances);

  Attendance? addAttendance({
    required ClassCategory category,
    required DateTime attendanceDate,
    required DateTime today,
  }) {
    final normalizedToday = _dateOnly(today);
    final normalizedAttendanceDate = _dateOnly(attendanceDate);
    if (normalizedToday.isBefore(ChallengeLog.startDate)) {
      return null;
    }
    if (!_isInChallengePeriod(normalizedAttendanceDate)) {
      return null;
    }

    final attendance = Attendance(
      id: (_nextId++).toString(),
      category: category,
      date: normalizedAttendanceDate,
    );
    _attendances.add(attendance);
    return attendance;
  }

  bool editAttendance(
    String id, {
    required ClassCategory category,
    required DateTime attendanceDate,
  }) {
    final normalizedAttendanceDate = _dateOnly(attendanceDate);
    if (!_isInChallengePeriod(normalizedAttendanceDate)) {
      return false;
    }

    final index = _attendances.indexWhere((attendance) => attendance.id == id);
    if (index == -1) {
      return false;
    }
    _attendances[index] = _attendances[index].copyWith(
      category: category,
      date: normalizedAttendanceDate,
    );
    return true;
  }

  bool deleteAttendance(String id) {
    final index = _attendances.indexWhere((attendance) => attendance.id == id);
    if (index == -1) {
      return false;
    }
    _attendances.removeAt(index);
    return true;
  }

  ChallengeProgress progress({required DateTime on}) {
    return ChallengeLog(_attendances).progress(on: on);
  }

  static DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static bool _isInChallengePeriod(DateTime date) {
    return !date.isBefore(ChallengeLog.startDate) &&
        !date.isAfter(ChallengeLog.endDate);
  }
}

class ChallengeProgress {
  const ChallengeProgress({
    required this.totalCount,
    required this.totalTarget,
    required this.daysRemaining,
    required this.totalPace,
    required this.categoryProgress,
  });

  final int totalCount;
  final int totalTarget;
  final int daysRemaining;
  final PaceProgress totalPace;
  final Map<ClassCategory, CategoryProgress> categoryProgress;

  bool get isComplete {
    return totalCount >= totalTarget &&
        categoryProgress.values.every((progress) => progress.isComplete);
  }
}

class PaceProgress {
  const PaceProgress({required this.status, required this.classDifference});

  final PaceStatus status;
  final int classDifference;
}

class CategoryProgress {
  const CategoryProgress({required this.count, required this.target});

  final int count;
  final int target;

  bool get isComplete => count >= target;
}
