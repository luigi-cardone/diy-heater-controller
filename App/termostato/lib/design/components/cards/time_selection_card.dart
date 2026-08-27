import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:termostato_app/design/theme.dart';

class TimeSelectionCard extends StatelessWidget {
  final String hours;
  final String minutes;
  final ValueChanged<int>? onHoursDelta;
  final ValueChanged<int>? onMinutesDelta;
  final bool hasError; // when true, shows a red border to flag invalid/overlapping input

  const TimeSelectionCard({
    super.key,
    required this.hours,
    required this.minutes,
    this.onHoursDelta,
    this.onMinutesDelta,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 15.h),
      decoration: BoxDecoration(
        color: AppColors.yellowLight,
        borderRadius: BorderRadius.circular(25.r),
        border: hasError ? Border.all(color: AppColors.red, width: 3.w) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 25.w,
        children: [
          _DraggableNumber(text: hours, onDelta: onHoursDelta),
          Container(width: 4.w, height: 90.h, color: AppColors.black),
          _DraggableNumber(text: minutes, onDelta: onMinutesDelta),
        ],
      ),
    );
  }
}

// Drag up to increase, drag down to decrease. Accumulates drag distance
// and fires one "step" per ~18px of movement, so a full swipe changes
// several units at once (matches a scroll-wheel feel) without needing
// visible arrow buttons, per the design.
class _DraggableNumber extends StatefulWidget {
  final String text;
  final ValueChanged<int>? onDelta;
  const _DraggableNumber({required this.text, this.onDelta});

  @override
  State<_DraggableNumber> createState() => _DraggableNumberState();
}

class _DraggableNumberState extends State<_DraggableNumber> {
  double _accum = 0;
  static const double _stepPx = 18;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: widget.onDelta == null
          ? null
          : (details) {
              _accum -= details.delta.dy; // drag up (negative dy) = increase
              while (_accum >= _stepPx) {
                widget.onDelta!(1);
                _accum -= _stepPx;
              }
              while (_accum <= -_stepPx) {
                widget.onDelta!(-1);
                _accum += _stepPx;
              }
            },
      onVerticalDragEnd: (_) => _accum = 0,
      child: Text(widget.text, style: AppTextStyles.huge),
    );
  }
}

/// Result returned by [showTimerEditDialog]. [deleted] set means the user
/// asked to remove the timer; otherwise [start]/[end]/[active] hold the
/// edited values to save.
class TimerEditResult {
  final bool deleted;
  final String start;
  final String end;
  final bool active;

  const TimerEditResult.save({
    required this.start,
    required this.end,
    required this.active,
  }) : deleted = false;

  const TimerEditResult.delete()
      : deleted = true,
        start = '',
        end = '',
        active = false;
}

/// Opens the timer dialog. Pass [initialStart]/[initialEnd]/[initialActive]
/// when editing an existing entry — that also reveals the delete icon.
/// Omit them (or pass isNew: true explicitly) for the "Add timer" flow.
Future<TimerEditResult?> showTimerEditDialog(
  BuildContext context, {
  String initialStart = '18:00',
  String initialEnd = '22:00',
  bool initialActive = true,
  bool isNew = false,
  List<Map<String, dynamic>> existingEntries = const [], // other timers on this day, for overlap checks
}) {
  return showDialog<TimerEditResult>(
    context: context,
    builder: (_) => TimerEditDialog(
      initialStart: initialStart,
      initialEnd: initialEnd,
      initialActive: initialActive,
      isNew: isNew,
      existingEntries: existingEntries,
    ),
  );
}

class TimerEditDialog extends StatefulWidget {
  final String initialStart;
  final String initialEnd;
  final bool initialActive;
  final bool isNew;
  final List<Map<String, dynamic>> existingEntries;

  const TimerEditDialog({
    super.key,
    required this.initialStart,
    required this.initialEnd,
    required this.initialActive,
    this.isNew = false,
    this.existingEntries = const [],
  });

  @override
  State<TimerEditDialog> createState() => _TimerEditDialogState();
}

class _TimerEditDialogState extends State<TimerEditDialog> {
  late int _startHour, _startMinute, _endHour, _endMinute;
  late bool _active;
  String? _errorMessage; // shown inline near the time cards when validation fails

