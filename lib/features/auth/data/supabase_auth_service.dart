import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/supabase/supabase_service.dart';

/// User profile & resolved roles from Supabase.
class CollegeSessionUser {
  final String id;
  final String email;
  final String fullName;
  final List<String> roles;
  final String? rollNumber;
  final String? department;
  final int? semester;
  final String? avatarUrl;

  const CollegeSessionUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.roles,
    this.rollNumber,
    this.department,
    this.semester,
    this.avatarUrl,
  });

  bool hasRole(String roleKey) => roles.contains(roleKey);
  bool get isAdmin => hasRole('admin');
  bool get isFaculty => hasRole('faculty') || hasRole('hod');
  bool get isStudent => hasRole('student') || roles.isEmpty;

  String get primaryRole {
    if (isAdmin) return 'admin';
    if (hasRole('hod')) return 'hod';
    if (hasRole('faculty')) return 'faculty';
    if (hasRole('accountant')) return 'accountant';
    if (hasRole('librarian')) return 'librarian';
    return 'student';
  }
}

/// Supabase Auth wrapper supporting Email + Google Sign-In.
///
/// Security invariant: roles are ALWAYS read from `public.user_roles` on the
/// server, never from client metadata.
class SupabaseAuthService {
  SupabaseAuthService({SupabaseClient? client})
    : _client = client ?? SupabaseService.client;

  final SupabaseClient? _client;

  User? get currentUser => _client?.auth.currentUser;
  Stream<AuthState>? get authChanges => _client?.auth.onAuthStateChange;

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final c = _requireClient();
    return c.auth.signInWithPassword(email: email.trim(), password: password);
  }

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final c = _requireClient();
    return c.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );
  }

  Future<void> sendPasswordReset(String email) async {
    final c = _requireClient();
    await c.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: SupabaseConfig.redirectUrl,
    );
  }

  /// Launches Supabase OAuth flow for Google Sign-In (works on Android, iOS, Web).
  Future<bool> signInWithGoogle() async {
    final c = _requireClient();
    return c.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : SupabaseConfig.redirectUrl,
    );
  }

  Future<void> signOut({SignOutScope scope = SignOutScope.local}) async {
    await _client?.auth.signOut(scope: scope);
  }

  /// Maps auth failures to generic, user-safe messages that never reveal
  /// whether an email address is registered (prevents user enumeration).
  static String friendlyErrorMessage(Object error) {
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login') ||
          msg.contains('invalid credentials') ||
          msg.contains('user not found') ||
          msg.contains('email not found')) {
        return 'Invalid email or password. Please try again.';
      }
      if (msg.contains('rate limit') || msg.contains('too many')) {
        return 'Too many attempts. Please wait a minute and try again.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Please verify your email from the link we sent you.';
      }
      if (msg.contains('expired') || msg.contains('invalid token')) {
        return 'This link or code has expired. Request a new one.';
      }
    }
    return 'Could not complete sign-in right now. Check your connection and try again.';
  }

  /// Resolves the signed-in user's profile and server-assigned roles.
  /// Returns `null` when signed out or unreachable (fail-closed).
  Future<CollegeSessionUser?> fetchCurrentSessionUser() async {
    final c = _client;
    final user = c?.auth.currentUser;
    if (c == null || user == null) return null;

    try {
      final profile = await c
          .from(CollegeTables.profiles)
          .select(
            'id, full_name, email, roll_number, department, semester, avatar_url',
          )
          .eq('id', user.id)
          .maybeSingle();

      final roleRows = await c
          .from(CollegeTables.userRoles)
          .select('role_key')
          .eq('user_id', user.id);

      final roles = (roleRows as List<dynamic>)
          .map((row) => row['role_key'] as String)
          .toList(growable: false);

      return CollegeSessionUser(
        id: user.id,
        email: (profile?['email'] as String?) ?? user.email ?? '',
        fullName: (profile?['full_name'] as String?)?.isNotEmpty == true
            ? profile!['full_name'] as String
            : (user.userMetadata?['full_name'] as String?) ??
                  user.email?.split('@').first ??
                  'Student',
        roles: roles.isEmpty ? const ['student'] : roles,
        rollNumber: profile?['roll_number'] as String?,
        department: profile?['department'] as String?,
        semester: profile?['semester'] as int?,
        avatarUrl: profile?['avatar_url'] as String?,
      );
    } catch (error) {
      debugPrint('fetchCurrentSessionUser failed: $error');
      return null;
    }
  }

  /// Updates safe self-editable profile fields (never role/id/email).
  Future<void> updateProfile({
    String? fullName,
    String? phone,
    String? department,
    int? semester,
  }) async {
    final c = _requireClient();
    final uid = c.auth.currentUser?.id;
    if (uid == null) {
      throw StateError('You must be signed in to update your profile.');
    }

    final payload = <String, dynamic>{};
    if (fullName != null) payload['full_name'] = fullName.trim();
    if (phone != null) payload['phone'] = phone.trim();
    if (department != null) payload['department'] = department.trim();
    if (semester != null) payload['semester'] = semester;
    if (payload.isEmpty) return;

    await c.from(CollegeTables.profiles).update(payload).eq('id', uid);
  }

  SupabaseClient _requireClient() {
    final c = _client;
    if (c == null) {
      throw StateError(
        'Supabase is not configured. Pass SUPABASE_URL and SUPABASE_ANON_KEY with --dart-define.',
      );
    }
    return c;
  }
}
