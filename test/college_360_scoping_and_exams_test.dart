import 'package:college_360/core/data/academic_models.dart';
import 'package:college_360/core/location/campus_geofence.dart';
import 'package:college_360/core/security/safe_url.dart';
import 'package:college_360/core/storage/upload_rules.dart';
import 'package:college_360/core/theme/app_theme.dart';
import 'package:college_360/features/academics/presentation/exam_form_screen.dart';
import 'package:college_360/features/college_home/presentation/college_home_screen.dart';
import 'package:college_360/features/faculty/presentation/staff_attendance_screen.dart';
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

  group('Campus Geofence (Google Maps link & 1 km Haversine)', () {
    test('parses coordinates from common Google Maps URL formats & raw lat,lng',
        () {
      final at = parseGoogleMapsCoordinates(
        'https://www.google.com/maps/@21.2514,81.6296,17z',
      );
      expect(at, isNotNull);
      expect(at!.lat, closeTo(21.2514, 0.0001));
      expect(at.lng, closeTo(81.6296, 0.0001));

      final pin = parseGoogleMapsCoordinates(
        'https://www.google.com/maps/place/Campus/@21.25,81.62,15z/data=!3d21.2514!4d81.6296',
      );
      expect(pin!.lat, closeTo(21.2514, 0.0001));

      final query = parseGoogleMapsCoordinates(
        'https://maps.google.com/?q=21.2514,81.6296',
      );
      expect(query!.lng, closeTo(81.6296, 0.0001));

      final raw = parseGoogleMapsCoordinates('21.2514, 81.6296');
      expect(raw, isNotNull);

      expect(isShortGoogleMapsUrl('https://maps.app.goo.gl/abc123'), isTrue);
    });

    test('calculates distance accurately for 1 km radius check', () {
      final near = haversineMeters(21.2514, 81.6296, 21.2550, 81.6300);
      expect(near, lessThan(1000));

      final far = haversineMeters(21.2514, 81.6296, 21.2714, 81.6296);
      expect(far, greaterThan(1000));
    });
  });

  group('UploadRules (Free tier 1 GB caps)', () {
    test('allows valid sizes/types and blocks oversized or unsupported files',
        () {
      expect(
        UploadRules.validate(
          bucket: 'avatars',
          fileName: 'profile.webp',
          sizeBytes: 500 * 1024,
        ),
        isNull,
      );
      expect(
        UploadRules.validate(
          bucket: 'avatars',
          fileName: 'big.jpg',
          sizeBytes: 5 * 1024 * 1024,
        ),
        contains('2 MB'),
      );
      expect(
        UploadRules.validate(
          bucket: 'assignments',
          fileName: 'slides.pptx',
          sizeBytes: 4 * 1024 * 1024,
        ),
        isNull,
      );
      expect(
        UploadRules.validate(
          bucket: 'assignments',
          fileName: 'malware.exe',
          sizeBytes: 1024,
        ),
        contains('Unsupported'),
      );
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

  group('Role separation & Staff Attendance', () {
    testWidgets('faculty home hides student fees & student attendance %',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const CollegeHomeScreen(
            userRole: 'faculty',
            userName: 'Dr. Meera Iyer',
            userEmail: 'faculty@college.edu',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fees Due'), findsNothing);
      expect(find.text('77.2%'), findsNothing);
      expect(find.text('Assigned Classes'), findsOneWidget);
      expect(find.text('My Attendance'), findsOneWidget);
    });

    testWidgets('admin home shows admin stats instead of student fees',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const CollegeHomeScreen(
            userRole: 'admin',
            userName: 'Campus Admin',
            userEmail: 'admin@college.edu',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fees Due'), findsNothing);
      expect(find.text('77.2%'), findsNothing);
      expect(find.text('Classes'), findsOneWidget);
      expect(find.text('Pending Forms'), findsOneWidget);
    });

    testWidgets('StaffAttendanceScreen renders faculty check-in view',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const StaffAttendanceScreen(
            userRole: 'faculty',
            userName: 'Dr. Meera Iyer',
          ),
        ),
      );
      expect(find.text('Check In Now'), findsOneWidget);
    });

    testWidgets('Large text (1.3x) at 320px width does not overflow home',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const CollegeHomeScreen(
            userRole: 'student',
            userName: 'Aarav Sharma',
            userEmail: 'aarav.sharma@college.edu',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hi, Aarav Sharma'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
