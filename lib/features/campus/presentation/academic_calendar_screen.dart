import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

class CalendarEntry {
  final String id;
  final String entryType; // holiday | exam_date
  final String title;
  final String description;
  final String eventDate;
  final String? semester;
  final String? department;

  const CalendarEntry({
    required this.id,
    required this.entryType,
    required this.title,
    this.description = '',
    required this.eventDate,
    this.semester,
    this.department,
  });

  factory CalendarEntry.fromMap(Map<String, dynamic> m) => CalendarEntry(
        id: m['id'].toString(),
        entryType: (m['entry_type'] as String?) ?? 'holiday',
        title: (m['title'] as String?) ?? '',
        description: (m['description'] as String?) ?? '',
        eventDate: (m['event_date'] as String?) ?? '',
        semester: m['semester']?.toString(),
        department: m['department'] as String?,
      );
}

/// Shared Holiday List & Exam Date Calendar visible to Student, Faculty & Admin.
/// Only Admin / HOD can add single entries or bulk-import a CSV list.
class AcademicCalendarScreen extends StatefulWidget {
  final String userRole;

  const AcademicCalendarScreen({super.key, this.userRole = 'student'});

  @override
  State<AcademicCalendarScreen> createState() => _AcademicCalendarScreenState();
}

class _AcademicCalendarScreenState extends State<AcademicCalendarScreen> {
  bool get _canManage =>
      widget.userRole == 'admin' || widget.userRole == 'hod';

