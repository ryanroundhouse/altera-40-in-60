import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: _AppColors.deepPurple,
              brightness: Brightness.light,
            ).copyWith(
              primary: _AppColors.deepPurple,
              onPrimary: _AppColors.warmWhite,
              secondary: _AppColors.magenta,
              onSecondary: _AppColors.warmWhite,
              tertiary: _AppColors.hotRed,
              onTertiary: _AppColors.warmWhite,
              surface: _AppColors.warmWhite,
              onSurface: _AppColors.black,
              surfaceContainerHighest: _AppColors.softPink,
              outline: _AppColors.mutedPurple,
            ),
        scaffoldBackgroundColor: _AppColors.warmWhite,
        appBarTheme: const AppBarTheme(
          backgroundColor: _AppColors.deepPurple,
          foregroundColor: _AppColors.warmWhite,
          centerTitle: true,
        ),
        useMaterial3: true,
      ),
      home: ChallengeHome(today: today, repository: repository),
    );
  }
}

class _AppColors {
  const _AppColors._();

  static const black = Color(0xff050005);
  static const deepPurple = Color(0xff2c0048);
  static const purple = Color(0xff5f006f);
  static const magenta = Color(0xffb00078);
  static const raspberry = Color(0xffd40045);
  static const hotRed = Color(0xffff170f);
  static const warmWhite = Color(0xfffff8fb);
  static const softPink = Color(0xffffeaf3);
  static const mutedPurple = Color(0xff75526f);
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
  bool _historyExpanded = false;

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
    HapticFeedback.lightImpact();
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
      ..sort(_compareAttendanceHistory);
    final visibleAttendances = _historyExpanded
        ? sortedAttendances
        : sortedAttendances.take(3).toList();
    final hasExpandableHistory = sortedAttendances.length > 3;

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
            Text(
              'History',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (sortedAttendances.isEmpty)
              const Text('No class attendance logged yet.')
            else
              for (final attendance in visibleAttendances)
                _AttendanceRow(
                  attendance: attendance,
                  onEdit: () => _editAttendance(attendance),
                  onDelete: () => _deleteAttendance(attendance),
                ),
            if (hasExpandableHistory) ...[
              const SizedBox(height: 0),
              Align(
                alignment: Alignment.center,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () {
                    setState(() {
                      _historyExpanded = !_historyExpanded;
                    });
                  },
                  icon: AnimatedRotation(
                    turns: _historyExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(Icons.expand_more),
                  ),
                  label: Text(
                    _historyExpanded ? 'Show less history' : 'Show all history',
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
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
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: animation, child: child),
            );
          },
          child: Text(
            '${progress.totalCount} / ${progress.totalTarget}',
            key: ValueKey(progress.totalCount),
            style: Theme.of(
              context,
            ).textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${progress.daysRemaining} ${progress.daysRemaining == 1 ? 'day' : 'days'} left',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).colorScheme.outline,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$completeLabel - ${_paceText(progress.totalPace)}',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        _AnimatedProgressBar(
          value: (progress.totalCount / progress.totalTarget).clamp(0, 1),
          minHeight: 15,
          borderRadius: BorderRadius.circular(8),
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
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (child, animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: Text(
                  '${_categoryLabel(category)} ${progress.count} / ${progress.target}',
                  key: ValueKey('${category.name}-${progress.count}'),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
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
        _AnimatedProgressBar(
          value: (progress.count / progress.target).clamp(0, 1),
          minHeight: 7,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}

class _AnimatedProgressBar extends StatefulWidget {
  const _AnimatedProgressBar({
    required this.value,
    required this.minHeight,
    required this.borderRadius,
  });

  final double value;
  final double minHeight;
  final BorderRadius borderRadius;

  @override
  State<_AnimatedProgressBar> createState() => _AnimatedProgressBarState();
}

class _AnimatedProgressBarState extends State<_AnimatedProgressBar> {
  bool _isGrowing = false;
  Timer? _pulseTimer;

  @override
  void didUpdateWidget(covariant _AnimatedProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value > oldWidget.value) {
      _pulseTimer?.cancel();
      setState(() {
        _isGrowing = true;
      });
      _pulseTimer = Timer(const Duration(milliseconds: 420), () {
        if (!mounted) {
          return;
        }
        setState(() {
          _isGrowing = false;
        });
      });
    }
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: widget.value),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return TweenAnimationBuilder<Color?>(
          tween: ColorTween(
            end: _isGrowing || widget.value >= 1
                ? _AppColors.purple
                : _AppColors.raspberry,
          ),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          builder: (context, animatedColor, _) {
            return LinearProgressIndicator(
              value: animatedValue,
              minHeight: widget.minHeight,
              borderRadius: widget.borderRadius,
              color: animatedColor ?? colorScheme.primary,
              backgroundColor: _AppColors.deepPurple.withValues(alpha: 0.12),
            );
          },
        );
      },
    );
  }
}

class _LogButtons extends StatefulWidget {
  const _LogButtons({required this.onLog});

  final Future<void> Function(ClassCategory) onLog;

  @override
  State<_LogButtons> createState() => _LogButtonsState();
}

class _LogButtonsState extends State<_LogButtons> {
  ClassCategory? _activeCategory;

  Future<void> _handleTap(ClassCategory category) async {
    setState(() {
      _activeCategory = category;
    });
    await widget.onLog(category);
    await Future<void>.delayed(const Duration(milliseconds: 240));
    if (!mounted || _activeCategory != category) {
      return;
    }
    setState(() {
      _activeCategory = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final category in ClassCategory.values) ...[
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: FilledButton(
                onPressed: () => _handleTap(category),
                style: ButtonStyle(
                  padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.pressed) ||
                        _activeCategory == category) {
                      return _AppColors.raspberry;
                    }
                    return _AppColors.purple;
                  }),
                  foregroundColor: const WidgetStatePropertyAll(
                    _AppColors.warmWhite,
                  ),
                  overlayColor: WidgetStatePropertyAll(
                    _AppColors.raspberry.withValues(alpha: 0.22),
                  ),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_categoryIcon(category), size: 34),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _categoryLabel(category),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (category != ClassCategory.conditioning) const SizedBox(width: 8),
        ],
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
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      minVerticalPadding: 2,
      visualDensity: VisualDensity.compact,
      leading: Icon(_categoryIcon(attendance.category), size: 20),
      title: Text(
        _categoryLabel(attendance.category),
        style: textTheme.bodyMedium?.copyWith(fontSize: 15),
      ),
      subtitle: Text(
        _formatDate(attendance.date),
        style: textTheme.bodySmall?.copyWith(fontSize: 13),
      ),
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

int _compareAttendanceHistory(Attendance a, Attendance b) {
  final dateComparison = b.date.compareTo(a.date);
  if (dateComparison != 0) {
    return dateComparison;
  }

  final aId = int.tryParse(a.id);
  final bId = int.tryParse(b.id);
  if (aId != null && bId != null) {
    return bId.compareTo(aId);
  }
  return b.id.compareTo(a.id);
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
