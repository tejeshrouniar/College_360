import 'package:college_360/core/data/academic_models.dart';
import 'package:college_360/core/security/safe_url.dart';
import 'package:college_360/core/theme/app_theme.dart';
import 'package:college_360/features/academics/presentation/exam_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Exam eligibility auto-check', () {
    test('marks eligible when attendance >= 75%, fees cleared, courses selected',
        () {
      final res = evaluateExamEligibility(
        attendancePercent: 80.5,
        feesCleared: true,
        courseCodes: const ['CS501', 'CS502'],
      );
      expect(res.eligible, isTrue);
      expect(res.notes, contains('passed'));
    });

    test('flags low attendance, unpaid fees, and missing courses', () {
      final res = evaluateExamEligibility(
        attendancePercent: 68.0,
        feesCleared: false,
        courseCodes: const [],
      );
      expect(res.eligible, isFalse);
      expect(res.notes, contains('75%'));
      expect(res.notes, contains('fee'));
      expect(res.notes, contains('course'));
    });
  });

  group('CampusDirectoryStore CSV roster & scoping', () {
    test('imports CSV roster and resolves student/faculty by email', () async {
      final store = CampusDirectoryStore.instance;
      final count = await store.importRosterCsv(
        'email,role,full_name,id,dept,sem,sec,class_code,courses\n'
        'test.student@college.edu,student,Riya Das,CS2024099,CSE,5,B,CSE-S5-B,CS501;CS504\n'
        'test.prof@college.edu,faculty,Dr. Arjun Rao,FAC-201,ECE,,,ECE-S3-A,EC301',
      );
      expect(count, 2);

      final stu = store.lookupByEmail('TEST.STUDENT@college.edu');
      expect(stu, isNotNull);
      expect(stu!.roleKey, 'student');
      expect(stu.classCode, 'CSE-S5-B');
      expect(stu.courseCodes, containsAll(['CS501', 'CS504']));

      final prof = store.lookupByEmail('test.prof@college.edu');
      expect(prof, isNotNull);
      expect(prof!.roleKey, 'faculty');
      expect(prof.employeeId, 'FAC-201');
    });
  });

  group('Safe external URL (SSRF guard)', () {
    test('allows public HTTPS URLs and blocks HTTP/localhost/private IPs', () {
      expect(parseSafeExternalUrl('https://college.edu/portal'), isNotNull);
      expect(parseSafeExternalUrl('http://college.edu/portal'), isNull);
      expect(parseSafeExternalUrl('https://localhost:8080/admin'), isNull);
      expect(parseSafeExternalUrl('https://127.0.0.1/secret'), isNull);
      expect(parseSafeExternalUrl('https://169.254.169.254/latest/meta-data'), isNull);
      expect(parseSafeExternalUrl('https://192.168.1.10'), isNull);
    });
  });

  group('ExamFormScreen widget', () {
    testWidgets('shows verification queue tab for admin', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const ExamFormScreen(
            userRole: 'admin',
            userName: 'Admin User',
            userEmail: 'admin@college.edu',
          ),
        ),
      );
      expect(find.textContaining('Verification Queue'), findsOneWidget);
      expect(find.text('Student Form'), findsOneWidget);
    });
  });
}
