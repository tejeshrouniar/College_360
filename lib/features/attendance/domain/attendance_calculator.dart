/// Factual attendance percentage model and helper for College 360.
class CourseAttendance {
  final String courseId;
  final String courseCode;
  final String courseName;
  final int present;
  final int total;
  final double targetPercent;

  const CourseAttendance({
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    required this.present,
    required this.total,
    this.targetPercent = 75.0,
  });

  int get absent => (total - present).clamp(0, total);
  double get percentage => AttendanceCalculator.percentage(present, total);
  bool get meetsTarget => total == 0 || percentage >= targetPercent;

  factory CourseAttendance.fromRpc(
    Map<String, dynamic> map, {
    double targetPercent = 75.0,
  }) {
    return CourseAttendance(
      courseId: (map['course_id'] ?? '').toString(),
      courseCode: (map['course_code'] ?? '').toString(),
      courseName: (map['course_name'] ?? 'Course').toString(),
      present: (map['present_count'] as num?)?.toInt() ?? 0,
      total: (map['total_count'] as num?)?.toInt() ?? 0,
      targetPercent: targetPercent,
    );
  }
}

abstract final class AttendanceCalculator {
  /// Returns percentage rounded to 1 decimal place (0.0 when total is 0).
  static double percentage(int present, int total) {
    if (total <= 0) return 0.0;
    final raw = (present.clamp(0, total) / total) * 100.0;
    return (raw * 10).round() / 10.0;
  }

  /// Short factual summary line for a subject or overall card.
  static String summaryText(int present, int total) {
    if (total <= 0) return 'No classes recorded yet';
    final absent = (total - present).clamp(0, total);
    return '$present present · $absent absent · $total total';
  }
}
