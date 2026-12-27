import 'package:flutter/material.dart';

import '../../../core/data/campus_live_store.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// A single question in a Google-Form-style quiz.
class QuizQuestionDraft {
  String questionText;
  String questionType; // mcq | true_false | short_answer
  List<String> options;
  String correctAnswer;
  double points;

  QuizQuestionDraft({
    required this.questionText,
    this.questionType = 'mcq',
    List<String>? options,
    this.correctAnswer = '',
    this.points = 1,
  }) : options = options ?? ['Option A', 'Option B', 'Option C', 'Option D'];
}

/// Shared in-session question bank so newly built quizzes are immediately
/// playable by Students in the same session (and persisted when live).
abstract final class QuizBank {
  static final Map<String, List<QuizQuestionDraft>> questionsByQuizId = {
    'sample-q1': [
      QuizQuestionDraft(
        questionText: 'Which data structure stores a process state in the OS?',
        questionType: 'mcq',
        options: ['PCB', 'Stack', 'Queue', 'Heap'],
        correctAnswer: 'PCB',
        points: 2,
      ),
      QuizQuestionDraft(
        questionText: 'Threads inside the same process share memory space.',
        questionType: 'true_false',
        options: ['True', 'False'],
        correctAnswer: 'True',
        points: 2,
      ),
      QuizQuestionDraft(
        questionText: 'Name one preemptive CPU scheduling algorithm.',
        questionType: 'short_answer',
        options: const [],
        correctAnswer: '',
        points: 2,
      ),
    ],
  };
}

/// Google-Form-style Quiz Builder for Faculty ONLY.
class QuizBuilderScreen extends StatefulWidget {
  final List<String> allowedCourses;

  const QuizBuilderScreen({
    super.key,
    this.allowedCourses = const ['CS501', 'CS503'],
  });

  @override
  State<QuizBuilderScreen> createState() => _QuizBuilderScreenState();
}

class _QuizBuilderScreenState extends State<QuizBuilderScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _minutesCtrl = TextEditingController(text: '15');
  late String _courseCode;
  final List<QuizQuestionDraft> _questions = [
    QuizQuestionDraft(
      questionText: '',
      questionType: 'mcq',
      options: ['', '', '', ''],
      points: 2,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _courseCode = widget.allowedCourses.isNotEmpty
        ? widget.allowedCourses.first
        : 'CS501';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _minutesCtrl.dispose();
    super.dispose();
  }

  void _addQuestion(String type) {
    setState(() {
      _questions.add(
        QuizQuestionDraft(
          questionText: '',
          questionType: type,
          options: type == 'mcq'
              ? ['', '', '', '']
              : (type == 'true_false' ? ['True', 'False'] : const []),
          correctAnswer: type == 'true_false' ? 'True' : '',
          points: 2,
        ),
      );
    });
  }

  Future<void> _publish() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a quiz title first.')),
      );
      return;
    }
    final validQs =
        _questions.where((q) => q.questionText.trim().isNotEmpty).toList();
    if (validQs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one question.')),
      );
      return;
    }

    final totalScore = validQs.fold<double>(0, (s, q) => s + q.points);
    final minutes = int.tryParse(_minutesCtrl.text.trim()) ?? 15;
    await CampusLiveStore.instance.publishQuiz(
      courseCode: _courseCode,
      title: title,
      description: _descCtrl.text.trim(),
      questionCount: validQs.length,
      timeLimitMinutes: minutes,
      maxScore: totalScore,
      dueAt: DateTime.now().add(const Duration(days: 3)),
    );

    final created = CampusLiveStore.instance.quizzes.firstOrNull;
    if (created != null) {
      QuizBank.questionsByQuizId[created.id] = validQs;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Quiz "$title" published with ${validQs.length} questions.'),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Create Quiz (Form)')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _courseCode,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Assigned Course'),
            items: [
              for (final code in widget.allowedCourses)
                DropdownMenuItem(value: code, child: Text(code)),
            ],
            onChanged: (v) => setState(() => _courseCode = v ?? _courseCode),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Quiz title'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Instructions (optional)',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _minutesCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Minutes'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < _questions.length; i++) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Question ${i + 1} · ${_questions[i].questionType.replaceAll('_', ' ').toUpperCase()}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_questions.length > 1)
                        IconButton(
                          tooltip: 'Remove question',
                          onPressed: () =>
                              setState(() => _questions.removeAt(i)),
                          icon: const Icon(Icons.delete_outline, size: 18),
                        ),
                    ],
                  ),
                  TextFormField(
                    initialValue: _questions[i].questionText,
                    decoration: const InputDecoration(
                      labelText: 'Question prompt',
                    ),
                    onChanged: (v) => _questions[i].questionText = v,
                  ),
                  if (_questions[i].questionType == 'mcq') ...[
                    const SizedBox(height: 8),
                    for (var j = 0; j < _questions[i].options.length; j++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: TextFormField(
                          initialValue: _questions[i].options[j],
                          decoration: InputDecoration(
                            labelText: 'Option ${j + 1}',
                          ),
                          onChanged: (v) => _questions[i].options[j] = v,
                        ),
                      ),
                    TextFormField(
                      initialValue: _questions[i].correctAnswer,
                      decoration: const InputDecoration(
                        labelText: 'Correct answer (exact option text)',
                      ),
                      onChanged: (v) => _questions[i].correctAnswer = v,
                    ),
                  ] else if (_questions[i].questionType == 'true_false') ...[
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'True', label: Text('True')),
                        ButtonSegment(value: 'False', label: Text('False')),
                      ],
                      selected: {
                        _questions[i].correctAnswer.isEmpty
                            ? 'True'
                            : _questions[i].correctAnswer,
                      },
                      onSelectionChanged: (s) =>
                          setState(() => _questions[i].correctAnswer = s.first),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _addQuestion('mcq'),
                icon: const Icon(Icons.radio_button_checked, size: 16),
                label: const Text('+ MCQ'),
              ),
              OutlinedButton.icon(
                onPressed: () => _addQuestion('true_false'),
                icon: const Icon(Icons.toggle_on_outlined, size: 16),
                label: const Text('+ True/False'),
              ),
              OutlinedButton.icon(
                onPressed: () => _addQuestion('short_answer'),
                icon: const Icon(Icons.short_text_rounded, size: 16),
                label: const Text('+ Short Answer'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          CollegeOneLineButton(
            label: 'Publish Quiz (${_questions.length} Qs)',
            icon: Icons.send_rounded,
            onPressed: _publish,
          ),
        ],
      ),
    );
  }
}

