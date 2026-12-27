import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../domain/timetable_slot.dart';

class TimetableScreen extends StatefulWidget {
  final List<TimetableSlot>? initialSlots;

  const TimetableScreen({super.key, this.initialSlots});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  static const List<String> _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  List<TimetableSlot> _slots = const [];
  bool _loading = true;
  bool _usingSample = false;
  late int _selectedDay;

  @override
  void initState() {
    super.initState();
    final wd = DateTime.now().weekday;
    _selectedDay = (wd >= 1 && wd <= 6) ? wd : 1;
    if (widget.initialSlots != null) {
      _slots = widget.initialSlots!;
      _loading = false;
    } else {
      _loadTimetable();
    }
  }

  Future<void> _loadTimetable() async {
    setState(() => _loading = true);
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) {
      if (!mounted) return;
      setState(() {
        _slots = TimetableSamples.fallback;
        _usingSample = true;
        _loading = false;
      });
      return;
    }

    try {
      final rows = await client
          .from(CollegeTables.timetableSlots)
          .select(
            'id, day_of_week, start_time, end_time, room, week_pattern, is_cancelled, '
            'courses(code, name), profiles(full_name)',
          )
          .order('day_of_week')
          .order('start_time');
      final parsed = (rows as List<dynamic>)
          .map(
            (e) => TimetableSlot.fromSupabase(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
      if (!mounted) return;
      setState(() {
        _slots = parsed.isEmpty ? TimetableSamples.fallback : parsed;
        _usingSample = parsed.isEmpty;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _slots = TimetableSamples.fallback;
        _usingSample = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    final daySlots =
        _slots.where((s) => s.dayOfWeek == _selectedDay).toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime));
    final nextClass = daySlots.where((s) => !s.isCancelled).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Timetable')),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                CollegeSkeletonBox(height: 112, radius: 14),
                SizedBox(height: 14),
                CollegeSkeletonBox(height: 82, radius: 14),
              ],
            )
          : RefreshIndicator(
              onRefresh: _loadTimetable,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  CollegeHeroCard(
                    eyebrow: '${_days[_selectedDay - 1].toUpperCase()} SCHEDULE',
                    title: nextClass != null
                        ? nextClass.courseName
                        : 'No classes scheduled',
                    subtitle: nextClass != null
                        ? '${nextClass.timeRange} · Room ${nextClass.room}'
                            '${nextClass.facultyName != null ? ' · ${nextClass.facultyName}' : ''}'
                        : 'Free day to review assignments.',
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _days.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final day = index + 1;
                        final selected = day == _selectedDay;
                        return ChoiceChip(
                          label: Text(_days[index]),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedDay = day),
                        );
                      },
                    ),
                  ),
                  if (_usingSample) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Showing sample schedule until your courses are added in Supabase.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (daySlots.isEmpty)
                    const CollegeModuleCard(
                      icon: Icons.event_available_rounded,
                      title: 'Free day',
                      preview: 'No lectures or labs scheduled for this day.',
                    )
                  else
                    for (final slot in daySlots) ...[
                      CollegeModuleCard(
                        icon: slot.isCancelled
                            ? Icons.cancel_outlined
                            : Icons.schedule_rounded,
                        title: '${slot.courseCode} · ${slot.courseName}',
                        preview:
                            '${slot.timeRange} · Room ${slot.room}'
                            '${slot.facultyName != null ? '\n${slot.facultyName}' : ''}',
                        iconBg: slot.isCancelled ? c.errorBg : null,
                        iconColor: slot.isCancelled ? c.errorFg : null,
                        trailingBadge: slot.isCancelled
                            ? CollegeStatusPill(
                                label: 'Cancelled',
                                fg: c.errorFg,
                                bg: c.errorBg,
                              )
                            : slot.weekPattern != 'all'
                                ? CollegeStatusPill(
                                    label:
                                        '${slot.weekPattern[0].toUpperCase()}${slot.weekPattern.substring(1)} wk',
                                    fg: c.infoFg,
                                    bg: c.infoBg,
                                  )
                                : null,
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
    );
  }
}
