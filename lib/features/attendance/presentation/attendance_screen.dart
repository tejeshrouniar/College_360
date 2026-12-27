import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../domain/attendance_calculator.dart';

/// Clean, fast attendance view (overall + per-subject records, no clutter).
class AttendanceScreen extends StatefulWidget {
  final double targetPercent;
  final List<CourseAttendance>? initialCourses;

  const AttendanceScreen({
    super.key,
    this.targetPercent = 75.0,
    this.initialCourses,
  });

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List<CourseAttendance> _courses = const [];
  bool _loading = true;
  bool _usingSample = false;

  static const List<CourseAttendance> _sampleCourses = [
    CourseAttendance(
      courseId: 'c1',
      courseCode: 'CS501',
      courseName: 'Operating Systems',
      present: 22,
      total: 26,
    ),
    CourseAttendance(
      courseId: 'c2',
      courseCode: 'CS502',
      courseName: 'Software Engineering',
      present: 14,
      total: 20,
    ),
    CourseAttendance(
      courseId: 'c3',
      courseCode: 'CS503',
      courseName: 'Database Management',
      present: 19,
      total: 22,
    ),
    CourseAttendance(
      courseId: 'c4',
      courseCode: 'CS504',
      courseName: 'Algorithms & Complexity',
      present: 16,
      total: 24,
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialCourses != null) {
      _courses = widget.initialCourses!;
      _loading = false;
    } else {
      _loadAttendance();
    }
  }

  Future<void> _loadAttendance() async {
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) {
      if (!mounted) return;
      setState(() {
        _courses = _sampleCourses;
        _usingSample = true;
        _loading = false;
      });
      return;
    }

    try {
      final rows = await client.rpc(CollegeRpcs.attendanceSummary);
      final parsed = (rows as List<dynamic>)
          .map(
            (e) => CourseAttendance.fromRpc(
              Map<String, dynamic>.from(e as Map),
              targetPercent: widget.targetPercent,
            ),
          )
          .toList();
      if (!mounted) return;
      setState(() {
        _courses = parsed.isEmpty ? _sampleCourses : parsed;
        _usingSample = parsed.isEmpty;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _courses = _sampleCourses;
        _usingSample = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPresent = _courses.fold<int>(0, (s, c) => s + c.present);
    final totalClasses = _courses.fold<int>(0, (s, c) => s + c.total);
    final overallPct = AttendanceCalculator.percentage(
      totalPresent,
      totalClasses,
    );
    final overallOk = totalClasses == 0 || overallPct >= widget.targetPercent;
    final lowCount = _courses.where((c) => !c.meetsTarget).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                CollegeSkeletonBox(height: 140, radius: 22),
                SizedBox(height: 16),
                CollegeSkeletonBox(height: 98, radius: 16),
                SizedBox(height: 12),
                CollegeSkeletonBox(height: 98, radius: 16),
              ],
            )
          : RefreshIndicator(
              onRefresh: _loadAttendance,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  CollegeHeroCard(
                    eyebrow: 'OVERALL ATTENDANCE',
                    title: '${overallPct.toStringAsFixed(1)}%',
                    subtitle: AttendanceCalculator.summaryText(
                      totalPresent,
                      totalClasses,
                    ),
                    action: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        CollegeStatusPill(
                          label: overallOk
                              ? 'On Track (≥${widget.targetPercent.toStringAsFixed(0)}%)'
                              : 'Below ${widget.targetPercent.toStringAsFixed(0)}%',
                          fg: overallOk
                              ? AppTheme.successFg
                              : AppTheme.warningFg,
                          bg: overallOk
                              ? AppTheme.successBg
                              : AppTheme.warningBg,
                        ),
                        if (lowCount > 0)
                          CollegeStatusPill(
                            label: '$lowCount low',
                            fg: AppTheme.errorFg,
                            bg: AppTheme.errorBg,
                          ),
                      ],
                    ),
                  ),
                  if (_usingSample) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Showing sample records until your enrollments sync.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Subjects',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _courses.length; i++) ...[
                    CollegeFadeSlide(
                      index: i,
                      child: _CourseAttendanceCard(course: _courses[i]),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
    );
  }
}

class _CourseAttendanceCard extends StatelessWidget {
  final CourseAttendance course;

  const _CourseAttendanceCard({required this.course});

  @override
  Widget build(BuildContext context) {
    final ok = course.meetsTarget;
    final fg = ok ? AppTheme.successFg : AppTheme.errorFg;
    final bg = ok ? AppTheme.successBg : AppTheme.errorBg;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.courseCode,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.burgundyPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      course.courseName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CollegeStatusPill(
                label: '${course.percentage.toStringAsFixed(1)}%',
                fg: fg,
                bg: bg,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: 0,
                end: (course.percentage / 100).clamp(0.0, 1.0),
              ),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 7,
                backgroundColor: AppTheme.borderSubtle.withValues(alpha: 0.6),
                valueColor: AlwaysStoppedAnimation<Color>(fg),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AttendanceCalculator.summaryText(course.present, course.total),
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
