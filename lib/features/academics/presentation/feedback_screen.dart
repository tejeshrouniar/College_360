import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';

/// iCloudEMS-style Course & Faculty Evaluation / Feedback screen.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final List<Map<String, dynamic>> _courses = [
    {
      'code': 'CS501',
      'name': 'Operating Systems',
      'faculty': 'Dr. A. Rao',
      'rating': 0,
      'submitted': false,
    },
    {
      'code': 'CS502',
      'name': 'Software Engineering',
      'faculty': 'Prof. Meera Nair',
      'rating': 0,
      'submitted': false,
    },
    {
      'code': 'CS503',
      'name': 'Database Management',
      'faculty': 'Dr. K. Sharma',
      'rating': 0,
      'submitted': false,
    },
  ];

  void _openEvaluation(int index) {
    final item = _courses[index];
    int rating = (item['rating'] as int) == 0 ? 4 : item['rating'] as int;
    final commentCtrl = TextEditingController();

    showModalBottomSheet<void>(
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${item['code']} · ${item['name']}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 2),
              Text(
                'Instructor: ${item['faculty']}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Text(
                'Overall teaching clarity',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    onPressed: () => setModal(() => rating = star),
                    icon: Icon(
                      star <= rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 32,
                      color: star <= rating
                          ? AppTheme.accentGold
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Anonymous comments (optional)',
                  hintText: 'Share what helped or what can improve',
                ),
              ),
              const SizedBox(height: 16),
              CollegeOneLineButton(
                label: 'Submit feedback',
                onPressed: () {
                  setState(() {
                    _courses[index]['rating'] = rating;
                    _courses[index]['submitted'] = true;
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Feedback recorded for ${item['code']}.',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(commentCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final c = CollegeColors.of(context);
    final pendingCount =
        _courses.where((e) => e['submitted'] != true).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Faculty Feedback')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          CollegeHeroCard(
            eyebrow: 'SEMESTER EVALUATION',
            title: pendingCount == 0
                ? 'All evaluations submitted'
                : '$pendingCount pending evaluation${pendingCount == 1 ? '' : 's'}',
            subtitle:
                'Responses are anonymous and help departments improve course delivery.',
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _courses.length; i++) ...[
            Builder(
              builder: (context) {
                final item = _courses[i];
                final done = item['submitted'] == true;
                return CollegeModuleCard(
                  icon: done
                      ? Icons.check_circle_outline_rounded
                      : Icons.rate_review_outlined,
                  title: '${item['code']} · ${item['name']}',
                  preview: item['faculty'] as String,
                  iconColor: done ? c.successFg : null,
                  iconBg: done ? c.successBg : null,
                  trailingBadge: CollegeStatusPill(
                    label: done ? 'Done' : 'Pending',
                    fg: done ? c.successFg : c.warningFg,
                    bg: done ? c.successBg : c.warningBg,
                  ),
                  onTap: () => _openEvaluation(i),
                );
              },
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
