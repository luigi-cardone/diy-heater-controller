import 'dart:async';
import 'package:flutter/material.dart';
import 'package:termostato_app/design/app_components.dart';
import 'package:termostato_app/logic/device_session.dart';
import 'package:termostato_app/logic/device_api.dart';

class HomeScreen extends StatefulWidget {
  final SessionController session;
  const HomeScreen({super.key, required this.session});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// Schedule keys are English day names; UI tabs are Italian abbreviations
// in Lun..Dom order — this list maps tab index -> schedule key. This is
// also the format the device's /status "day" field uses, so it can be
// matched directly against this list without translation.
const List<String> _scheduleDayKeys = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

class _HomeScreenState extends State<HomeScreen> {
  late final DeviceApi _api;
  Timer? _pollTimer;

  bool _isOn = false;
  bool _togglingPower = false;
  String _nextEvent = '';
  String _action = '';

  int _activeDayIndex = 0; // defaults to Monday; adjusted to "today" below
  Map<String, List<Map<String, dynamic>>> _schedule = {};

  // Guards against a periodic poll clobbering the screen mid-save with
  // stale data while a POST /schedule is in flight.
  bool _loadingScreen = false;

  @override
  void initState() {
    super.initState();
    _api = DeviceApi(widget.session);

    final todayIndex = DateTime.now().weekday - 1;
    _activeDayIndex = todayIndex.clamp(0, 6);
    _refreshStatus();
    _refreshSchedule();

    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _refreshStatus();
      _refreshSchedule();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    final result = await _api.get('/status');
    if (!mounted || !result.success) return;

    final data = result.data as Map<String, dynamic>;
    setState(() {
      _isOn = data['heater'] as bool? ?? _isOn;
      _nextEvent = data['next_event'] as String? ?? '';
      _action = data['action'] as String? ?? '';
    });
  }

  Future<void> _refreshSchedule() async {
    if (_loadingScreen) return; // don't overwrite an in-flight local edit
    final result = await _api.get('/schedule');
    if (!mounted || !result.success) return;
    setState(() => _schedule = _parseScheduleResponse(result.data));
  }

  Map<String, List<Map<String, dynamic>>> _parseScheduleResponse(dynamic data) {
    final raw =
        (data as Map<String, dynamic>)['schedule'] as Map<String, dynamic>? ??
        {};
    return raw.map(
      (day, entries) => MapEntry(
        day,
        (entries as List)
            .cast<Map<String, dynamic>>()
            .map(
              (e) => {
                'start': e['start'] as String,
                'end': e['end'] as String,
                'active': e['active'] as bool,
              },
            )
            .toList(),
      ),
    );
  }

  Future<void> _togglePower() async {
    if (_togglingPower) return;
    setState(() => _togglingPower = true);
    setState(() => _loadingScreen = true);

    final wantsOn = !_isOn;
    final result = await _api.get(wantsOn ? '/heater/on' : '/heater/off');

    if (mounted && result.success) {
      setState(() => _isOn = wantsOn);
    } else if (mounted && result.isUnauthorized) {
      Navigator.of(context).pushReplacementNamed('/startup');
    }

    if (mounted) setState(() => _togglingPower = false);
    setState(() => _loadingScreen = false);
    _refreshStatus();
  }

  void _activatateDay(int index) {
    setState(() => _activeDayIndex = index % 7);
  }

  // Single choke point for every schedule mutation. Takes the FULL,
  // already-modified schedule map and POSTs it as-is per the device's
  // "whole object" contract — callers never send partial diffs.
  Future<bool> _saveSchedule(
    Map<String, List<Map<String, dynamic>>> updated,
  ) async {
    setState(() => _loadingScreen = true);

    final result = await _api.post('/schedule', updated);

    if (!mounted) return false;

    if (result.success) {
      setState(() {
        _schedule = updated;
        _loadingScreen = false;
      });
      return true;
    }

    setState(() => _loadingScreen = false);
    if (result.isUnauthorized) {
      Navigator.of(context).pushReplacementNamed('/startup');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save schedule. Try again.')),
      );
    }
    return false;
  }

  // Deep-copies _schedule so callers can mutate the selected day's list
  // freely before handing it to _saveSchedule without corrupting the
  // widget's current state if the save ends up failing.
  Map<String, List<Map<String, dynamic>>> _copySchedule() {
    return _schedule.map(
      (day, entries) => MapEntry(
        day,
        entries.map((e) => Map<String, dynamic>.from(e)).toList(),
      ),
    );
  }

  Future<void> _addTimer() async {
    final selectedDayKey = _scheduleDayKeys[_activeDayIndex];
    final entriesForDay = _schedule[selectedDayKey] ?? const [];

    final result = await showTimerEditDialog(
      context,
      isNew: true,
      existingEntries:
          entriesForDay, // check against every timer already on this day
    );
    if (result == null || result.deleted || !mounted) return;

    final updated = _copySchedule();
    updated.putIfAbsent(selectedDayKey, () => []);
    updated[selectedDayKey]!.add({
      'start': result.start,
      'end': result.end,
      'active': result.active,
    });

    await _saveSchedule(updated);
  }

