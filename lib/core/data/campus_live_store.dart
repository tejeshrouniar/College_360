import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/notices/domain/college_notice.dart';
import '../supabase/supabase_service.dart';

/// Shared live assignment model synced via Supabase Realtime + optimistic updates.
class LiveAssignment {
  final String id;
  final String courseCode;
  final String title;
  final String description;
  final DateTime dueAt;
  final double maxScore;
  final String status; // pending | submitted | graded

  const LiveAssignment({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.description,
    required this.dueAt,
    this.maxScore = 20,
    this.status = 'pending',
  });

  String get dueLabel {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return 'Due ${dueAt.day.toString().padLeft(2, '0')} '
        '${months[dueAt.month - 1]} ${dueAt.year}';
  }

  factory LiveAssignment.fromSupabase(Map<String, dynamic> map) {
    final course = map['courses'] as Map<String, dynamic>?;
    return LiveAssignment(
      id: map['id'].toString(),
      courseCode: (course?['code'] as String?) ?? 'COURSE',
      title: (map['title'] as String?) ?? 'Assignment',
      description: (map['description'] as String?) ?? '',
      dueAt: DateTime.tryParse((map['due_at'] as String?) ?? '') ??
          DateTime.now().add(const Duration(days: 3)),
      maxScore: (map['max_score'] as num?)?.toDouble() ?? 20,
    );
  }
}

/// Shared live quiz model synced via Supabase Realtime + optimistic updates.
class LiveQuiz {
  final String id;
  final String courseCode;
  final String title;
  final String description;
  final int questionCount;
  final int timeLimitMinutes;
  final double maxScore;
  final DateTime dueAt;

  const LiveQuiz({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.description,
    this.questionCount = 10,
    this.timeLimitMinutes = 20,
    this.maxScore = 20,
    required this.dueAt,
  });

  String get dueLabel {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return 'Due ${dueAt.day.toString().padLeft(2, '0')} '
        '${months[dueAt.month - 1]} ${dueAt.year}';
  }

  factory LiveQuiz.fromSupabase(Map<String, dynamic> map) {
    return LiveQuiz(
      id: map['id'].toString(),
      courseCode: (map['course_code'] as String?) ?? 'GEN',
      title: (map['title'] as String?) ?? 'Quiz',
      description: (map['description'] as String?) ?? '',
      questionCount: (map['question_count'] as num?)?.toInt() ?? 10,
      timeLimitMinutes: (map['time_limit_minutes'] as num?)?.toInt() ?? 20,
      maxScore: (map['max_score'] as num?)?.toDouble() ?? 20,
      dueAt: DateTime.tryParse((map['due_at'] as String?) ?? '') ??
          DateTime.now().add(const Duration(days: 2)),
    );
  }
}

/// Central real-time store connecting Faculty & Admin publishers directly to
/// Student screens with zero manual refresh or lag.
///
/// - When Supabase is connected: subscribes to Postgres Realtime changes on
///   `assignments`, `quizzes`, and `notices` so every insert/update/delete
///   propagates immediately to all active clients.
/// - When offline/previewing: updates propagate instantaneously across Student,
///   Faculty, and Admin views in the same app session.
class CampusLiveStore extends ChangeNotifier {
  CampusLiveStore._();

  static final CampusLiveStore instance = CampusLiveStore._();

  RealtimeChannel? _channel;
  bool _subscribed = false;
  bool _loadingRemote = false;
  bool _usingSampleData = true;

  List<LiveAssignment> _assignments = _seedAssignments;
  List<LiveQuiz> _quizzes = _seedQuizzes;
  List<CollegeNotice> _notices = List<CollegeNotice>.from(NoticeSamples.fallback);

  bool get usingSampleData => _usingSampleData;
  bool get isSubscribed => _subscribed;
  bool get isLoading => _loadingRemote;

  List<LiveAssignment> get assignments => List.unmodifiable(_assignments);
  List<LiveQuiz> get quizzes => List.unmodifiable(_quizzes);
  List<CollegeNotice> get notices => List.unmodifiable(_notices);