  @override
  void initState() {
    super.initState();
    final s = widget.initialStart.split(':');
    final e = widget.initialEnd.split(':');
    _startHour = int.parse(s[0]);
    _startMinute = int.parse(s[1]);
    _endHour = int.parse(e[0]);
    _endMinute = int.parse(e[1]);
    _active = widget.initialActive;
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  void _changeStartHour(int d) => setState(() {
        _startHour = ((_startHour + d) % 24 + 24) % 24;
        _errorMessage = null; // clear stale error as soon as they adjust
      });
  void _changeStartMinute(int d) => setState(() {
        _startMinute = ((_startMinute + d * 5) % 60 + 60) % 60;
        _errorMessage = null;
      });
  void _changeEndHour(int d) => setState(() {
        _endHour = ((_endHour + d) % 24 + 24) % 24;
        _errorMessage = null;
      });
  void _changeEndMinute(int d) => setState(() {
        _endMinute = ((_endMinute + d * 5) % 60 + 60) % 60;
        _errorMessage = null;
      });

  int _toMinutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  // Returns an error message if the current start/end is invalid, or
  // overlaps any entry in existingEntries; null if it's fine to save.
  // Two ranges [s1,e1) and [s2,e2) overlap iff s1 < e2 && s2 < e1 —
  // touching exactly at the boundary (e.g. 08:00-10:00 and 10:00-12:00)
  // does NOT count as an overlap.
  String? _validate() {
    final startMin = _startHour * 60 + _startMinute;
    final endMin = _endHour * 60 + _endMinute;

    if (endMin <= startMin) {
      return 'End time must be after start time';
    }

    for (final entry in widget.existingEntries) {
      final otherStart = _toMinutes(entry['start'] as String);
      final otherEnd = _toMinutes(entry['end'] as String);
      if (startMin < otherEnd && otherStart < endMin) {
        return 'Overlaps with ${entry['start']}–${entry['end']}';
      }
    }
    return null;
  }

  void _onDonePressed() {
    final error = _validate();
    if (error != null) {
      setState(() => _errorMessage = error);
      return; // block save — Navigator.pop never runs, dialog stays open
    }
    Navigator.of(context).pop(
      TimerEditResult.save(
        start: '${_two(_startHour)}:${_two(_startMinute)}',
        end: '${_two(_endHour)}:${_two(_endMinute)}',
        active: _active,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorMessage != null;

    return Dialog(
      elevation: 10,
      backgroundColor: AppColors.white,
      shadowColor: AppColors.black,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(35.r)),
      insetPadding: EdgeInsets.symmetric(horizontal: 35.w, vertical: 25.h),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 25.w, vertical: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 30.w,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  widget.isNew ? 'Add timer' : 'Edit timer',
                  style: AppTextStyles.title,
                  textAlign: TextAlign.center,
                ),
                if (!widget.isNew)
                  Positioned(
                    left: 0,
                    child: IconButton(
                      onPressed: () => Navigator.of(context)
                          .pop(const TimerEditResult.delete()),
                      icon: Icon(Icons.delete_outline, color: AppColors.red, size: 26.sp),
                      tooltip: 'Delete',
                    ),
                  ),
              ],
            ),
            Column(
              spacing: 15.w,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text('Timer set from', style: AppTextStyles.smallRegular),
                TimeSelectionCard(
                  hours: _two(_startHour),
                  minutes: _two(_startMinute),
                  onHoursDelta: _changeStartHour,
                  onMinutesDelta: _changeStartMinute,
                  hasError: hasError,
                ),
                Text('Until', style: AppTextStyles.smallRegular),
                TimeSelectionCard(
                  hours: _two(_endHour),
                  minutes: _two(_endMinute),
                  onHoursDelta: _changeEndHour,
                  onMinutesDelta: _changeEndMinute,
                  hasError: hasError,
                ),
                if (hasError)
                  Padding(
                    padding: EdgeInsets.only(top: 4.h),
                    child: Text(
                      _errorMessage!,
                      style: AppTextStyles.smallBold.copyWith(color: AppColors.red),
                    ),
                  ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _DialogButton(
                  label: 'Cancel',
                  color: AppColors.grey,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                _DialogButton(
                  label: 'Done',
                  color: AppColors.red,
                  onPressed: _onDonePressed,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _DialogButton({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: AppColors.white,
        padding: EdgeInsets.symmetric(vertical: 15.h, horizontal: 20.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15.r),
          side: BorderSide(color: AppColors.black, width: 4.w),
        ),
        elevation: 0,
      ),
      child: Text(label, style: AppTextStyles.labelRegular.copyWith(color: AppColors.white)),
    );
  }
}