import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_service.dart';
import '../domain/user_role.dart';
import 'supabase_auth_service.dart';

class AuthService {
  AuthService({SupabaseAuthService? auth})
    : _auth = auth ?? SupabaseAuthService();

  final SupabaseAuthService _auth;

  User? get currentUser => _auth.currentUser;

  static AuthService? tryCreate() =>
      SupabaseService.client == null ? null : AuthService();

  Future<UserRole?> currentRole() async {
    final sessionUser = await _auth.fetchCurrentSessionUser();
    if (sessionUser == null) return null;

    final role = roleForCollegeRole(sessionUser.primaryRole);
    if (role == null) {
      await _auth.signOut().timeout(const Duration(seconds: 15));
      throw StateError('The signed-in account has an unsupported role.');
    }
    return role;
  }

  static UserRole? roleForCollegeRole(String role) => switch (role) {
    'student' => UserRole.farmer,
    'faculty' || 'hod' => UserRole.staff,
    'admin' => UserRole.admin,
    _ => null,
  };

  Future<void> signOut() =>
      _auth.signOut().timeout(const Duration(seconds: 15));
}
