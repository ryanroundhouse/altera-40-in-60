import 'package:flutter/material.dart';
import 'package:forty_in_sixty/challenge.dart';
import 'package:forty_in_sixty/storage.dart';

void main() {
  runApp(FortyInSixtyApp(today: DateTime.now()));
}

class FortyInSixtyApp extends StatelessWidget {
  const FortyInSixtyApp({
    super.key,
    required this.today,
    AttendanceRepository? repository,
  }) : repository = repository ?? const AttendanceRepository();

  final DateTime today;
  final AttendanceRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '40 in 60',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff256f78),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: ChallengeHome(today: today, repository: repository),
    );
  }
}

class ChallengeHome extends StatefulWidget {
  const ChallengeHome({
    super.key,
    required this.today,
    required this.repository,
  });

  final DateTime today;
  final AttendanceRepository repository;

  @override
  State<ChallengeHome> createState() => _ChallengeHomeState();
}

class _ChallengeHomeState extends State<ChallengeHome> {
  ChallengeTracker? _tracker;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = _defaultSelectedDate(widget.today);
    _loadAttendance();
  }

  Future<void> _loadAttendance() async {
    final attendances = await widget.repository.load();
    if (!mounted) {
      return;
    }
    setState(() {
      _tracker = ChallengeTracker(attendances);
    });
  }

  Future<void> _logAttendance(ClassCategory category) async {
    final tracker = _tracker;
    if (tracker == null) {
      return;
    }
    final attendance = tracker.addAttendance(
      category: category,
      attendanceDate: _selectedDate,
      today: widget.today,
    );
    if (attendance == null) {
      _showMessage('Choose a date from Jun 29 to Aug 27.');
      return;
    }
    await widget.repository.save(tracker.attendances);
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  Future<void> _editAttendance(Attendance attendance) async {
    final result = await showDialog<_AttendanceEdit>(
      context: context,
      builder: (context) => _EditAttendanceDialog(attendance: attendance),
    );
    if (result == null) {
      return;
    }

    final tracker = _tracker;
    if (tracker == null) {
      return;
    }
    final edited = tracker.editAttendance(
      attendance.id,
      category: result.category,
      attendanceDate: result.date,
    );
    if (!edited) {
      _showMessage('Choose a date from Jun 29 to Aug 27.');
      return;
    }
    await widget.repository.save(tracker.attendances);
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  Future<void> _deleteAttendance(Attendance attendance) async {
    final tracker = _tracker;
    if (tracker == null) {
      return;
    }
    tracker.deleteAttendance(attendance.id);
    await widget.repository.save(tracker.attendances);
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: ChallengeLog.startDate,
      lastDate: ChallengeLog.endDate,
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tracker = _tracker;
    if (tracker == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final progress = tracker.progress(on: widget.today);
    final sortedAttendances = tracker.attendances.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(title: const Text('40 in 60')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _TotalProgress(progress: progress),
            const SizedBox(height: 20),
            _CategoryProgressList(progress: progress),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Log for ${_formatDate(_selectedDate)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month),
                  tooltip: 'Change date',
                ),
              ],
            ),
            const SizedBox(height: 12),
            _LogButtons(onLog: _logAttendance),
            const SizedBox(height: 28),
            Text('History', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (sortedAttendances.isEmpty)
              const Text('No class attendance logged yet.')
            else
              for (final attendance in sortedAttendances)
                _AttendanceRow(
                  attendance: attendance,
                  onEdit: () => _editAttendance(attendance),
                  onDelete: () => _deleteAttendance(attendance),
                ),
          ],
        ),
      ),
    );
  }

  DateTime _defaultSelectedDate(DateTime today) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    if (normalizedToday.isBefore(ChallengeLog.startDate)) {
      return ChallengeLog.startDate;
    }
    if (normalizedToday.isAfter(ChallengeLog.endDate)) {
      return ChallengeLog.endDate;
    }
    return normalizedToday;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _TotalProgress extends StatelessWidget {
  const _TotalProgress({required this.progress});

  final ChallengeProgress progress;

  @override
  Widget build(BuildContext context) {
    final completeLabel = progress.isComplete ? 'Complete' : 'In progress';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${progress.totalCount} / ${progress.totalTarget}',
          style: Theme.of(
            context,
          ).textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          '$completeLabel - ${_paceText(progress.totalPace)}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        LinearProgressIndicator(
          value: (progress.totalCount / progress.totalTarget).clamp(0, 1),
          minHeight: 10,
          borderRadius: BorderRadius.circular(5),
        ),
      ],
    );
  }
}