  Future<void> _onTimerTap(Map<String, dynamic> rawEntry) async {
    final selectedDayKey = _scheduleDayKeys[_activeDayIndex];
    final entriesForDay = _schedule[selectedDayKey] ?? const [];
    final index = entriesForDay.indexOf(rawEntry);
    if (index == -1) return;

    // Exclude the entry being edited from its own overlap check — otherwise
    // it would always "overlap" with itself.
    final otherEntries = [
      for (var i = 0; i < entriesForDay.length; i++)
        if (i != index) entriesForDay[i],
    ];

    final result = await showTimerEditDialog(
      context,
      initialStart: rawEntry['start'] as String,
      initialEnd: rawEntry['end'] as String,
      initialActive: rawEntry['active'] as bool,
      existingEntries: otherEntries,
    );
    if (result == null || !mounted) return;

    final updated = _copySchedule();
    final dayList = updated[selectedDayKey]!;

    if (result.deleted) {
      dayList.removeAt(index);
    } else {
      dayList[index] = {
        'start': result.start,
        'end': result.end,
        'active': result.active,
      };
    }

    await _saveSchedule(updated);
  }

  // The small inline switch on a TimerCard (distinct from the big
  // power toggle) — flips just that entry's `active` flag and pushes
  // the whole schedule back, without opening the edit dialog.
  Future<void> _onTimerActiveChanged(
    Map<String, dynamic> rawEntry,
    bool newActive,
  ) async {
    final selectedDayKey = _scheduleDayKeys[_activeDayIndex];
    final entriesForDay = _schedule[selectedDayKey] ?? const [];
    final index = entriesForDay.indexOf(rawEntry);
    if (index == -1) return;

    final updated = _copySchedule();
    updated[selectedDayKey]![index]['active'] = newActive;

    await _saveSchedule(updated);
  }

  List<Map<String, dynamic>> _timersForSelectedDay() {
    final selectedDayKey = _scheduleDayKeys[_activeDayIndex];
    final allEntriesForDay = _schedule[selectedDayKey] ?? const [];

    return allEntriesForDay
        .where((entry) => entry['start'] != null && entry['end'] != null)
        .map(
          (entry) => {
            'start': entry['start'],
            'subtitle': 'until ${entry['end']}',
            'active': entry['active'] ?? false,
            'raw': entry,
          },
        )
        .toList();
  }

  String _statusSubtitle() {
    final todayKey = _scheduleDayKeys[DateTime.now().weekday - 1];
    final todayEntries = _schedule[todayKey] ?? const [];
    final now = TimeOfDay.now();
    int toMinutes(String hhmm) {
      final p = hhmm.split(':');
      return int.parse(p[0]) * 60 + int.parse(p[1]);
    }

    final nowMin = now.hour * 60 + now.minute;
    for (final e in todayEntries) {
      final start = toMinutes(e['start'] as String);
      final end = toMinutes(e['end'] as String);
      if (nowMin >= start && nowMin < end) {
        return 'from ${e['start']} to ${e['end']}';
      }
    }

    if (_nextEvent.isNotEmpty) {
      return _action.isNotEmpty
          ? 'next event at $_nextEvent'
          : 'until $_nextEvent';
    }
    return _isOn ? 'on' : 'off';
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 25.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.data_usage_outlined, size: 28),
                  color: AppColors.black,
                ),
                IconButton(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    '/security',
                    arguments: <String, String>{'modification': 'true'},
                  ),
                  icon: const Icon(Icons.password_outlined, size: 28),
                  color: AppColors.black,
                ),
              ],
            ),
          ),
          Flexible(
            child: PageCard(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.start,
                spacing: 15,
                children: [
                  Text(
                    'Home',
                    style: AppTextStyles.huge,
                    textAlign: TextAlign.center,
                  ),
                  StatusToggleCard(
                    isOn: _isOn,
                    subtitle: _statusSubtitle(),
                    onToggle: _togglePower,
                  ),
                  DayTabRow(
                    days: _scheduleDayKeys
                        .map((day) => day.substring(0, 3))
                        .toList(),
                    activeIndex: _activeDayIndex,
                    onActivateDay: _activatateDay,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: _timersForSelectedDay()
                            .map(
                              (timer) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: TimerCard(
                                  start: timer['start'] as String,
                                  subtitle: timer['subtitle'] as String,
                                  active: timer['active'] as bool,
                                  // Prevent opening a second dialog / firing a
                                  // second mutation while one is already
                                  // in-flight and being POSTed.
                                  onTap: _loadingScreen
                                      ? null
                                      : () => _onTimerTap(
                                          timer['raw'] as Map<String, dynamic>,
                                        ),
                                  onActiveChanged: _loadingScreen
                                      ? null
                                      : (newActive) => _onTimerActiveChanged(
                                          timer['raw'] as Map<String, dynamic>,
                                          newActive,
                                        ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                  if (_loadingScreen)
                    Text(
                      "Loading...",
                      style: AppTextStyles.smallBold,
                      textAlign: TextAlign.center,
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FloatingAddButton(
                      onPressed: _loadingScreen ? () {} : () => _addTimer(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}