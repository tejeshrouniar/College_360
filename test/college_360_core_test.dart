import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:college_360/core/data/campus_live_store.dart';
import 'package:college_360/core/theme/app_theme.dart';
import 'package:college_360/features/college_admin/presentation/admin_console_screen.dart';
import 'package:college_360/features/academics/presentation/assignments_screen.dart';
import 'package:college_360/features/academics/presentation/exams_screen.dart';
import 'package:college_360/features/academics/presentation/feedback_screen.dart';
import 'package:college_360/features/attendance/domain/attendance_calculator.dart';
import 'package:college_360/features/attendance/presentation/attendance_screen.dart';
import 'package:college_360/features/auth/data/supabase_auth_service.dart';
import 'package:college_360/features/campus/presentation/directory_screen.dart';
import 'package:college_360/features/campus/presentation/events_screen.dart';
import 'package:college_360/features/campus/presentation/library_screen.dart';
import 'package:college_360/features/campus/presentation/support_tickets_screen.dart';
import 'package:college_360/features/college_home/presentation/college_home_screen.dart';
import 'package:college_360/features/digital_id/presentation/digital_id_screen.dart';
import 'package:college_360/features/faculty/presentation/faculty_attendance_screen.dart';
import 'package:college_360/features/settings/presentation/college_settings_screen.dart';
import 'package:college_360/main.dart';
import 'package:college_360/features/fees/domain/fee_invoice.dart';
import 'package:college_360/features/fees/presentation/fees_screen.dart';
import 'package:college_360/features/notices/domain/college_notice.dart';
import 'package:college_360/features/notices/presentation/notices_screen.dart';
import 'package:college_360/features/timetable/domain/timetable_slot.dart';
import 'package:college_360/features/timetable/presentation/timetable_screen.dart';