  bool _loading = true;
  List<CalendarEntry> _entries = [
    const CalendarEntry(
      id: 'h-1',
      entryType: 'holiday',
      title: 'Republic Day',
      eventDate: '2027-01-26',
      description: 'Campus closed',
    ),
    const CalendarEntry(
      id: 'h-2',
      entryType: 'holiday',
      title: 'Holi Break',
      eventDate: '2027-03-22',
      description: 'National holiday',
    ),
    const CalendarEntry(
      id: 'e-1',
      entryType: 'exam_date',
      title: 'Mid-Semester Examinations Begin',
      eventDate: '2027-02-15',
      semester: '5',
      description: 'All departments · Detailed seating released 1 week prior',
    ),
    const CalendarEntry(
      id: 'e-2',
      entryType: 'exam_date',
      title: 'End-Semester Theory Exams',
      eventDate: '2027-05-10',
      semester: '5',
      description: 'Regular & backlog candidates',
    ),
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
      setState(() => _loading = false);
      return;
    }
    try {
      final rows = await client
          .from(CollegeTables.academicCalendar)
          .select('*')
          .order('event_date', ascending: true);
      final parsed = (rows as List<dynamic>)
          .map((e) => CalendarEntry.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (!mounted) return;
      setState(() {
        if (parsed.isNotEmpty) _entries = parsed;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _addEntryDialog() async {
    String type = 'holiday';
    final titleCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: '2027-04-14');
    final descCtrl = TextEditingController();
    final semCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) => AlertDialog(
          title: const Text('Add calendar entry'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'holiday', label: Text('Holiday')),
                    ButtonSegment(value: 'exam_date', label: Text('Exam Date')),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) => setModal(() => type = s.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Date (YYYY-MM-DD)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: semCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Semester (optional)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );

    final title = titleCtrl.text.trim();
    final date = dateCtrl.text.trim();
    final desc = descCtrl.text.trim();
    final sem = semCtrl.text.trim();
    titleCtrl.dispose();
    dateCtrl.dispose();
    descCtrl.dispose();
    semCtrl.dispose();

    if (ok != true || title.isEmpty || date.isEmpty || !mounted) return;
    final entry = CalendarEntry(
      id: 'local-cal-${DateTime.now().millisecondsSinceEpoch}',
      entryType: type,
      title: title,
      description: desc,
      eventDate: date,
      semester: sem.isEmpty ? null : sem,
    );
    setState(() => _entries = [..._entries, entry]
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate)));

    final client = SupabaseService.client;
    if (client != null && client.auth.currentUser != null) {
      try {
        await client.from(CollegeTables.academicCalendar).insert({
          'entry_type': type,
          'title': title,
          'event_date': date,
          'description': desc,
          'semester': int.tryParse(sem),
          'created_by': client.auth.currentUser!.id,
        });
        await _load();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not sync to Supabase: $e')),
        );
      }
    }
  }

  Future<void> _importCsvDialog() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Holidays / Exam Dates CSV'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Format:\ndate,type(holiday|exam_date),title,semester,notes',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText:
                      '2027-08-15,holiday,Independence Day,,Campus closed\n'
                      '2027-11-20,exam_date,End Sem Theory,5,All branches',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    final raw = ctrl.text;
    ctrl.dispose();
    if (ok != true || raw.trim().isEmpty || !mounted) return;

    int imported = 0;
    final client = SupabaseService.client;
    for (final line in raw.split(RegExp(r'\r?\n'))) {
      final t = line.trim();
      if (t.isEmpty || t.toLowerCase().startsWith('date,')) continue;
      final parts = t.split(',').map((p) => p.trim()).toList();
      if (parts.length < 3) continue;
      final date = parts[0];
      final type = parts[1] == 'exam_date' ? 'exam_date' : 'holiday';
      final title = parts[2];
      final sem = parts.length > 3 ? parts[3] : '';
      final notes = parts.length > 4 ? parts[4] : '';
      _entries = [
        ..._entries,
        CalendarEntry(
          id: 'csv-cal-${DateTime.now().microsecondsSinceEpoch}-$imported',
          entryType: type,
          title: title,
          eventDate: date,
          semester: sem.isEmpty ? null : sem,
          description: notes,
        ),
      ];
      if (client != null && client.auth.currentUser != null) {
        try {
          await client.from(CollegeTables.academicCalendar).insert({
            'entry_type': type,
            'title': title,
            'event_date': date,
            'description': notes,
            'semester': int.tryParse(sem),
            'created_by': client.auth.currentUser!.id,
          });
        } catch (_) {}
      }
      imported++;
    }
    if (!mounted) return;
    setState(() {
      _entries.sort((a, b) => a.eventDate.compareTo(b.eventDate));
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Imported $imported calendar entry(s).')),
    );
  }

  Widget _buildList(List<CalendarEntry> list, bool isHoliday) {
    final c = CollegeColors.of(context);
    if (list.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CollegeModuleCard(
            icon: isHoliday ? Icons.celebration_outlined : Icons.event_note_outlined,
            title: isHoliday ? 'No holidays posted yet' : 'No exam dates posted yet',
            preview: _canManage
                ? 'Tap + Add or import a CSV list to publish for everyone.'
                : 'Check back once Admin publishes the semester calendar.',
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
      children: [
        for (final e in list) ...[
          CollegeModuleCard(
            icon: isHoliday
                ? Icons.celebration_outlined
                : Icons.event_note_outlined,
            title: e.title,
            preview:
                '${e.eventDate}'
                '${e.semester != null ? ' · Sem ${e.semester}' : ''}'
                '${e.description.isNotEmpty ? '\n${e.description}' : ''}',
            trailingBadge: CollegeStatusPill(
              label: isHoliday ? 'Holiday' : 'Exam',
              fg: isHoliday ? c.successFg : c.warningFg,
              bg: isHoliday ? c.successBg : c.warningBg,
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final holidays = _entries.where((e) => e.entryType == 'holiday').toList();
    final exams = _entries.where((e) => e.entryType == 'exam_date').toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Holidays & Exam Dates'),
          actions: _canManage
              ? [
                  IconButton(
                    tooltip: 'Import CSV',
                    onPressed: _importCsvDialog,
                    icon: const Icon(Icons.upload_file_outlined),
                  ),
                ]
              : null,
          bottom: TabBar(
            tabs: [
              Tab(text: 'Holidays (${holidays.length})'),
              Tab(text: 'Exam Dates (${exams.length})'),
            ],
          ),
        ),
        floatingActionButton: _canManage
            ? FloatingActionButton.extended(
                onPressed: _addEntryDialog,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Entry'),
              )
            : null,
        body: _loading
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [CollegeSkeletonBox(height: 96)],
              )
            : TabBarView(
                children: [
                  _buildList(holidays, true),
                  _buildList(exams, false),
                ],
              ),
      ),
    );
  }
}
