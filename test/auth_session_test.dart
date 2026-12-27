import 'package:flutter_test/flutter_test.dart';
import 'package:college_360/features/auth/data/auth_service.dart';
import 'package:college_360/features/auth/domain/user_role.dart';

void main() {
  test('maps Supabase campus roles to legacy portal roles', () {
    expect(AuthService.roleForCollegeRole('student'), UserRole.farmer);
    expect(AuthService.roleForCollegeRole('faculty'), UserRole.staff);
    expect(AuthService.roleForCollegeRole('hod'), UserRole.staff);
    expect(AuthService.roleForCollegeRole('admin'), UserRole.admin);
  });

  test('unknown Supabase roles fail closed', () {
    expect(AuthService.roleForCollegeRole('accountant'), isNull);
    expect(AuthService.roleForCollegeRole('ADMIN'), isNull);
  });
}
