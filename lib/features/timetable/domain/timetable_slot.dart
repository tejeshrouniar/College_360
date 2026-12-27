/// Represents a scheduled lecture/lab slot in the weekly timetable.
class TimetableSlot {
  final String id;
  final String courseCode;
  final String courseName;
  final int dayOfWeek; // 1 = Mon .. 7 = Sun
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final String room;
  final String? facultyName;
  final String weekPattern; // all | odd | even
  final bool isCancelled;

  const TimetableSlot({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.room,
    this.facultyName,
    this.weekPattern = 'all',
    this.isCancelled = false,
  });

  String get timeRange => '$startTime – $endTime';

  factory TimetableSlot.fromSupabase(Map<String, dynamic> map) {
    final course = map['courses'] as Map<String, dynamic>?;
    final faculty = map['profiles'] as Map<String, dynamic>?;
    String trimTime(dynamic raw) {
      final s = (raw ?? '09:00').toString();
      return s.length >= 5 ? s.substring(0, 5) : s;
    }

    return TimetableSlot(
      id: (map['id'] ?? '').toString(),
      courseCode: (course?['code'] ?? 'COURSE').toString(),
      courseName: (course?['name'] ?? 'Class Session').toString(),
      dayOfWeek: (map['day_of_week'] as num?)?.toInt() ?? 1,
      startTime: trimTime(map['start_time']),
      endTime: trimTime(map['end_time']),
      room: (map['room'] ?? 'TBA').toString(),
      facultyName: faculty?['full_name'] as String?,
      weekPattern: (map['week_pattern'] ?? 'all').toString(),
      isCancelled: (map['is_cancelled'] as bool?) ?? false,
    );
  }
}

abstract final class TimetableSamples {
  static const List<TimetableSlot> fallback = [
    TimetableSlot(
      id: 't1',
      courseCode: 'CS501',
      courseName: 'Operating Systems',
      dayOfWeek: 1,
      startTime: '09:00',
      endTime: '10:00',
      room: 'AB-204',
      facultyName: 'Dr. A. Verma',
    ),
    TimetableSlot(
      id: 't2',
      courseCode: 'CS503',
      courseName: 'Database Management',
      dayOfWeek: 1,
      startTime: '10:15',
      endTime: '11:15',
      room: 'AB-208',
      facultyName: 'Prof. R. Nair',
    ),
    TimetableSlot(
      id: 't3',
      courseCode: 'CS505',
      courseName: 'Computer Networks Lab',
      dayOfWeek: 1,
      startTime: '14:00',
      endTime: '16:00',
      room: 'Lab-3',
      facultyName: 'Prof. S. Kulkarni',
      weekPattern: 'odd',
    ),
    TimetableSlot(
      id: 't4',
      courseCode: 'CS502',
      courseName: 'Software Engineering',
      dayOfWeek: 2,
      startTime: '09:30',
      endTime: '10:30',
      room: 'AB-102',
      facultyName: 'Dr. P. Mehta',
    ),
    TimetableSlot(
      id: 't5',
      courseCode: 'CS504',
      courseName: 'Algorithms & Complexity',
      dayOfWeek: 3,
      startTime: '11:00',
      endTime: '12:00',
      room: 'AB-204',
      facultyName: 'Dr. A. Verma',
    ),
    TimetableSlot(
      id: 't6',
      courseCode: 'CS501',
      courseName: 'Operating Systems',
      dayOfWeek: 4,
      startTime: '10:00',
      endTime: '11:00',
      room: 'AB-204',
      facultyName: 'Dr. A. Verma',
    ),
    TimetableSlot(
      id: 't7',
      courseCode: 'CS503',
      courseName: 'DBMS Lab',
      dayOfWeek: 5,
      startTime: '13:30',
      endTime: '15:30',
      room: 'Lab-1',
      facultyName: 'Prof. R. Nair',
    ),
  ];
}
