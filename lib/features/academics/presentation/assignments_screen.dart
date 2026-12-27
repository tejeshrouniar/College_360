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
/// Faculty are scoped strictly to their assigned courses/classes; Admin cannot
/// create quizzes or assignments.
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
      final score = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _GradeAssignmentSheet(
          item: item,
          requiredFormat: reqFmt,
          submissionText: _studentSubmissions[item.id],
          initialScore: _grades[item.id] ?? '18',
        ),
      );
      if (score != null && mounted) {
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

    final submission = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SubmitAssignmentSheet(
        item: item,
        requiredFormat: reqFmt,
      ),
    );
    if (submission != null && submission.isNotEmpty && mounted) {
      setState(() => _studentSubmissions[item.id] = submission);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submitted "${item.title}" ($reqFmt).')),
      );
    }
  }

  Future<void> _openPublishSheet() async {
    final assigned = CampusDirectoryStore.instance.assignmentsFor(
      role: widget.userRole,
      email: widget.userEmail,
    );
    final result = await showModalBottomSheet<_PublishPayload>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PublishAssignmentOrQuizSheet(
        assigned: assigned,
        isFaculty: widget.userRole == 'faculty',
      ),
    );
    if (result == null || !mounted) return;

    if (result.kind == 'quiz') {
      _store.publishQuiz(
        courseCode: result.courseCode,
        title: result.title,
        description: result.description,
        questionCount: result.questions,
        timeLimitMinutes: result.minutes,
        maxScore: result.maxScore,
        dueAt: result.dueAt,
      );
    } else {
      _store.publishAssignment(
        courseCode: result.courseCode,
        title: result.title,
        description:
            '${result.description} [Format: ${result.requiredFormat.toUpperCase()}]'
                .trim(),
        maxScore: result.maxScore,
        dueAt: result.dueAt,
      );
      final latest = _store.assignments.firstOrNull;
      if (latest != null) {
        _requiredFormat[latest.id] = result.requiredFormat;
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Published "${result.title}" live.'),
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
                      'Showing sample tasks for now — pull down to refresh.',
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

class _PublishPayload {
  final String kind;
  final String courseCode;
  final String title;
  final String description;
  final String requiredFormat;
  final double maxScore;
  final int questions;
  final int minutes;
  final DateTime dueAt;

  const _PublishPayload({
    required this.kind,
    required this.courseCode,
    required this.title,
    required this.description,
    required this.requiredFormat,
    required this.maxScore,
    required this.questions,
    required this.minutes,
    required this.dueAt,
  });
}

/// Proper StatefulWidget bottom sheet so TextEditingControllers are disposed
/// ONLY after the modal close animation finishes (fixes blank error screen crash
/// and eliminates jank/lag).
class _PublishAssignmentOrQuizSheet extends StatefulWidget {
  final List<FacultyAssignmentItem> assigned;
  final bool isFaculty;

  const _PublishAssignmentOrQuizSheet({
    required this.assigned,
    required this.isFaculty,
  });

  @override
  State<_PublishAssignmentOrQuizSheet> createState() =>
      _PublishAssignmentOrQuizSheetState();
}

class _PublishAssignmentOrQuizSheetState
    extends State<_PublishAssignmentOrQuizSheet> {
  String _kind = 'assignment';
  String _requiredFormat = 'pdf';
  late String _selectedCourseCode;
  late final TextEditingController _courseCtrl;
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _scoreCtrl = TextEditingController(text: '20');
  final _questionsCtrl = TextEditingController(text: '10');
  final _timeCtrl = TextEditingController(text: '15');
  DateTime _dueAt = DateTime.now().add(const Duration(days: 3));

  @override
  void initState() {
    super.initState();
    _selectedCourseCode =
        widget.assigned.isNotEmpty ? widget.assigned.first.courseCode : 'CS501';
    _courseCtrl = TextEditingController(text: _selectedCourseCode);
  }

  @override
  void dispose() {
    _courseCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _scoreCtrl.dispose();
    _questionsCtrl.dispose();
    _timeCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      Navigator.pop(context);
      return;
    }
    Navigator.pop(
      context,
      _PublishPayload(
        kind: _kind,
        courseCode: _courseCtrl.text.trim().isEmpty
            ? 'GEN'
            : _courseCtrl.text.trim(),
        title: title,
        description: _descCtrl.text.trim(),
        requiredFormat: _requiredFormat,
        maxScore: double.tryParse(_scoreCtrl.text.trim()) ?? 20,
        questions: int.tryParse(_questionsCtrl.text.trim()) ?? 10,
        minutes: int.tryParse(_timeCtrl.text.trim()) ?? 15,
        dueAt: _dueAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _kind == 'quiz' ? 'Publish quiz' : 'Publish assignment',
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
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
            const SizedBox(height: 12),
            if (widget.assigned.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _selectedCourseCode,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: widget.isFaculty
                      ? 'Assigned Class & Course'
                      : 'Class & Course',
                ),
                items: [
                  for (final a in widget.assigned)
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
                    setState(() {
                      _selectedCourseCode = v;
                      _courseCtrl.text = v;
                    });
                  }
                },
              )
            else
              TextField(
                controller: _courseCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Course code',
                  hintText: 'CS501',
                ),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: _kind == 'quiz' ? 'Quiz title' : 'Title',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Instructions / topics',
              ),
            ),
            const SizedBox(height: 10),
            if (_kind == 'assignment') ...[
              DropdownButtonFormField<String>(
                initialValue: _requiredFormat,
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
                    setState(() => _requiredFormat = v ?? _requiredFormat),
              ),
              const SizedBox(height: 10),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Questions'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _timeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Minutes'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _scoreCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max score'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dueAt,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 180)),
                      );
                      if (picked != null && mounted) {
                        setState(() => _dueAt = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 15),
                    label: Text('${_dueAt.day}/${_dueAt.month}', maxLines: 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CollegeOneLineButton(
              label: _kind == 'quiz'
                  ? 'Publish quiz live'
                  : 'Publish assignment live',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _GradeAssignmentSheet extends StatefulWidget {
  final LiveAssignment item;
  final String requiredFormat;
  final String? submissionText;
  final String initialScore;

  const _GradeAssignmentSheet({
    required this.item,
    required this.requiredFormat,
    this.submissionText,
    required this.initialScore,
  });

  @override
  State<_GradeAssignmentSheet> createState() => _GradeAssignmentSheetState();
}

class _GradeAssignmentSheetState extends State<_GradeAssignmentSheet> {
  late final TextEditingController _scoreCtrl;
  final _feedbackCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scoreCtrl = TextEditingController(text: widget.initialScore);
  }

  @override
  void dispose() {
    _scoreCtrl.dispose();
    _feedbackCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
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
            'Review & Grade: ${widget.item.title}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Required format: ${widget.requiredFormat.toUpperCase()} · Max ${widget.item.maxScore.toStringAsFixed(0)} pts\n'
            '${widget.submissionText ?? 'Submission: Aarav Sharma (CS2024001) — uploaded'}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _scoreCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Score (out of ${widget.item.maxScore.toStringAsFixed(0)})',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _feedbackCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Feedback for student',
            ),
          ),
          const SizedBox(height: 14),
          CollegeOneLineButton(
            label: 'Save Grade',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.pop(context, _scoreCtrl.text.trim()),
          ),
        ],
      ),
    );
  }
}

class _SubmitAssignmentSheet extends StatefulWidget {
  final LiveAssignment item;
  final String requiredFormat;

  const _SubmitAssignmentSheet({
    required this.item,
    required this.requiredFormat,
  });

  @override
  State<_SubmitAssignmentSheet> createState() => _SubmitAssignmentSheetState();
}

class _SubmitAssignmentSheetState extends State<_SubmitAssignmentSheet> {
  final _textCtrl = TextEditingController();

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.requiredFormat;
    return Padding(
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
            'Submit: ${widget.item.title}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Teacher requires: ${req.toUpperCase()}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textCtrl,
            maxLines: req == 'written' ? 4 : 2,
            decoration: InputDecoration(
              labelText: req == 'written'
                  ? 'Write your answer'
                  : 'File name / link (e.g. report.$req)',
            ),
          ),
          const SizedBox(height: 14),
          CollegeOneLineButton(
            label: 'Submit ${req.toUpperCase()}',
            icon: Icons.upload_file_outlined,
            onPressed: () => Navigator.pop(context, _textCtrl.text.trim()),
          ),
        ],
      ),
    );
  }
}
