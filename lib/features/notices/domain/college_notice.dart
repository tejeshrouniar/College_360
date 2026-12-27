/// College circular/notice model for the Notices module.
class CollegeNotice {
  final String id;
  final String title;
  final String body;
  final String category;
  final bool isPinned;
  final DateTime publishedAt;

  const CollegeNotice({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    this.isPinned = false,
    required this.publishedAt,
  });

  String get formattedDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final m = months[(publishedAt.month - 1).clamp(0, 11)];
    return '${publishedAt.day} $m ${publishedAt.year}';
  }

  factory CollegeNotice.fromSupabase(Map<String, dynamic> map) {
    final parsed = DateTime.tryParse((map['published_at'] ?? '').toString());
    return CollegeNotice(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? 'Notice').toString(),
      body: (map['body'] ?? '').toString(),
      category: (map['category'] ?? 'general').toString(),
      isPinned: (map['is_pinned'] as bool?) ?? false,
      publishedAt: parsed ?? DateTime.now(),
    );
  }
}

abstract final class NoticeSamples {
  static final List<CollegeNotice> fallback = [
    CollegeNotice(
      id: 'n1',
      title: 'Mid-Semester Exam Schedule Released',
      body:
          'Mid-semester examinations begin on 18 January 2027. Students must carry their Digital ID or physical ID card to the examination hall at least 15 minutes before start time.',
      category: 'exam',
      isPinned: true,
      publishedAt: DateTime(2026, 12, 26),
    ),
    CollegeNotice(
      id: 'n2',
      title: 'Minimum 75% Attendance Reminder',
      body:
          'All students are advised to review their course-wise attendance before the end of the term. Any shortage due to medical grounds must be submitted to the HOD office within 5 working days.',
      category: 'academic',
      publishedAt: DateTime(2026, 12, 24),
    ),
    CollegeNotice(
      id: 'n3',
      title: 'Winter Library Extended Hours',
      body:
          'The Central Library will remain open until 10:00 PM on weekdays during exam preparation weeks.',
      category: 'general',
      publishedAt: DateTime(2026, 12, 20),
    ),
  ];
}
