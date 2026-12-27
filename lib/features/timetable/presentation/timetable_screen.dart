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
    final daySlots =
        _slots.where((s) => s.dayOfWeek == _selectedDay).toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime));
    final nextClass = daySlots.where((s) => !s.isCancelled).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Timetable')),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                CollegeSkeletonBox(height: 132, radius: 22),
                SizedBox(height: 16),
                CollegeSkeletonBox(height: 88, radius: 16),
              ],
            )
          : RefreshIndicator(
              onRefresh: _loadTimetable,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  CollegeHeroCard(
                    eyebrow: '${_days[_selectedDay - 1].toUpperCase()} SCHEDULE',
                    title: nextClass != null
                        ? nextClass.courseName
                        : 'No classes scheduled',
                    subtitle: nextClass != null
                        ? '${nextClass.timeRange} · Room ${nextClass.room}'
                            '${nextClass.facultyName != null ? ' · ${nextClass.facultyName}' : ''}'
                        : 'Enjoy your free day or review assignments.',
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 44,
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
                          selectedColor: AppTheme.burgundySoft,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? AppTheme.burgundyPrimary
                                : AppTheme.textSecondary,
                          ),
                        );
                      },
                    ),
                  ),
                  if (_usingSample) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Showing sample schedule until your courses are added in Supabase.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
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
                        iconBg: slot.isCancelled
                            ? AppTheme.errorBg
                            : AppTheme.burgundySoft,
                        iconColor: slot.isCancelled
                            ? AppTheme.errorFg
                            : AppTheme.burgundyPrimary,
                        trailingBadge: slot.isCancelled
                            ? const CollegeStatusPill(
                                label: 'Cancelled',
                                fg: AppTheme.errorFg,
                                bg: AppTheme.errorBg,
                              )
                            : slot.weekPattern != 'all'
                                ? CollegeStatusPill(
                                    label:
                                        '${slot.weekPattern[0].toUpperCase()}${slot.weekPattern.substring(1)} wk',
                                    fg: AppTheme.infoFg,
                                    bg: AppTheme.infoBg,
                                  )
                                : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
    );
  }
}
