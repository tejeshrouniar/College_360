import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/data/academic_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Faculty Portal: mark attendance scoped strictly to the faculty member's
/// assigned classes & courses (one-tap roster + QR session code + Supabase save).
class FacultyAttendanceScreen extends StatefulWidget {
  final String userRole;
  final String? userEmail;

  const FacultyAttendanceScreen({
    super.key,
    this.userRole = 'faculty',
    this.userEmail,
  });

  @override
  State<FacultyAttendanceScreen> createState() =>
      _FacultyAttendanceScreenState();
}

class _FacultyAttendanceScreenState extends State<FacultyAttendanceScreen> {
  final CampusDirectoryStore _dir = CampusDirectoryStore.instance;
  late FacultyAssignmentItem _selected;
  final Map<String, bool> _present = {};
  final Map<String, bool> _cleared = {};
  DateTime _sessionDate = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _dir.addListener(_onDirChange);
    final allowed = _allowedAssignments;
    _selected = allowed.first;
    _rebuildRoster();
    _dir.refreshAll();
  }

  List<FacultyAssignmentItem> get _allowedAssignments =>
      _dir.assignmentsFor(role: widget.userRole, email: widget.userEmail);

  void _onDirChange() {
    if (!mounted) return;
    final allowed = _allowedAssignments;
    if (allowed.isNotEmpty &&
        !allowed.any((a) => a.id == _selected.id)) {
      _selected = allowed.first;
    }
    _rebuildRoster();
    setState(() {});
  }

  void _rebuildRoster() {
    final students = _dir.studentsInClass(_selected.classCode);
    final next = <String, bool>{};
    if (students.isNotEmpty) {
      for (final s in students) {
        final label = '${s.rollNumber ?? 'ID'} · ${s.fullName}';
        next[label] = _present[label] ?? true;
      }
    } else {
      for (final label in const [
        'CS2024001 · Aarav Sharma',
        'CS2024002 · Ananya Verma',
        'CS2024003 · Kabir Patel',
        'CS2024004 · Diya Singh',
      ]) {
        next[label] = _present[label] ?? true;
      }
    }
    _present
      ..clear()
      ..addAll(next);
    final nextClear = <String, bool>{
      for (final k in next.keys) k: _cleared[k] ?? false,
    };
    _cleared
      ..clear()
      ..addAll(nextClear);
  }

  @override
  void dispose() {
    _dir.removeListener(_onDirChange);
    super.dispose();
  }

  void _showQrSession() {
    final code =
        'C360-ATT:${_selected.classCode}:${_selected.courseCode}:${DateTime.now().millisecondsSinceEpoch ~/ 60000}';
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'QR Attendance Session',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${_selected.courseCode} · ${_selected.classCode}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: CollegeColors.of(context).borderSubtle),
              ),
              child: QrImageView(
                data: code,
                size: 190,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Display on projector for ${_selected.classCode} students to check in.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: CollegeOneLineButton(
                label: 'Close session',
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveAttendance() async {
    setState(() => _saving = true);
    final presentCount = _present.values.where((v) => v).length;
    final total = _present.length;
    final synced = await _dir.saveAttendance(
      courseCode: _selected.courseCode,
      classCode: _selected.classCode,
      sessionDate: _sessionDate,
      presentByStudent: Map<String, bool>.from(_present),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced
              ? 'Attendance synced to Supabase for ${_selected.courseCode} · ${_selected.classCode} ($presentCount/$total).'
              : 'Attendance saved locally for ${_selected.courseCode} · ${_selected.classCode} ($presentCount/$total). Connect Supabase to persist.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = CollegeColors.of(context);
    final allowed = _allowedAssignments;
    final presentCount = _present.values.where((v) => v).length;
    final total = _present.length;
    final dateLabel =
        '${_sessionDate.day.toString().padLeft(2, '0')}/${_sessionDate.month.toString().padLeft(2, '0')}/${_sessionDate.year}';

    final clearedCount = _cleared.values.where((v) => v).length;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Class Attendance & Review'),
          actions: [
            IconButton(
              tooltip: 'Open QR session',
              onPressed: _showQrSession,
              icon: const Icon(Icons.qr_code_2_rounded),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Attendance ($presentCount/$total)'),
              Tab(text: 'Work Clearance ($clearedCount/$total)'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
          DropdownButtonFormField<String>(
            initialValue: _selected.id,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: widget.userRole == 'admin' || widget.userRole == 'hod'
                  ? 'Class & Course (All)'
                  : 'Assigned Class & Course',
            ),
            items: [
              for (final a in allowed)
                DropdownMenuItem(
                  value: a.id,
                  child: Text(
                    '${a.courseCode} · ${a.classCode} (${a.courseName})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) {
              final next = allowed.where((a) => a.id == id).firstOrNull;
              if (next != null) {
                setState(() {
                  _selected = next;
                  _rebuildRoster();
                });
              }
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _sessionDate,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 60),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 7)),
                    );
                    if (picked != null) setState(() => _sessionDate = picked);
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text('Date: $dateLabel'),
                ),
              ),
              const SizedBox(width: 8),
              CollegeStatusPill(
                label: _selected.classCode,
                fg: scheme.primary,
                bg: scheme.primaryContainer,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CollegeStatTile(
                  label: 'Present',
                  value: '$presentCount / $total',
                  valueColor: c.successFg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CollegeStatTile(
                  label: 'Absent',
                  value: '${total - presentCount}',
                  valueColor: (total - presentCount) > 0
                      ? c.errorFg
                      : c.successFg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Material(
            color: scheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: c.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < _present.length; i++) ...[
                  if (i > 0) const Divider(),
                  Builder(
                    builder: (context) {
                      final entry = _present.entries.elementAt(i);
                      return CheckboxListTile(
                        title: Text(
                          entry.key,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          entry.value ? 'Present' : 'Absent',
                          style: TextStyle(
                            fontSize: 12,
                            color: entry.value ? c.successFg : c.errorFg,
                          ),
                        ),
                        value: entry.value,
                        onChanged: (v) =>
                            setState(() => _present[entry.key] = v ?? false),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          CollegeOneLineButton(
            label: _saving
                ? 'Saving...'
                : 'Save attendance ($presentCount/$total)',
            icon: Icons.check_rounded,
            onPressed: _saving ? null : _saveAttendance,
          ),
          const SizedBox(height: 8),
          CollegeOneLineButton(
            label: 'Show QR attendance code',
            icon: Icons.qr_code_rounded,
            outlined: true,
            onPressed: _showQrSession,
          ),
        ],
      ),
      ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Text(
            'Mark whether each student in ${_selected.classCode} has completed all labs, assignments & coursework for ${_selected.courseCode}.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Material(
            color: scheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: c.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < _cleared.length; i++) ...[
                  if (i > 0) const Divider(),
                  Builder(
                    builder: (context) {
                      final entry = _cleared.entries.elementAt(i);
                      return CheckboxListTile(
                        title: Text(
                          entry.key,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          entry.value ? 'Work completed (Cleared)' : 'Pending coursework',
                          style: TextStyle(
                            fontSize: 12,
                            color: entry.value ? c.successFg : c.warningFg,
                          ),
                        ),
                        value: entry.value,
                        onChanged: (v) =>
                            setState(() => _cleared[entry.key] = v ?? false),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          CollegeOneLineButton(
            label: 'Save clearance ($clearedCount/$total)',
            icon: Icons.verified_outlined,
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Saved work clearance for ${_selected.courseCode} · ${_selected.classCode} ($clearedCount/$total cleared).',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ],
  ),
      ),
    );
  }
}
