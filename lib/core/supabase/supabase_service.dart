import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Centralized table name constants so schema changes happen in one place.
abstract final class CollegeTables {
  static const String departments = 'departments';
  static const String classes = 'classes';
  static const String classEnrollments = 'class_enrollments';
  static const String facultyAssignments = 'faculty_assignments';
  static const String collegeRoster = 'college_roster';
  static const String roles = 'roles';
  static const String profiles = 'profiles';
  static const String userRoles = 'user_roles';
  static const String appSettings = 'app_settings';
  static const String featureFlags = 'feature_flags';
  static const String appModules = 'app_modules';
  static const String moduleRoleAccess = 'module_role_access';
  static const String courses = 'courses';
  static const String courseEnrollments = 'course_enrollments';
  static const String timetableSlots = 'timetable_slots';
  static const String attendanceRecords = 'attendance_records';
  static const String staffAttendance = 'staff_attendance';
  static const String assignments = 'assignments';
  static const String assignmentSubmissions = 'assignment_submissions';
  static const String quizzes = 'quizzes';
  static const String quizQuestions = 'quiz_questions';
  static const String quizAttempts = 'quiz_attempts';
  static const String studentClearances = 'student_clearances';
  static const String academicCalendar = 'academic_calendar';
  static const String studyResources = 'study_resources';
  static const String examSchedules = 'exam_schedules';
  static const String examForms = 'exam_forms';
  static const String grades = 'grades';
  static const String feeInvoices = 'fee_invoices';
  static const String feePayments = 'fee_payments';
  static const String notices = 'notices';
  static const String noticeReads = 'notice_reads';
  static const String supportTickets = 'support_tickets';
  static const String ticketComments = 'ticket_comments';
  static const String campusEvents = 'campus_events';
  static const String eventRsvps = 'event_rsvps';
  static const String busRoutes = 'bus_routes';
  static const String libraryLoans = 'library_loans';
  static const String notifications = 'notifications';
  static const String auditLogs = 'audit_logs';
}

/// Centralized storage bucket constants.
abstract final class CollegeBuckets {
  static const String avatars = 'avatars';
  static const String studyMaterials = 'study-materials';
  static const String assignments = 'assignments';
  static const String receipts = 'receipts';
  static const String notices = 'notices';
}

/// Centralized RPC names.
abstract final class CollegeRpcs {
  static const String attendanceSummary = 'get_attendance_summary';
  static const String studentDashboardSummary = 'get_student_dashboard_summary';
  static const String syncUserFromRoster = 'sync_user_from_roster';
  static const String syncAllRosterUsers = 'sync_all_roster_users';
  static const String submitExamForm = 'submit_exam_form';
  static const String verifyExamForm = 'verify_exam_form';
}

/// Safe, offline-resilient Supabase bootstrap & client accessor.
///
/// If env vars are missing or network is unreachable, the app still starts
/// cleanly in offline/cached mode instead of crashing.
class SupabaseService {
  SupabaseService._();

  static bool _initialized = false;
  static String? _lastError;

  static bool get isInitialized => _initialized;
  static bool get isAvailable => _initialized && SupabaseConfig.isConfigured;
  static String? get lastError => _lastError;

  static SupabaseClient? get client {
    if (!_initialized) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> initialize() async {
    if (_initialized) return true;
    if (!SupabaseConfig.isConfigured) {
      _lastError =
          'Supabase URL and Anon Key are not set. Running in offline mode.';
      return false;
    }
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      ).timeout(const Duration(seconds: 10));
      _initialized = true;
      _lastError = null;
      return true;
    } catch (error) {
      _lastError = 'Could not connect to Supabase: $error';
      debugPrint(_lastError);
      return false;
    }
  }

  /// Helper to fetch public app settings with safe fallback.
  static Future<Map<String, dynamic>> fetchAppSettings() async {
    final c = client;
    if (c == null) return const {};
    try {
      final rows = await c
          .from(CollegeTables.appSettings)
          .select('key, value_json')
          .eq('is_public', true);
      return {
        for (final row in rows as List<dynamic>)
          row['key'] as String: row['value_json'],
      };
    } catch (error) {
      debugPrint('fetchAppSettings failed: $error');
      return const {};
    }
  }

  /// Helper to check whether a feature flag is enabled.
  static Future<bool> isFeatureEnabled(String key, {bool fallback = false}) async {
    final c = client;
    if (c == null) return fallback;
    try {
      final row = await c
          .from(CollegeTables.featureFlags)
          .select('enabled')
          .eq('key', key)
          .maybeSingle();
      return (row?['enabled'] as bool?) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  /// Creates a short-lived signed URL for private buckets.
  static Future<String?> createSignedUrl({
    required String bucket,
    required String path,
    int expiresInSeconds = 3600,
  }) async {
    final c = client;
    if (c == null) return null;
    try {
      return await c.storage
          .from(bucket)
          .createSignedUrl(path, expiresInSeconds);
    } catch (error) {
      debugPrint('createSignedUrl failed: $error');
      return null;
    }
  }

  /// Logs an admin action to `audit_logs` (best-effort).
  static Future<void> logAudit({
    required String action,
    required String entityType,
    String? entityId,
    Map<String, dynamic> metadata = const {},
  }) async {
    final c = client;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return;
    try {
      await c.from(CollegeTables.auditLogs).insert({
        'actor_id': uid,
        'action': action,
        'entity_type': entityType,
        'entity_id': entityId,
        'metadata': metadata,
      });
    } catch (error) {
      debugPrint('logAudit failed: $error');
    }
  }
}
