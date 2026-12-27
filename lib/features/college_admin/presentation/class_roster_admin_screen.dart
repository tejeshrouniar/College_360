import 'package:flutter/material.dart';

import '../../../core/data/academic_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Admin screen to manage:
/// 1. Classes / Sections (Dept + Sem + Section)
/// 2. Faculty Assignments (restrict each teacher strictly to assigned classes/courses)
/// 3. College Roster (paste CSV or add emails so Email/Google login auto-assigns
///    role, department, class, roll/employee ID & courses!)
class ClassRosterAdminScreen extends StatefulWidget {
  const ClassRosterAdminScreen({super.key});

  @override
  State<ClassRosterAdminScreen> createState() => _ClassRosterAdminScreenState();
}

class _ClassRosterAdminScreenState extends State<ClassRosterAdminScreen> {
  final CampusDirectoryStore _dir = CampusDirectoryStore.instance;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _dir.addListener(_onUpdate);
    _dir.refreshAll();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _dir.removeListener(_onUpdate);
    super.dispose();
  }

  Future<void> _addClassDialog() async {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final deptCtrl = TextEditingController(text: 'CSE');
    final semCtrl = TextEditingController(text: '5');
    final secCtrl = TextEditingController(text: 'A');

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add class / section'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Class code',
                  hintText: 'CSE-S5-C',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Display name',
                  hintText: 'B.Tech CSE · Sem 5 · Sec C',
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: deptCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'Dept'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: semCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Sem'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: secCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'Sec'),
                    ),
                  ),
                ],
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
            child: const Text('Create'),
          ),
        ],
      ),
    );

    final code = codeCtrl.text.trim();
    final name = nameCtrl.text.trim();
    final dept = deptCtrl.text.trim();
    final sem = int.tryParse(semCtrl.text.trim()) ?? 1;
    final sec = secCtrl.text.trim();
    codeCtrl.dispose();
    nameCtrl.dispose();
    deptCtrl.dispose();
    semCtrl.dispose();
    secCtrl.dispose();

    if (ok != true || code.isEmpty || !mounted) return;
    await _dir.addClass(
      code: code,
      name: name.isEmpty ? '$dept · Sem $sem · Sec $sec' : name,
      department: dept,
      semester: sem,
      section: sec,
    );
  }

  Future<void> _assignFacultyDialog() async {
    final emailCtrl = TextEditingController(text: 'faculty@college.edu');
    final nameCtrl = TextEditingController(text: 'Dr. Meera Iyer');
    final courseCtrl = TextEditingController(text: 'CS502');
    final courseNameCtrl = TextEditingController(text: 'Software Engineering');
    String selectedClass =
        _dir.classes.isNotEmpty ? _dir.classes.first.code : 'CSE-S5-A';

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) => AlertDialog(
          title: const Text('Assign faculty to class'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Faculty email',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Faculty name'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selectedClass,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Class / Section'),
                  items: [
                    for (final c in _dir.classes)
                      DropdownMenuItem(value: c.code, child: Text(c.code)),
                  ],
                  onChanged: (v) =>
                      setModal(() => selectedClass = v ?? selectedClass),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: courseCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Course code'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: courseNameCtrl,
                  decoration: const InputDecoration(labelText: 'Course name'),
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
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );

    final email = emailCtrl.text.trim();
    final name = nameCtrl.text.trim();
    final courseCode = courseCtrl.text.trim();
    final courseName = courseNameCtrl.text.trim();
    emailCtrl.dispose();
    nameCtrl.dispose();
    courseCtrl.dispose();
    courseNameCtrl.dispose();

    if (ok != true || email.isEmpty || courseCode.isEmpty || !mounted) return;
    final synced = await _dir.assignFaculty(
      facultyEmail: email,
      facultyName: name.isEmpty ? email.split('@').first : name,
      courseCode: courseCode,
      courseName: courseName,
      classCode: selectedClass,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced
              ? 'Assigned $courseCode · $selectedClass in Supabase.'
              : 'Assigned $courseCode · $selectedClass locally.',
        ),
      ),
    );
  }

  Future<void> _importCsvDialog() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import college roster CSV'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Format:\nemail,role,full_name,id,dept,sem,sec,class_code,courses(;)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText:
                      'rohan@college.edu,student,Rohan Mehta,CS2024005,CSE,5,A,CSE-S5-A,CS501;CS502',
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
    final count = await _dir.importRosterCsv(raw);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Imported $count roster entries.')),
    );
  }

  Future<void> _syncAll() async {
    setState(() => _syncing = true);
    final synced = await _dir.runBulkRosterSync();
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced != null
              ? 'Synced $synced signed-in user(s) with college roster.'
              : 'Connect Supabase to run server-side bulk roster sync.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Classes & Assignments'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Classes'),
              Tab(text: 'Faculty'),
              Tab(text: 'Roster'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Classes tab
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _addClassDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add class'),
                  ),
                ),
                const SizedBox(height: 12),
                for (final cls in _dir.classes) ...[
                  CollegeModuleCard(
                    icon: Icons.groups_outlined,
                    title: cls.name,
                    preview:
                        'Code: ${cls.code} · Dept: ${cls.department} · Sem ${cls.semester} Sec ${cls.section}',
                    trailingBadge: CollegeStatusPill(
                      label:
                          '${_dir.studentsInClass(cls.code).length} students',
                      fg: c.infoFg,
                      bg: c.infoBg,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
            // Faculty assignments tab
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _assignFacultyDialog,
                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                    label: const Text('Assign faculty'),
                  ),
                ),
                const SizedBox(height: 12),
                for (final a in _dir.assignments) ...[
                  CollegeModuleCard(
                    icon: Icons.badge_outlined,
                    title: '${a.facultyName} · ${a.courseCode}',
                    preview:
                        '${a.courseName} · Class ${a.classCode}\n${a.facultyEmail}',
                    trailingBadge: CollegeStatusPill(
                      label: 'Assigned',
                      fg: c.successFg,
                      bg: c.successBg,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
            // College Roster auto-provisioning tab
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _syncing ? null : _syncAll,
                      icon: const Icon(Icons.sync_rounded, size: 18),
                      label: Text(_syncing ? 'Syncing...' : 'Sync users'),
                    ),
                    FilledButton.icon(
                      onPressed: _importCsvDialog,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('Import CSV'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'When a student or teacher logs in with Email or Google matching an entry below, their role, department, class & courses are assigned automatically.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                for (final r in _dir.roster) ...[
                  CollegeModuleCard(
                    icon: r.roleKey == 'student'
                        ? Icons.school_outlined
                        : Icons.work_outline_rounded,
                    title: '${r.fullName} (${r.roleKey.toUpperCase()})',
                    preview:
                        '${r.email}\n'
                        '${r.rollNumber ?? r.employeeId ?? '-'} · '
                        '${r.classCode ?? r.departmentCode}'
                        '${r.courseCodes.isNotEmpty ? ' · ${r.courseCodes.join(', ')}' : ''}',
                    trailingBadge: CollegeStatusPill(
                      label: r.isSynced ? 'Synced' : 'Ready',
                      fg: r.isSynced ? c.successFg : c.warningFg,
                      bg: r.isSynced ? c.successBg : c.warningBg,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