/// Interactive Google-Form-style Quiz Taker for Students.
class QuizTakeScreen extends StatefulWidget {
  final LiveQuiz quiz;

  const QuizTakeScreen({super.key, required this.quiz});

  @override
  State<QuizTakeScreen> createState() => _QuizTakeScreenState();
}

class _QuizTakeScreenState extends State<QuizTakeScreen> {
  late final List<QuizQuestionDraft> _questions;
  final Map<int, String> _answers = {};
  bool _submitted = false;
  double _autoScore = 0;
  double _maxAutoScore = 0;

  @override
  void initState() {
    super.initState();
    _questions = QuizBank.questionsByQuizId[widget.quiz.id] ??
        [
          QuizQuestionDraft(
            questionText: 'Key concept check for ${widget.quiz.title}',
            questionType: 'short_answer',
            options: const [],
            points: widget.quiz.maxScore,
          ),
        ];
  }

  void _submitQuiz() {
    double score = 0;
    double maxAuto = 0;
    for (var i = 0; i < _questions.length; i++) {
      final q = _questions[i];
      if (q.questionType != 'short_answer' && q.correctAnswer.isNotEmpty) {
        maxAuto += q.points;
        if ((_answers[i] ?? '').trim().toLowerCase() ==
            q.correctAnswer.trim().toLowerCase()) {
          score += q.points;
        }
      }
    }
    setState(() {
      _autoScore = score;
      _maxAutoScore = maxAuto;
      _submitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.quiz.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          CollegeHeroCard(
            eyebrow: '${widget.quiz.courseCode} · ${widget.quiz.timeLimitMinutes} MIN',
            title: _submitted ? 'Response Submitted' : widget.quiz.title,
            subtitle: _submitted
                ? (_maxAutoScore > 0
                    ? 'Your score: ${_autoScore.toStringAsFixed(0)} / ${_maxAutoScore.toStringAsFixed(0)} (written answers will be checked by your teacher)'
                    : 'Submitted! Your teacher will review your answers.')
                : widget.quiz.description,
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _questions.length; i++) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Q${i + 1}. ${_questions[i].questionText}',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_questions[i].questionType == 'short_answer')
                    TextField(
                      enabled: !_submitted,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Write your answer here...',
                      ),
                      onChanged: (v) => _answers[i] = v,
                    )
                  else
                    RadioGroup<String>(
                      groupValue: _answers[i],
                      onChanged: (v) {
                        if (!_submitted) {
                          setState(() => _answers[i] = v ?? '');
                        }
                      },
                      child: Column(
                        children: [
                          for (final opt in _questions[i].options)
                            RadioListTile<String>(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(opt),
                              value: opt,
                              enabled: !_submitted,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (!_submitted)
            CollegeOneLineButton(
              label: 'Submit Quiz Response',
              icon: Icons.check_circle_outline_rounded,
              onPressed: _submitQuiz,
            )
          else
            CollegeOneLineButton(
              label: 'Back to Quizzes',
              outlined: true,
              onPressed: () => Navigator.pop(context),
            ),
        ],
      ),
    );
  }
}
