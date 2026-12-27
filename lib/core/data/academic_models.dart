import 'package:flutter/foundation.dart';

import '../supabase/supabase_service.dart';

/// Represents a class / section (e.g. B.Tech CSE · Sem 5 · Sec A).
class CampusClass {
  final String id;
  final String code;
  final String name;
  final String department;
  final int semester;
  final String section;
  final int? batchYear;

  const CampusClass({
    required this.id,
    required this.code,
    required this.name,
    required this.department,
    required this.semester,
    this.section = 'A',
    this.batchYear,
  });

  factory CampusClass.fromMap(Map<String, dynamic> m) => CampusClass(
        id: m['id'].toString(),
        code: (m['code'] as String?) ?? '',
        name: (m['name'] as String?) ?? '',
        department: (m['department'] as String?) ?? '',
        semester: (m['semester'] as num?)?.toInt() ?? 1,
        section: (m['section'] as String?) ?? 'A',
        batchYear: (m['batch_year'] as num?)?.toInt(),
      );
}

/// Pre-imported college roster row that auto-provisions users on Email / Google login.
class RosterEntry {
  final String id;
  final String email;
  final String roleKey; // student | faculty | hod | admin | custom
  final String fullName;
  final String? rollNumber;
  final String? employeeId;
  final String departmentCode;
  final int? semester;
  final String section;
  final String? classCode;
  final List<String> courseCodes;
  final bool isSynced;

  const RosterEntry({
    required this.id,
    required this.email,
    required this.roleKey,
    required this.fullName,
    this.rollNumber,
    this.employeeId,
    required this.departmentCode,
    this.semester,
    this.section = 'A',
    this.classCode,
    this.courseCodes = const [],
    this.isSynced = false,
  });