void main() {
  group('AttendanceCalculator', () {
    test('handles zero classes cleanly', () {
      expect(AttendanceCalculator.percentage(0, 0), 0.0);
      expect(
        AttendanceCalculator.summaryText(0, 0),
        'No classes recorded yet',
      );
    });

    test('computes factual percentage and summary text', () {
      expect(AttendanceCalculator.percentage(18, 20), 90.0);
      expect(
        AttendanceCalculator.summaryText(18, 20),
        '18 present · 2 absent · 20 total',
      );
      expect(AttendanceCalculator.percentage(14, 20), 70.0);
    });
  });

  group('Auth security hardening', () {
    test('friendlyErrorMessage does not reveal whether an email exists', () {
      final msg = SupabaseAuthService.friendlyErrorMessage(
        const AuthException('Email not found'),
      );
      expect(msg.toLowerCase(), isNot(contains('not found')));
      expect(msg, 'Invalid email or password. Please try again.');
    });
  });

  group('Core domain models', () {
    test('FeeInvoice computes balance and paid state', () {
      const due = FeeInvoice(
        id: '1',
        title: 'Hostel',
        category: 'hostel',
        amountDue: 10000,
        amountPaid: 4000,
        dueDate: '2027-01-10',
        status: 'partial',
      );
      expect(due.balance, 6000);
      expect(due.isPaid, false);

      const paid = FeeInvoice(
        id: '2',
        title: 'Tuition',
        category: 'tuition',
        amountDue: 10000,
        amountPaid: 10000,
        dueDate: '2026-08-10',
        status: 'paid',
      );
      expect(paid.balance, 0);
      expect(paid.isPaid, true);
    });

    test('TimetableSlot parses Supabase payload', () {
      final slot = TimetableSlot.fromSupabase({
        'id': 's1',
        'day_of_week': 2,
        'start_time': '09:30:00',
        'end_time': '10:30:00',
        'room': 'AB-101',
        'week_pattern': 'all',
        'is_cancelled': false,
        'courses': {'code': 'CS501', 'name': 'OS'},
        'profiles': {'full_name': 'Dr. Rao'},
      });
      expect(slot.timeRange, '09:30 – 10:30');
      expect(slot.courseCode, 'CS501');
      expect(slot.facultyName, 'Dr. Rao');
    });

    test('CollegeNotice formats dates', () {
      final notice = CollegeNotice(
        id: 'n1',
        title: 'Exam',
        body: 'Body',
        category: 'exam',
        publishedAt: DateTime(2026, 12, 26),
      );
      expect(notice.formattedDate, '26 Dec 2026');
    });
  });

  group('Core screens render cleanly on 320px width', () {
    Future<void> pumpAt320(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme(), home: child),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('CollegeHomeScreen renders 4 tabs without overflow', (
      tester,
    ) async {
      await pumpAt320(
        tester,
        const CollegeHomeScreen(userName: 'Aarav', userRole: 'student'),
      );
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Academics'), findsOneWidget);
      expect(find.text('Campus'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      await tester.tap(find.text('Academics'));
      await tester.pumpAndSettle();
      expect(find.text('Academic Tools'), findsOneWidget);
    });

    testWidgets('AttendanceScreen renders factual stats without bunk buttons', (
      tester,
    ) async {
      await pumpAt320(
        tester,
        const AttendanceScreen(
          initialCourses: [
            CourseAttendance(
              courseId: 'c1',
              courseCode: 'CS501',
              courseName: 'Operating Systems',
              present: 14,
              total: 20,
            ),
          ],
        ),
      );
      expect(find.text('70.0%'), findsWidgets);
      expect(find.text('14 present · 6 absent · 20 total'), findsWidgets);
      expect(find.text('+ Attend'), findsNothing);
      expect(find.text('− Skip'), findsNothing);
    });

    testWidgets('TimetableScreen renders', (tester) async {
      await pumpAt320(
        tester,
        const TimetableScreen(initialSlots: TimetableSamples.fallback),
      );
      expect(find.text('Timetable'), findsOneWidget);
    });

    testWidgets('FeesScreen renders', (tester) async {
      await pumpAt320(
        tester,
        const FeesScreen(initialInvoices: FeeSamples.fallback),
      );
      expect(find.text('Fees & Receipts'), findsOneWidget);
      expect(find.text('₹10700'), findsOneWidget);
    });

    testWidgets('NoticesScreen renders', (tester) async {
      await pumpAt320(
        tester,
        NoticesScreen(initialNotices: NoticeSamples.fallback),
      );
      expect(find.text('Notices'), findsOneWidget);
    });

    testWidgets('DigitalIdScreen renders', (tester) async {
      await pumpAt320(
        tester,
        const DigitalIdScreen(fallbackName: 'Aarav', fallbackRole: 'Student'),
      );
      expect(find.text('Aarav'), findsOneWidget);
      expect(find.text('STUDENT'), findsOneWidget);
    });

    testWidgets('College360App boots to login and enters offline preview', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const College360App(showSplash: false));
      await tester.pumpAndSettle();

      expect(find.text('COLLEGE 360'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue in offline preview'), findsOneWidget);

      await tester.ensureVisible(find.text('Continue in offline preview'));
      await tester.tap(find.text('Continue in offline preview'));
      await tester.pumpAndSettle();

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Academics'), findsOneWidget);
      expect(find.text('Campus'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('CollegeSettingsScreen renders theme mode toggle', (
      tester,
    ) async {
      await pumpAt320(
        tester,
        const CollegeSettingsScreen(
          userName: 'Aarav',
          userRole: 'student',
        ),
      );
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Auto'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
    });

    testWidgets('Faculty & iCloudEMS parity screens render at 320px', (
      tester,
    ) async {
      for (final screen in const [
        FacultyAttendanceScreen(),
        AssignmentsScreen(),
        ExamsScreen(),
        FeedbackScreen(),
        SupportTicketsScreen(),
        EventsScreen(),
        LibraryScreen(),
        DirectoryScreen(),
      ]) {
        await pumpAt320(tester, screen);
      }
    });

    test('Dark theme builds cleanly with dark brightness', () {
      final dark = AppTheme.darkTheme();
      expect(dark.brightness, Brightness.dark);
      expect(dark.extension<CollegeColors>(), isNotNull);
    });

    testWidgets('Login screen exposes offline role preview chips', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const College360App(showSplash: false));
      await tester.pumpAndSettle();

      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Faculty'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
    });

    testWidgets(
      'Faculty publishing assignment & quiz updates student view immediately',
      (tester) async {
        final store = CampusLiveStore.instance;
        await store.publishAssignment(
          courseCode: 'CS505',
          title: 'Live Graph Lab',
          description: 'Submit BFS/DFS comparison',
          dueAt: DateTime(2027, 1, 10),
        );
        await store.publishQuiz(
          courseCode: 'CS505',
          title: 'Graph Theory Pop Quiz',
          description: 'Trees and shortest paths',
          questionCount: 5,
          timeLimitMinutes: 10,
          maxScore: 10,
          dueAt: DateTime(2027, 1, 5),
        );

        await pumpAt320(tester, const AssignmentsScreen(canManage: false));
        expect(find.text('Live Graph Lab'), findsOneWidget);

        await tester.tap(find.text('Quizzes (3)'));
        await tester.pumpAndSettle();
        expect(find.text('Graph Theory Pop Quiz'), findsOneWidget);
      },
    );

    testWidgets('AdminConsoleScreen renders cleanly at 320px', (tester) async {
      await pumpAt320(tester, const AdminConsoleScreen());
      expect(find.text('Admin Console'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Roles'), findsOneWidget);
      expect(find.text('Flags'), findsOneWidget);
    });
  });
}
