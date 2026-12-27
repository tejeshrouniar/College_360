import 'package:flutter/material.dart';

import '../../../core/data/academic_models.dart';
import '../../../core/data/campus_live_store.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// Live Assignments & Quizzes screen synced via [CampusLiveStore]
/// (Supabase Realtime + instant local optimistic updates).
///
/// Students see newly published assignments & quizzes immediately with no lag.
/// Faculty are scoped strictly to their assigned courses/classes; HOD & Admin
/// can publish across any course/class.
class AssignmentsScreen extends StatefulWidget {
  final bool canManage;
  final String userRole;
  final String? userEmail;

  const AssignmentsScreen({
    super.key,
    this.canManage = false,
    this.userRole = 'student',
    this.userEmail,
  });

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  final CampusLiveStore _store = CampusLiveStore.instance;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreUpdate);
    _store.ensureStarted();
  }

  void _onStoreUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreUpdate);
    super.dispose();
  }

  Future<void> _openPublishSheet() async {
    String kind = 'assignment'; // assignment | quiz
    final assigned = CampusDirectoryStore.instance.assignmentsFor(
      role: widget.userRole,
      email: widget.userEmail,
    );
    String selectedCourseCode =
        assigned.isNotEmpty ? assigned.first.courseCode : 'CS501';
    final courseCtrl = TextEditingController(text: selectedCourseCode);
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final scoreCtrl = TextEditingController(text: '20');
    final questionsCtrl = TextEditingController(text: '10');
    final timeCtrl = TextEditingController(text: '15');
    DateTime dueAt = DateTime.now().add(const Duration(days: 3));

    final submit = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  kind == 'quiz' ? 'Publish quiz' : 'Publish assignment',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'assignment',
                      label: Text('Assignment'),
                      icon: Icon(Icons.assignment_outlined, size: 16),
                    ),
                    ButtonSegment(
                      value: 'quiz',
                      label: Text('Quiz'),
                      icon: Icon(Icons.quiz_outlined, size: 16),
                    ),
                  ],
                  selected: {kind},
                  onSelectionChanged: (s) => setModal(() => kind = s.first),
                ),
                const SizedBox(height: 12),
                if (assigned.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: selectedCourseCode,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: widget.userRole == 'faculty'
                          ? 'Assigned Class & Course'
                          : 'Class & Course',
                    ),
                    items: [
                      for (final a in assigned)
                        DropdownMenuItem(
                          value: a.courseCode,
                          child: Text(
                            '${a.courseCode} · ${a.classCode} (${a.courseName})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setModal(() {
                          selectedCourseCode = v;
                          courseCtrl.text = v;
                        });
                      }
                    },
                  )
                else
                  TextField(
                    controller: courseCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Course code',
                      hintText: 'CS501',
                    ),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: kind == 'quiz' ? 'Quiz title' : 'Title',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Instructions / topics',
                  ),
                ),
                const SizedBox(height: 10),
                if (kind == 'quiz')
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: questionsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Questions',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: timeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Minutes',
                          ),
                        ),
                      ),
                    ],
                  ),
                if (kind == 'quiz') const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: scoreCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Max score',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: dueAt,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 180),
                            ),
                          );
                          if (picked != null) {
                            setModal(() => dueAt = picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_today_outlined, size: 15),
                        label: Text(
                          '${dueAt.day}/${dueAt.month}',
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CollegeOneLineButton(
                  label: kind == 'quiz'
                      ? 'Publish quiz live'
                      : 'Publish assignment live',
                  onPressed: () => Navigator.pop(context, true),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final title = titleCtrl.text.trim();
    final desc = descCtrl.text.trim();
    final courseCode = courseCtrl.text.trim().isEmpty
        ? 'GEN'
        : courseCtrl.text.trim();
    final maxScore = double.tryParse(scoreCtrl.text.trim()) ?? 20;
    final questions = int.tryParse(questionsCtrl.text.trim()) ?? 10;
    final minutes = int.tryParse(timeCtrl.text.trim()) ?? 15;

    courseCtrl.dispose();
    titleCtrl.dispose();
    descCtrl.dispose();
    scoreCtrl.dispose();
    questionsCtrl.dispose();
    timeCtrl.dispose();

    if (submit != true || title.isEmpty || !mounted) return;

    bool synced;
    if (kind == 'quiz') {
      synced = await _store.publishQuiz(
        courseCode: courseCode,
        title: title,
        description: desc,
        questionCount: questions,
        timeLimitMinutes: minutes,
        maxScore: maxScore,
        dueAt: dueAt,
      );
    } else {
      synced = await _store.publishAssignment(
        courseCode: courseCode,
        title: title,
        description: desc,
        maxScore: maxScore,
        dueAt: dueAt,
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced
              ? 'Published "$title" live to all students.'
              : 'Published "$title" immediately in preview mode.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    final assignments = _filter == 'all'
        ? _store.assignments
        : _store.assignments.where((i) => i.status == _filter).toList();
    final quizzes = _store.quizzes;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Assignments & Quizzes'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Assignments (${_store.assignments.length})'),
              Tab(text: 'Quizzes (${quizzes.length})'),
            ],
          ),
        ),
        floatingActionButton: widget.canManage
            ? FloatingActionButton.extended(
                onPressed: _openPublishSheet,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Publish'),
              )
            : null,
        body: TabBarView(
          children: [
            RefreshIndicator(
              onRefresh: _store.refreshAssignments,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in ['all', 'pending', 'submitted', 'graded'])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(f[0].toUpperCase() + f.substring(1)),
                              selected: _filter == f,
                              onSelected: (_) => setState(() => _filter = f),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_store.usingSampleData) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Live sync active. Connect Supabase to broadcast across devices.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (assignments.isEmpty)
                    const CollegeModuleCard(
                      icon: Icons.task_alt_rounded,
                      title: 'Nothing in this filter',
                      preview: 'All caught up for now.',
                    )
                  else
                    for (final item in assignments) ...[
                      CollegeModuleCard(
                        icon: Icons.assignment_outlined,
                        title: item.title,
                        preview:
                            '${item.courseCode} · ${item.dueLabel}'
                            '${item.description.isNotEmpty ? '\n${item.description}' : ''}',
                        trailingBadge: CollegeStatusPill(
                          label: item.status[0].toUpperCase() +
                              item.status.substring(1),
                          fg: switch (item.status) {
                            'graded' => c.successFg,
                            'submitted' => c.infoFg,
                            _ => c.warningFg,
                          },
                          bg: switch (item.status) {
                            'graded' => c.successBg,
                            'submitted' => c.infoBg,
                            _ => c.warningBg,
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
            RefreshIndicator(
              onRefresh: _store.refreshQuizzes,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  if (quizzes.isEmpty)
                    const CollegeModuleCard(
                      icon: Icons.quiz_outlined,
                      title: 'No quizzes posted yet',
                      preview: 'Published quizzes appear here instantaneously.',
                    )
                  else
                    for (final q in quizzes) ...[
                      CollegeModuleCard(
                        icon: Icons.quiz_outlined,
                        title: q.title,
                        preview:
                            '${q.courseCode} · ${q.questionCount} Qs · '
                            '${q.timeLimitMinutes} min · ${q.dueLabel}'
                            '${q.description.isNotEmpty ? '\n${q.description}' : ''}',
                        trailingBadge: CollegeStatusPill(
                          label: '${q.maxScore.toStringAsFixed(0)} pts',
                          fg: c.infoFg,
                          bg: c.infoBg,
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