  factory RosterEntry.fromMap(Map<String, dynamic> m) => RosterEntry(
        id: m['id'].toString(),
        email: (m['email'] as String?) ?? '',
        roleKey: (m['role_key'] as String?) ?? 'student',
        fullName: (m['full_name'] as String?) ?? '',
        rollNumber: m['roll_number'] as String?,
        employeeId: m['employee_id'] as String?,
        departmentCode: (m['department_code'] as String?) ?? '',
        semester: (m['semester'] as num?)?.toInt(),
        section: (m['section'] as String?) ?? 'A',
        classCode: m['class_code'] as String?,
        courseCodes: ((m['course_codes'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        isSynced: m['synced_at'] != null,
      );
}

/// Maps a faculty member to a specific course and/or class they can manage.
class FacultyAssignmentItem {
  final String id;
  final String facultyEmail;
  final String facultyName;
  final String courseCode;
  final String courseName;
  final String classCode;
  final bool canMarkAttendance;
  final bool canPostNotices;
  final bool canManageAssessments;

  const FacultyAssignmentItem({
    required this.id,
    required this.facultyEmail,
    required this.facultyName,
    required this.courseCode,
    required this.courseName,
    required this.classCode,
    this.canMarkAttendance = true,
    this.canPostNotices = true,
    this.canManageAssessments = true,
  });

  factory FacultyAssignmentItem.fromMap(Map<String, dynamic> m) {
    final profile = m['profiles'] as Map<String, dynamic>?;
    final course = m['courses'] as Map<String, dynamic>?;
    final cls = m['classes'] as Map<String, dynamic>?;
    return FacultyAssignmentItem(
      id: m['id'].toString(),
      facultyEmail: (profile?['email'] as String?) ?? '',
      facultyName: (profile?['full_name'] as String?) ?? 'Faculty',
      courseCode: (course?['code'] as String?) ?? '',
      courseName: (course?['name'] as String?) ?? '',
      classCode: (cls?['code'] as String?) ?? '',
      canMarkAttendance: (m['can_mark_attendance'] as bool?) ?? true,
      canPostNotices: (m['can_post_notices'] as bool?) ?? true,
      canManageAssessments: (m['can_manage_assessments'] as bool?) ?? true,
    );
  }
}

/// Student examination form with automated eligibility & verification workflow.
class ExamFormRecord {
  final String id;
  final String studentId;
  final String studentName;
  final String rollNumber;
  final String classCode;
  final String examSession;
  final int semester;
  final List<String> courseCodes;
  final List<String> backlogCodes;
  final bool declarationAccepted;
  final String? feeReceiptRef;
  final String feeStatus; // pending | verified | waived
  final double attendancePercent;
  final bool isEligible;
  final String eligibilityNotes;
  final String status; // draft | submitted | under_review | verified | rejected | hall_ticket_issued
  final String? hallTicketNumber;
  final String? verificationCode;
  final String? verifierRemarks;
  final DateTime? submittedAt;

  const ExamFormRecord({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.rollNumber,
    required this.classCode,
    required this.examSession,
    required this.semester,
    required this.courseCodes,
    this.backlogCodes = const [],
    this.declarationAccepted = false,
    this.feeReceiptRef,
    this.feeStatus = 'pending',
    this.attendancePercent = 0,
    this.isEligible = false,
    this.eligibilityNotes = '',
    this.status = 'draft',
    this.hallTicketNumber,
    this.verificationCode,
    this.verifierRemarks,
    this.submittedAt,
  });

  ExamFormRecord copyWith({
    String? status,
    bool? isEligible,
    String? eligibilityNotes,
    String? feeStatus,
    double? attendancePercent,
    String? hallTicketNumber,
    String? verificationCode,
    String? verifierRemarks,
    DateTime? submittedAt,
  }) =>
      ExamFormRecord(
        id: id,
        studentId: studentId,
        studentName: studentName,
        rollNumber: rollNumber,
        classCode: classCode,
        examSession: examSession,
        semester: semester,
        courseCodes: courseCodes,
        backlogCodes: backlogCodes,
        declarationAccepted: declarationAccepted,
        feeReceiptRef: feeReceiptRef,
        feeStatus: feeStatus ?? this.feeStatus,
        attendancePercent: attendancePercent ?? this.attendancePercent,
        isEligible: isEligible ?? this.isEligible,
        eligibilityNotes: eligibilityNotes ?? this.eligibilityNotes,
        status: status ?? this.status,
        hallTicketNumber: hallTicketNumber ?? this.hallTicketNumber,
        verificationCode: verificationCode ?? this.verificationCode,
        verifierRemarks: verifierRemarks ?? this.verifierRemarks,
        submittedAt: submittedAt ?? this.submittedAt,
      );

  factory ExamFormRecord.fromMap(Map<String, dynamic> m) {
    final profile = m['profiles'] as Map<String, dynamic>?;
    final cls = m['classes'] as Map<String, dynamic>?;
    return ExamFormRecord(
      id: m['id'].toString(),
      studentId: (m['student_id'] as String?) ?? '',
      studentName: (profile?['full_name'] as String?) ?? 'Student',
      rollNumber: (profile?['roll_number'] as String?) ?? '-',
      classCode: (cls?['code'] as String?) ?? '-',
      examSession: (m['exam_session'] as String?) ?? 'May-June 2027',
      semester: (m['semester'] as num?)?.toInt() ?? 1,
      courseCodes: ((m['course_codes'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      backlogCodes: ((m['backlog_codes'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      declarationAccepted: (m['declaration_accepted'] as bool?) ?? false,
      feeReceiptRef: m['fee_receipt_ref'] as String?,
      feeStatus: (m['fee_status'] as String?) ?? 'pending',
      attendancePercent: (m['attendance_percent'] as num?)?.toDouble() ?? 0,
      isEligible: (m['is_eligible'] as bool?) ?? false,
      eligibilityNotes: (m['eligibility_notes'] as String?) ?? '',
      status: (m['status'] as String?) ?? 'draft',
      hallTicketNumber: m['hall_ticket_number'] as String?,
      verificationCode: m['verification_code'] as String?,
      verifierRemarks: m['verifier_remarks'] as String?,
      submittedAt: DateTime.tryParse((m['submitted_at'] as String?) ?? ''),
    );
  }
}

/// Evaluates basic exam form eligibility client-side for instant preview.
/// Server-side `submit_exam_form` RPC re-computes authoritatively.
({bool eligible, String notes}) evaluateExamEligibility({
  required double attendancePercent,
  required bool feesCleared,
  required List<String> courseCodes,
}) {
  final issues = <String>[];
  if (courseCodes.isEmpty) {
    issues.add('Select at least one course.');
  }
  if (attendancePercent < 75) {
    issues.add('Attendance ${attendancePercent.toStringAsFixed(1)}% is below 75%.');
  }
  if (!feesCleared) {
    issues.add('Pending examination/tuition fee dues.');
  }
  if (issues.isEmpty) {
    return (
      eligible: true,
      notes: 'Auto-check passed: attendance & fee clearance verified.',
    );
  }
  return (eligible: false, notes: issues.join(' '));
}

/// Shared store for classes, faculty assignments, college roster, and exam forms.
/// Works seamlessly in offline preview mode and syncs with Supabase when live.
class CampusDirectoryStore extends ChangeNotifier {
  CampusDirectoryStore._();

  static final CampusDirectoryStore instance = CampusDirectoryStore._();

  bool _loading = false;
  bool get isLoading => _loading;

  List<CampusClass> _classes = [
    const CampusClass(
      id: 'cls-cse-5a',
      code: 'CSE-S5-A',
      name: 'B.Tech CSE · Sem 5 · Sec A',
      department: 'CSE',
      semester: 5,
      section: 'A',
      batchYear: 2024,
    ),
    const CampusClass(
      id: 'cls-cse-5b',
      code: 'CSE-S5-B',
      name: 'B.Tech CSE · Sem 5 · Sec B',
      department: 'CSE',
      semester: 5,
      section: 'B',
      batchYear: 2024,
    ),
    const CampusClass(
      id: 'cls-ece-3a',
      code: 'ECE-S3-A',
      name: 'B.Tech ECE · Sem 3 · Sec A',
      department: 'ECE',
      semester: 3,
      section: 'A',
      batchYear: 2025,
    ),
  ];

  List<FacultyAssignmentItem> _assignments = [
    const FacultyAssignmentItem(
      id: 'fa-1',
      facultyEmail: 'faculty@college.edu',
      facultyName: 'Dr. Meera Iyer',
      courseCode: 'CS501',
      courseName: 'Operating Systems',
      classCode: 'CSE-S5-A',
    ),
    const FacultyAssignmentItem(
      id: 'fa-2',
      facultyEmail: 'faculty@college.edu',
      facultyName: 'Dr. Meera Iyer',
      courseCode: 'CS503',
      courseName: 'Database Management',
      classCode: 'CSE-S5-A',
    ),
  ];

  List<RosterEntry> _roster = [
    const RosterEntry(
      id: 'r-1',
      email: 'aarav.sharma@college.edu',
      roleKey: 'student',
      fullName: 'Aarav Sharma',
      rollNumber: 'CS2024001',
      departmentCode: 'CSE',
      semester: 5,
      section: 'A',
      classCode: 'CSE-S5-A',
      courseCodes: ['CS501', 'CS502', 'CS503'],
      isSynced: true,
    ),
    const RosterEntry(
      id: 'r-2',
      email: 'ananya.verma@college.edu',
      roleKey: 'student',
      fullName: 'Ananya Verma',
      rollNumber: 'CS2024002',
      departmentCode: 'CSE',
      semester: 5,
      section: 'A',
      classCode: 'CSE-S5-A',
      courseCodes: ['CS501', 'CS502', 'CS503'],
      isSynced: true,
    ),
    const RosterEntry(
      id: 'r-3',
      email: 'faculty@college.edu',
      roleKey: 'faculty',
      fullName: 'Dr. Meera Iyer',
      employeeId: 'FAC-104',
      departmentCode: 'CSE',
      classCode: 'CSE-S5-A',
      courseCodes: ['CS501', 'CS503'],
      isSynced: true,
    ),
  ];

  List<ExamFormRecord> _examForms = [
    ExamFormRecord(
      id: 'ex-1',
      studentId: 'stu-1',
      studentName: 'Aarav Sharma',
      rollNumber: 'CS2024001',
      classCode: 'CSE-S5-A',
      examSession: 'May-June 2027',
      semester: 5,
      courseCodes: const ['CS501', 'CS502', 'CS503'],
      declarationAccepted: true,
      feeReceiptRef: 'RCP-2027-4410',
      feeStatus: 'verified',
      attendancePercent: 82.5,
      isEligible: true,
      eligibilityNotes: 'Auto-check passed: attendance & fee clearance verified.',
      status: 'submitted',
      submittedAt: DateTime(2026, 12, 26),
    ),
  ];

  List<CampusClass> get classes => List.unmodifiable(_classes);
  List<FacultyAssignmentItem> get assignments => List.unmodifiable(_assignments);
  List<RosterEntry> get roster => List.unmodifiable(_roster);
  List<ExamFormRecord> get examForms => List.unmodifiable(_examForms);

  /// Returns courses/classes assigned to a specific faculty email (all for admin).
  List<FacultyAssignmentItem> assignmentsFor({
    required String role,
    String? email,
  }) {
    if (role == 'admin' || role == 'hod') return assignments;
    if (email == null || email.trim().isEmpty) return assignments;
    final norm = email.trim().toLowerCase();
    final matched = _assignments
        .where((a) => a.facultyEmail.toLowerCase() == norm)
        .toList();
    return matched.isEmpty ? assignments : matched;
  }

  /// Finds students in the roster belonging to a given class code.
  List<RosterEntry> studentsInClass(String classCode) {
    final norm = classCode.trim().toUpperCase();
    return _roster
        .where(
          (r) =>
              r.roleKey == 'student' &&
              (r.classCode ?? '').toUpperCase() == norm,
        )
        .toList();
  }

  /// Looks up a user's college profile automatically by email (Email / Google login).
  RosterEntry? lookupByEmail(String? email) {
    if (email == null || email.trim().isEmpty) return null;
    final norm = email.trim().toLowerCase();
    return _roster.where((r) => r.email.toLowerCase() == norm).firstOrNull;
  }

  Future<void> refreshAll() async {
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return;
    _loading = true;
    notifyListeners();
    try {
      final clsRows = await client
          .from(CollegeTables.classes)
          .select('id, code, name, department, semester, section, batch_year')
          .order('code');
      final parsedCls = (clsRows as List<dynamic>)
          .map((e) => CampusClass.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (parsedCls.isNotEmpty) _classes = parsedCls;

      final faRows = await client
          .from(CollegeTables.facultyAssignments)
          .select(
            'id, can_mark_attendance, can_post_notices, can_manage_assessments, '
            'profiles(full_name, email), courses(code, name), classes(code)',
          );
      final parsedFa = (faRows as List<dynamic>)
          .map(
            (e) => FacultyAssignmentItem.fromMap(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
      if (parsedFa.isNotEmpty) _assignments = parsedFa;

      final efRows = await client
          .from(CollegeTables.examForms)
          .select(
            'id, student_id, exam_session, semester, course_codes, backlog_codes, '
            'declaration_accepted, fee_receipt_ref, fee_status, attendance_percent, '
            'is_eligible, eligibility_notes, status, hall_ticket_number, '
            'verification_code, verifier_remarks, submitted_at, '
            'profiles(full_name, roll_number), classes(code)',
          )
          .order('created_at', ascending: false);
      final parsedEf = (efRows as List<dynamic>)
          .map((e) => ExamFormRecord.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (parsedEf.isNotEmpty) _examForms = parsedEf;

      final rosterRows = await client
          .from(CollegeTables.collegeRoster)
          .select('*')
          .order('email');
      final parsedRoster = (rosterRows as List<dynamic>)
          .map((e) => RosterEntry.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (parsedRoster.isNotEmpty) _roster = parsedRoster;
    } catch (e) {
      debugPrint('CampusDirectoryStore refresh failed: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> addClass({
    required String code,
    required String name,
    required String department,
    required int semester,
    required String section,
  }) async {
    final item = CampusClass(
      id: 'local-cls-${DateTime.now().millisecondsSinceEpoch}',
      code: code.trim().toUpperCase(),
      name: name.trim(),
      department: department.trim().toUpperCase(),
      semester: semester,
      section: section.trim().toUpperCase(),
    );
    _classes = [..._classes, item];
    notifyListeners();

    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return false;
    try {
      await client.from(CollegeTables.classes).insert({
        'code': item.code,
        'name': item.name,
        'department': item.department,
        'semester': item.semester,
        'section': item.section,
      });
      await refreshAll();
      return true;
    } catch (e) {
      debugPrint('addClass remote failed: $e');
      return false;
    }
  }

  Future<bool> assignFaculty({
    required String facultyEmail,
    required String facultyName,
    required String courseCode,
    required String courseName,
    required String classCode,
  }) async {
    final item = FacultyAssignmentItem(
      id: 'local-fa-${DateTime.now().millisecondsSinceEpoch}',
      facultyEmail: facultyEmail.trim().toLowerCase(),
      facultyName: facultyName.trim(),
      courseCode: courseCode.trim().toUpperCase(),
      courseName: courseName.trim().isEmpty
          ? courseCode.trim().toUpperCase()
          : courseName.trim(),
      classCode: classCode.trim().toUpperCase(),
    );
    _assignments = [item, ..._assignments];
    notifyListeners();

    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return false;
    try {
      final profile = await client
          .from(CollegeTables.profiles)
          .select('id')
          .ilike('email', item.facultyEmail)
          .maybeSingle();
      final course = await client
          .from(CollegeTables.courses)
          .select('id')
          .eq('code', item.courseCode)
          .maybeSingle();
      final cls = await client
          .from(CollegeTables.classes)
          .select('id')
          .eq('code', item.classCode)
          .maybeSingle();
      if (profile == null) return false;
      await client.from(CollegeTables.facultyAssignments).insert({
        'faculty_id': profile['id'],
        'course_id': course?['id'],
        'class_id': cls?['id'],
      });
      await refreshAll();
      return true;
    } catch (e) {
      debugPrint('assignFaculty remote failed: $e');
      return false;
    }
  }

  Future<bool> addRosterEntry(RosterEntry entry) async {
    _roster = [
      entry,
      ..._roster.where(
        (r) => r.email.toLowerCase() != entry.email.toLowerCase(),
      ),
    ];
    notifyListeners();

    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return false;
    try {
      await client.from(CollegeTables.collegeRoster).upsert({
        'email': entry.email.trim().toLowerCase(),
        'role_key': entry.roleKey,
        'full_name': entry.fullName.trim(),
        'roll_number': entry.rollNumber,
        'employee_id': entry.employeeId,
        'department_code': entry.departmentCode.trim().toUpperCase(),
        'semester': entry.semester,
        'section': entry.section.trim().toUpperCase(),
        'class_code': entry.classCode?.trim().toUpperCase(),
        'course_codes': entry.courseCodes,
      }, onConflict: 'email');
      await refreshAll();
      return true;
    } catch (e) {
      debugPrint('addRosterEntry remote failed: $e');
      return false;
    }
  }

  /// Bulk-imports pasted CSV lines:
  /// `email,role,full_name,roll_or_emp_id,department,semester,section,class_code,courses_semicolon`
  Future<int> importRosterCsv(String csvText) async {
    int count = 0;
    final lines = csvText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    for (final line in lines) {
      if (line.toLowerCase().startsWith('email,')) continue;
      final parts = line.split(',').map((p) => p.trim()).toList();
      if (parts.length < 3) continue;
      final email = parts[0].toLowerCase();
      if (!email.contains('@')) continue;
      final role = parts[1].isEmpty ? 'student' : parts[1].toLowerCase();
      final name = parts[2];
      final idCode = parts.length > 3 ? parts[3] : '';
      final dept = parts.length > 4 ? parts[4] : 'CSE';
      final sem = parts.length > 5 ? int.tryParse(parts[5]) : null;
      final sec = parts.length > 6 && parts[6].isNotEmpty ? parts[6] : 'A';
      final classCode = parts.length > 7 && parts[7].isNotEmpty
          ? parts[7]
          : (sem != null ? '$dept-S$sem-$sec' : null);
      final courses = parts.length > 8 && parts[8].isNotEmpty
          ? parts[8].split(';').map((c) => c.trim().toUpperCase()).toList()
          : <String>[];

      await addRosterEntry(
        RosterEntry(
          id: 'csv-${DateTime.now().microsecondsSinceEpoch}-$count',
          email: email,
          roleKey: role,
          fullName: name,
          rollNumber: role == 'student' && idCode.isNotEmpty ? idCode : null,
          employeeId: role != 'student' && idCode.isNotEmpty ? idCode : null,
          departmentCode: dept,
          semester: sem,
          section: sec,
          classCode: classCode,
          courseCodes: courses,
        ),
      );
      count++;
    }
    return count;
  }

  Future<int?> runBulkRosterSync() async {
    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return null;
    try {
      final res = await client.rpc(CollegeRpcs.syncAllRosterUsers);
      await refreshAll();
      return (res is Map ? (res['synced_users'] as num?)?.toInt() : null) ?? 0;
    } catch (e) {
      debugPrint('runBulkRosterSync failed: $e');
      return null;
    }
  }

  Future<bool> saveAttendance({
    required String courseCode,
    required String classCode,
    required DateTime sessionDate,
    required Map<String, bool> presentByStudent,
  }) async {
    final client = SupabaseService.client;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return false;
    try {
      final course = await client
          .from(CollegeTables.courses)
          .select('id')
          .eq('code', courseCode.trim().toUpperCase())
          .maybeSingle();
      if (course == null) return false;
      final cls = await client
          .from(CollegeTables.classes)
          .select('id')
          .eq('code', classCode.trim().toUpperCase())
          .maybeSingle();

      final dateStr = sessionDate.toIso8601String().split('T').first;
      for (final entry in presentByStudent.entries) {
        final roll = entry.key.split(' ').first.trim();
        final student = await client
            .from(CollegeTables.profiles)
            .select('id')
            .eq('roll_number', roll)
            .maybeSingle();
        if (student == null) continue;
        await client.from(CollegeTables.attendanceRecords).upsert({
          'course_id': course['id'],
          'class_id': cls?['id'],
          'student_id': student['id'],
          'session_date': dateStr,
          'status': entry.value ? 'present' : 'absent',
          'marked_by': uid,
        }, onConflict: 'course_id,student_id,session_date');
      }
      return true;
    } catch (e) {
      debugPrint('saveAttendance remote failed: $e');
      return false;
    }
  }

  Future<ExamFormRecord> submitStudentExamForm({
    required String studentName,
    required String rollNumber,
    required String classCode,
    required String examSession,
    required int semester,
    required List<String> courseCodes,
    required List<String> backlogCodes,
    required String feeReceiptRef,
    required bool declarationAccepted,
    required double attendancePercent,
    required bool feesCleared,
  }) async {
    final check = evaluateExamEligibility(
      attendancePercent: attendancePercent,
      feesCleared: feesCleared,
      courseCodes: courseCodes,
    );
    final record = ExamFormRecord(
      id: 'local-ex-${DateTime.now().millisecondsSinceEpoch}',
      studentId: SupabaseService.client?.auth.currentUser?.id ?? 'preview-stu',
      studentName: studentName,
      rollNumber: rollNumber,
      classCode: classCode,
      examSession: examSession,
      semester: semester,
      courseCodes: courseCodes,
      backlogCodes: backlogCodes,
      declarationAccepted: declarationAccepted,
      feeReceiptRef: feeReceiptRef.trim().isEmpty ? null : feeReceiptRef.trim(),
      feeStatus: feesCleared ? 'verified' : 'pending',
      attendancePercent: attendancePercent,
      isEligible: check.eligible,
      eligibilityNotes: check.notes,
      status: 'submitted',
      submittedAt: DateTime.now(),
    );
    _examForms = [record, ..._examForms];
    notifyListeners();

    final client = SupabaseService.client;
    final uid = client?.auth.currentUser?.id;
    if (client != null && uid != null) {
      try {
        final cls = await client
            .from(CollegeTables.classes)
            .select('id')
            .eq('code', classCode.trim().toUpperCase())
            .maybeSingle();
        final inserted = await client
            .from(CollegeTables.examForms)
            .upsert({
              'student_id': uid,
              'class_id': cls?['id'],
              'exam_session': examSession,
              'semester': semester,
              'course_codes': courseCodes,
              'backlog_codes': backlogCodes,
              'declaration_accepted': declarationAccepted,
              'fee_receipt_ref': record.feeReceiptRef,
              'status': 'draft',
            }, onConflict: 'student_id,exam_session,semester')
            .select('id')
            .single();
        await client.rpc(
          CollegeRpcs.submitExamForm,
          params: {'p_form_id': inserted['id']},
        );
        await refreshAll();
      } catch (e) {
        debugPrint('submitStudentExamForm remote failed: $e');
      }
    }
    return record;
  }

  Future<bool> verifyExamForm({
    required String formId,
    required String newStatus,
    String? remarks,
  }) async {
    final idx = _examForms.indexWhere((f) => f.id == formId);
    if (idx != -1) {
      final current = _examForms[idx];
      final needsCode =
          newStatus == 'verified' || newStatus == 'hall_ticket_issued';
      final needsHt = newStatus == 'hall_ticket_issued';
      final short = formId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
      final tail = short.length >= 6 ? short.substring(short.length - 6) : short;
      _examForms[idx] = current.copyWith(
        status: newStatus,
        verifierRemarks: remarks,
        verificationCode: current.verificationCode ??
            (needsCode ? 'C360-EX-$tail' : null),
        hallTicketNumber: current.hallTicketNumber ??
            (needsHt ? 'HT-2027-$tail' : null),
      );
      notifyListeners();
    }

    final client = SupabaseService.client;
    if (client == null || client.auth.currentUser == null) return false;
    try {
      await client.rpc(
        CollegeRpcs.verifyExamForm,
        params: {
          'p_form_id': formId,
          'p_status': newStatus,
          'p_remarks': remarks,
        },
      );
      await refreshAll();
      return true;
    } catch (e) {
      debugPrint('verifyExamForm remote failed: $e');
      return false;
    }
  }
}