  static final List<LiveAssignment> _seedAssignments = [
    LiveAssignment(
      id: 'sample-a1',
      courseCode: 'CS501',
      title: 'CPU Scheduling Lab Report',
      description: 'Compare FCFS, SJF, and Round Robin turnaround times.',
      dueAt: DateTime(2026, 12, 30),
      status: 'pending',
    ),
    LiveAssignment(
      id: 'sample-a2',
      courseCode: 'CS503',
      title: 'ER Diagram & Normalization',
      description: 'Submit 3NF schema for the campus library database.',
      dueAt: DateTime(2027, 1, 3),
      status: 'submitted',
    ),
  ];

  static final List<LiveQuiz> _seedQuizzes = [
    LiveQuiz(
      id: 'sample-q1',
      courseCode: 'CS501',
      title: 'Quiz 1: Processes & Threads',
      description: 'Covers scheduling basics, PCB, and context switching.',
      questionCount: 10,
      timeLimitMinutes: 15,
      maxScore: 10,
      dueAt: DateTime(2026, 12, 29),
    ),
    LiveQuiz(
      id: 'sample-q2',
      courseCode: 'CS504',
      title: 'Quick Check: Time Complexity',
      description: 'Big-O analysis for sorting and recursion trees.',
      questionCount: 8,
      timeLimitMinutes: 12,
      maxScore: 16,
      dueAt: DateTime(2027, 1, 2),
    ),
  ];

  /// Starts Supabase Realtime subscriptions (idempotent) and loads fresh data.
  Future<void> ensureStarted() async {
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) {
      return;
    }

    if (!_subscribed) {
      _subscribed = true;
      _channel = client
          .channel('college360-live')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: CollegeTables.assignments,
            callback: (_) => refreshAssignments(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: CollegeTables.quizzes,
            callback: (_) => refreshQuizzes(),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: CollegeTables.notices,
            callback: (_) => refreshNotices(),
          )
          .subscribe();
    }

