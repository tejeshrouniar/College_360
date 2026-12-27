import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import 'exam_form_screen.dart';

/// Exam Schedule, Hall Ticket / Admit Card preview & GPA/Results summary
/// synced from Supabase `exam_schedules` and `grades`.
class ExamsScreen extends StatefulWidget {
  final String userRole;
  final String userName;
  final String? userEmail;

  const ExamsScreen({
    super.key,
    this.userRole = 'student',
    this.userName = 'Student',
    this.userEmail,
  });

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  List<Map<String, String>> _schedule = const [];
  List<Map<String, String>> _grades = const [];
  bool _loading = true;
  bool _usingSample = false;

  static const _sampleSchedule = [
    {
      'code': 'CS501',
      'name': 'Operating Systems',
      'date': '12 Jan 2027',
      'time': '10:00 – 13:00',
      'room': 'Exam Hall A',
    },
    {
      'code': 'CS502',
      'name': 'Software Engineering',
      'date': '14 Jan 2027',
      'time': '10:00 – 13:00',
      'room': 'Exam Hall B',
    },
    {
      'code': 'CS503',
      'name': 'Database Management',
      'date': '16 Jan 2027',
      'time': '10:00 – 13:00',
      'room': 'Lab Block 2',
    },
  ];

  static const _sampleGrades = [
    {'code': 'CS401', 'name': 'Computer Networks', 'grade': 'A', 'score': '86%'},
    {'code': 'CS402', 'name': 'Discrete Maths', 'grade': 'A+', 'score': '92%'},
    {'code': 'CS403', 'name': 'Microprocessors', 'grade': 'B+', 'score': '79%'},
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) {
      if (!mounted) return;
      setState(() {
        _schedule = _sampleSchedule;
        _grades = _sampleGrades;
        _usingSample = true;
        _loading = false;
      });
      return;
    }

    try {
      final rows = await client
          .from(CollegeTables.examSchedules)
          .select('exam_date, start_time, end_time, room, courses(code, name)')
          .order('exam_date', ascending: true);
      final parsedSched = (rows as List<dynamic>).map((raw) {
        final m = Map<String, dynamic>.from(raw as Map);
        final course = m['courses'] as Map<String, dynamic>?;
        final st = (m['start_time'] as String?) ?? '';
        final et = (m['end_time'] as String?) ?? '';
        return {
          'code': (course?['code'] as String?) ?? 'EXAM',
          'name': (course?['name'] as String?) ?? 'Subject',
          'date': (m['exam_date'] as String?) ?? 'TBA',
          'time': '${st.length >= 5 ? st.substring(0, 5) : st} – '
              '${et.length >= 5 ? et.substring(0, 5) : et}',
          'room': (m['room'] as String?) ?? 'TBA',
        };
      }).toList();

      final gradeRows = await client
          .from(CollegeTables.grades)
          .select('grade_letter, score, max_score, courses(code, name)');
      final parsedGrades = (gradeRows as List<dynamic>).map((raw) {
        final m = Map<String, dynamic>.from(raw as Map);
        final course = m['courses'] as Map<String, dynamic>?;
        final score = (m['score'] as num?)?.toDouble() ?? 0;
        final max = (m['max_score'] as num?)?.toDouble() ?? 100;
        final pct = max > 0 ? ((score / max) * 100).round() : 0;
        return {
          'code': (course?['code'] as String?) ?? 'SUB',
          'name': (course?['name'] as String?) ?? 'Subject',
          'grade': (m['grade_letter'] as String?) ?? '-',
          'score': '$pct%',
        };
      }).toList();

      if (!mounted) return;
      setState(() {
        _schedule = parsedSched.isEmpty ? _sampleSchedule : parsedSched;
        _grades = parsedGrades.isEmpty ? _sampleGrades : parsedGrades;
        _usingSample = parsedSched.isEmpty && parsedGrades.isEmpty;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _schedule = _sampleSchedule;
        _grades = _sampleGrades;
        _usingSample = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Exams & GPA'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Schedule'),
              Tab(text: 'Results'),
            ],
          ),
        ),
        body: _loading
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [CollegeSkeletonBox(height: 110)],
              )
            : TabBarView(
                children: [
                  RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: CollegeStatTile(
                                label: 'Upcoming papers',
                                value: '${_schedule.length}',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: CollegeStatTile(
                                label: 'Admit card',
                                value: 'Eligible',
                                valueColor: c.successFg,
                              ),
                            ),
                          ],
                        ),
                        if (_usingSample) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Showing sample dates until exam schedules are published.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 14),
                        CollegeModuleCard(
                          icon: Icons.fact_check_outlined,
                          title: widget.userRole == 'student'
                              ? 'Examination Form & Hall Ticket'
                              : 'Exam Form Verification Queue',
                          preview: widget.userRole == 'student'
                              ? 'Submit exam form, check eligibility & download QR hall ticket'
                              : 'Verify student forms, check attendance/fees & issue hall tickets',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ExamFormScreen(
                                userRole: widget.userRole,
                                userName: widget.userName,
                                userEmail: widget.userEmail,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        for (final exam in _schedule) ...[
                          CollegeModuleCard(
                            icon: Icons.event_note_outlined,
                            title: '${exam['code']} · ${exam['name']}',
                            preview:
                                '${exam['date']} · ${exam['time']}\n${exam['room']}',
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                  RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                      children: [
                        const Row(
                          children: [
                            Expanded(
                              child: CollegeStatTile(
                                label: 'SGPA (prev)',
                                value: '8.72',
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: CollegeStatTile(
                                label: 'CGPA',
                                value: '8.54',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        for (final g in _grades) ...[
                          CollegeModuleCard(
                            icon: Icons.grade_outlined,
                            title: '${g['code']} · ${g['name']}',
                            preview: 'Score ${g['score']}',
                            trailingBadge: CollegeStatusPill(
                              label: g['grade'] ?? '-',
                              fg: c.successFg,
                              bg: c.successBg,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
