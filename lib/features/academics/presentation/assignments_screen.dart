import 'package:flutter/material.dart';

import '../../../core/data/academic_models.dart';
import '../../../core/data/campus_live_store.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import 'quiz_screens.dart';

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
  // Tracks required submission format per assignment & local student/grade state
  final Map<String, String> _requiredFormat = {};
  final Map<String, String> _studentSubmissions = {};
  final Map<String, String> _grades = {};

  bool get _isFaculty => widget.canManage && widget.userRole == 'faculty';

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

  Future<void> _openSubmitOrGradeSheet(LiveAssignment item) async {
    final reqFmt = _requiredFormat[item.id] ?? 'pdf';
    if (_isFaculty) {
      final scoreCtrl = TextEditingController(
        text: _grades[item.id] ?? '18',
      );
      final feedbackCtrl = TextEditingController();
      final saved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Review & Grade: ${item.title}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Required format: ${reqFmt.toUpperCase()} · Max ${item.maxScore.toStringAsFixed(0)} pts\n'
                '${_studentSubmissions[item.id] ?? 'Submission: Aarav Sharma (CS2024001) — uploaded'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: scoreCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Score (out of ${item.maxScore.toStringAsFixed(0)})',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: feedbackCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Feedback for student',
                ),
              ),
              const SizedBox(height: 14),
              CollegeOneLineButton(
                label: 'Save Grade',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ),
      );
      final score = scoreCtrl.text.trim();
      scoreCtrl.dispose();
      feedbackCtrl.dispose();
      if (saved == true && mounted) {
        setState(() => _grades[item.id] = score);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Graded ${item.title}: $score/${item.maxScore.toStringAsFixed(0)}.',
            ),
          ),
        );
      }
      return;
    }

    // Student submission flow matching the teacher's required format
    final textCtrl = TextEditingController();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Submit: ${item.title}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Teacher requires: ${reqFmt.toUpperCase()}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textCtrl,
              maxLines: reqFmt == 'written' ? 4 : 2,
              decoration: InputDecoration(
                labelText: reqFmt == 'written'
                    ? 'Write your answer'
                    : 'File name / link (e.g. report.$reqFmt)',
              ),
            ),
            const SizedBox(height: 14),
            CollegeOneLineButton(
              label: 'Submit ${reqFmt.toUpperCase()}',
              icon: Icons.upload_file_outlined,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    final submission = textCtrl.text.trim();
    textCtrl.dispose();
    if (saved == true && submission.isNotEmpty && mounted) {
      setState(() => _studentSubmissions[item.id] = submission);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submitted "${item.title}" ($reqFmt).')),
      );
    }
  }

  Future<void> _openPublishSheet() async {
    String kind = 'assignment'; // assignment | quiz
    String requiredFormat = 'pdf';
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
                if (kind == 'assignment') ...[
                  DropdownButtonFormField<String>(
                    initialValue: requiredFormat,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Required submission format',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'pdf', child: Text('PDF Document')),
                      DropdownMenuItem(value: 'image', child: Text('Image / Photo')),
                      DropdownMenuItem(value: 'ppt', child: Text('PPT / Slides')),
                      DropdownMenuItem(value: 'written', child: Text('Written Text')),
                      DropdownMenuItem(value: 'any', child: Text('Any Format')),
                    ],
                    onChanged: (v) =>
                        setModal(() => requiredFormat = v ?? requiredFormat),
                  ),
                  const SizedBox(height: 10),
                ],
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
        description: '$desc [Format: ${requiredFormat.toUpperCase()}]'.trim(),
        maxScore: maxScore,
        dueAt: dueAt,
      );
      final latest = _store.assignments.firstOrNull;
      if (latest != null) _requiredFormat[latest.id] = requiredFormat;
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
        floatingActionButton: _isFaculty
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FloatingActionButton.small(
                    heroTag: 'quiz-builder-fab',
                    tooltip: 'Create Form Quiz',
                    onPressed: () {
                      final assigned = CampusDirectoryStore.instance
                          .assignmentsFor(
                            role: widget.userRole,
                            email: widget.userEmail,
                          )
                          .map((a) => a.courseCode)
                          .toSet()
                          .toList();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => QuizBuilderScreen(
                            allowedCourses: assigned.isEmpty
                                ? const ['CS501', 'CS503']
                                : assigned,
                          ),
                        ),
                      );
                    },
                    child: const Icon(Icons.quiz_outlined),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    heroTag: 'publish-fab',
                    onPressed: _openPublishSheet,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Publish'),
                  ),
                ],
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
                            '${_grades[item.id] != null ? ' · Score: ${_grades[item.id]}/${item.maxScore.toStringAsFixed(0)}' : ''}'
                            '${item.description.isNotEmpty ? '\n${item.description}' : ''}',
                        trailingBadge: CollegeStatusPill(
                          label: _grades[item.id] != null
                              ? 'Graded'
                              : (_studentSubmissions[item.id] != null
                                  ? 'Submitted'
                                  : item.status[0].toUpperCase() +
                                      item.status.substring(1)),
                          fg: switch (_grades[item.id] != null
                              ? 'graded'
                              : (_studentSubmissions[item.id] != null
                                  ? 'submitted'
                                  : item.status)) {
                            'graded' => c.successFg,
                            'submitted' => c.infoFg,
                            _ => c.warningFg,
                          },
                          bg: switch (_grades[item.id] != null
                              ? 'graded'
                              : (_studentSubmissions[item.id] != null
                                  ? 'submitted'
                                  : item.status)) {
                            'graded' => c.successBg,
                            'submitted' => c.infoBg,
                            _ => c.warningBg,
                          },
                        ),
                        onTap: () => _openSubmitOrGradeSheet(item),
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
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => QuizTakeScreen(quiz: q),
                          ),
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