    await refreshAll();
  }

  Future<void> refreshAll() async {
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return;
    _loadingRemote = true;
    notifyListeners();
    await Future.wait([
      refreshAssignments(),
      refreshQuizzes(),
      refreshNotices(),
    ]);
    _loadingRemote = false;
    notifyListeners();
  }

  Future<void> refreshAssignments() async {
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return;
    try {
      final rows = await client
          .from(CollegeTables.assignments)
          .select('id, title, description, max_score, due_at, courses(code)')
          .order('created_at', ascending: false);
      final parsed = (rows as List<dynamic>)
          .map(
            (e) => LiveAssignment.fromSupabase(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
      if (parsed.isNotEmpty) {
        _assignments = parsed;
        _usingSampleData = false;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('refreshAssignments failed: $e');
    }
  }

  Future<void> refreshQuizzes() async {
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return;
    try {
      final rows = await client
          .from(CollegeTables.quizzes)
          .select(
            'id, course_code, title, description, question_count, time_limit_minutes, max_score, due_at',
          )
          .order('created_at', ascending: false);
      final parsed = (rows as List<dynamic>)
          .map(
            (e) => LiveQuiz.fromSupabase(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      if (parsed.isNotEmpty) {
        _quizzes = parsed;
        _usingSampleData = false;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('refreshQuizzes failed: $e');
    }
  }

  Future<void> refreshNotices() async {
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return;
    try {
      final rows = await client
          .from(CollegeTables.notices)
          .select('id, title, body, category, is_pinned, published_at')
          .order('is_pinned', ascending: false)
          .order('published_at', ascending: false);
      final parsed = (rows as List<dynamic>)
          .map(
            (e) => CollegeNotice.fromSupabase(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
      if (parsed.isNotEmpty) {
        _notices = parsed;
        _usingSampleData = false;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('refreshNotices failed: $e');
    }
  }

  /// Publishes a new assignment immediately (optimistic local + Supabase insert).
  Future<bool> publishAssignment({
    required String courseCode,
    required String title,
    required String description,
    required DateTime dueAt,
    double maxScore = 20,
    String? courseId,
  }) async {
    final local = LiveAssignment(
      id: 'local-a-${DateTime.now().millisecondsSinceEpoch}',
      courseCode: courseCode.trim().toUpperCase(),
      title: title.trim(),
      description: description.trim(),
      dueAt: dueAt,
      maxScore: maxScore,
    );
    _assignments = [local, ..._assignments];
    notifyListeners();

    final client = SupabaseService.client;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return false;

    try {
      String? resolvedCourseId = courseId;
      if (resolvedCourseId == null) {
        final courseRow = await client
            .from(CollegeTables.courses)
            .select('id')
            .eq('code', courseCode.trim().toUpperCase())
            .maybeSingle();
        resolvedCourseId = courseRow?['id'] as String?;
      }
      if (resolvedCourseId == null) {
        final anyCourse = await client
            .from(CollegeTables.courses)
            .select('id')
            .limit(1)
            .maybeSingle();
        resolvedCourseId = anyCourse?['id'] as String?;
      }
      if (resolvedCourseId != null) {
        await client.from(CollegeTables.assignments).insert({
          'course_id': resolvedCourseId,
          'title': title.trim(),
          'description': description.trim(),
          'max_score': maxScore,
          'due_at': dueAt.toIso8601String(),
          'created_by': uid,
        });
        await refreshAssignments();
        return true;
      }
    } catch (e) {
      debugPrint('publishAssignment remote failed: $e');
    }
    return false;
  }

  /// Publishes a new quiz immediately (optimistic local + Supabase insert).
  Future<bool> publishQuiz({
    required String courseCode,
    required String title,
    required String description,
    required int questionCount,
    required int timeLimitMinutes,
    required double maxScore,
    required DateTime dueAt,
  }) async {
    final local = LiveQuiz(
      id: 'local-q-${DateTime.now().millisecondsSinceEpoch}',
      courseCode: courseCode.trim().toUpperCase(),
      title: title.trim(),
      description: description.trim(),
      questionCount: questionCount,
      timeLimitMinutes: timeLimitMinutes,
      maxScore: maxScore,
      dueAt: dueAt,
    );
    _quizzes = [local, ..._quizzes];
    notifyListeners();

    final client = SupabaseService.client;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return false;

    try {
      await client.from(CollegeTables.quizzes).insert({
        'course_code': courseCode.trim().toUpperCase(),
        'title': title.trim(),
        'description': description.trim(),
        'question_count': questionCount,
        'time_limit_minutes': timeLimitMinutes,
        'max_score': maxScore,
        'due_at': dueAt.toIso8601String(),
        'is_published': true,
        'created_by': uid,
      });
      await refreshQuizzes();
      return true;
    } catch (e) {
      debugPrint('publishQuiz remote failed: $e');
      return false;
    }
  }

  /// Publishes a notice immediately (optimistic local + Supabase insert).
  Future<bool> publishNotice({
    required String title,
    required String body,
    required String category,
    bool isPinned = false,
  }) async {
    final local = CollegeNotice(
      id: 'local-n-${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      body: body.trim(),
      category: category,
      isPinned: isPinned,
      publishedAt: DateTime.now(),
    );
    _notices = [local, ..._notices];
    notifyListeners();

    final client = SupabaseService.client;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return false;

    try {
      await client.from(CollegeTables.notices).insert({
        'title': title.trim(),
        'body': body.trim(),
        'category': category,
        'is_pinned': isPinned,
        'published_by': uid,
      });
      await refreshNotices();
      return true;
    } catch (e) {
      debugPrint('publishNotice remote failed: $e');
      return false;
    }
  }

  @override
  void dispose() {
    final c = _channel;
    if (c != null) {
      SupabaseService.client?.removeChannel(c);
    }
    super.dispose();
  }
}
