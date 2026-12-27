import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../data/supabase_auth_service.dart';
import '../domain/user_role.dart';
import 'college_login_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.onLoginSuccess, this.onContinueOffline});

  final ValueChanged<UserRole>? onLoginSuccess;
  final VoidCallback? onContinueOffline;

  @override
  Widget build(BuildContext context) => CollegeLoginScreen(
    authService: SupabaseAuthService(),
    onSignedIn: (user) {
      final role = AuthService.roleForCollegeRole(user.primaryRole);
      if (role == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This account cannot access the selected portal.'),
          ),
        );
        return;
      }
      onLoginSuccess?.call(role);
    },
    onContinueOffline: onContinueOffline ?? () {},
  );
}