class _CategoryProgressList extends StatelessWidget {
  const _CategoryProgressList({required this.progress});

  final ChallengeProgress progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final category in ClassCategory.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _CategoryProgressRow(
              category: category,
              progress: progress.categoryProgress[category]!,
            ),
          ),
      ],
    );
  }
}

class _CategoryProgressRow extends StatelessWidget {
  const _CategoryProgressRow({required this.category, required this.progress});

  final ClassCategory category;
  final CategoryProgress progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_categoryLabel(category)} ${progress.count} / ${progress.target}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            Icon(
              progress.isComplete ? Icons.check_circle : Icons.circle_outlined,
              color: progress.isComplete
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline,
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: (progress.count / progress.target).clamp(0, 1),
          minHeight: 7,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}

class _LogButtons extends StatelessWidget {
  const _LogButtons({required this.onLog});

  final ValueChanged<ClassCategory> onLog;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final category in ClassCategory.values)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: category == ClassCategory.conditioning ? 0 : 8,
              ),
              child: FilledButton.icon(
                onPressed: () => onLog(category),
                icon: Icon(_categoryIcon(category)),
                label: Text(_categoryLabel(category)),
              ),
            ),
          ),
      ],
    );
  }
}

class _AttendanceRow extends StatelessWidget {
  const _AttendanceRow({
    required this.attendance,
    required this.onEdit,
    required this.onDelete,
  });

  final Attendance attendance;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(_categoryIcon(attendance.category)),
      title: Text(_categoryLabel(attendance.category)),
      subtitle: Text(_formatDate(attendance.date)),
      trailing: Wrap(
        spacing: 4,
        children: [
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit),
            tooltip: 'Edit',
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }
}

class _EditAttendanceDialog extends StatefulWidget {
  const _EditAttendanceDialog({required this.attendance});

  final Attendance attendance;

  @override
  State<_EditAttendanceDialog> createState() => _EditAttendanceDialogState();
}

class _EditAttendanceDialogState extends State<_EditAttendanceDialog> {
  late ClassCategory _category = widget.attendance.category;
  late DateTime _date = widget.attendance.date;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: ChallengeLog.startDate,
      lastDate: ChallengeLog.endDate,
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _date = DateTime(picked.year, picked.month, picked.day);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Attendance'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<ClassCategory>(
            segments: [
              for (final category in ClassCategory.values)
                ButtonSegment(
                  value: category,
                  icon: Icon(_categoryIcon(category)),
                  label: Text(_categoryLabel(category)),
                ),
            ],
            selected: {_category},
            onSelectionChanged: (selection) {
              setState(() {
                _category = selection.single;
              });
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month),
            label: Text(_formatDate(_date)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(
              context,
            ).pop(_AttendanceEdit(category: _category, date: _date));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _AttendanceEdit {
  const _AttendanceEdit({required this.category, required this.date});

  final ClassCategory category;
  final DateTime date;
}

String _categoryLabel(ClassCategory category) {
  return switch (category) {
    ClassCategory.strength => 'Strength',
    ClassCategory.mobility => 'Mobility',
    ClassCategory.conditioning => 'Conditioning',
  };
}

IconData _categoryIcon(ClassCategory category) {
  return switch (category) {
    ClassCategory.strength => Icons.fitness_center,
    ClassCategory.mobility => Icons.self_improvement,
    ClassCategory.conditioning => Icons.bolt,
  };
}

String _paceText(PaceProgress pace) {
  return switch (pace.status) {
    PaceStatus.ahead => '${pace.classDifference} ahead',
    PaceStatus.onTrack => 'on track',
    PaceStatus.behind => '${pace.classDifference} behind',
  };
}

String _formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}
