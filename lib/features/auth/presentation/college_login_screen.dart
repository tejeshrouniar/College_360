import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/college_ui.dart';
import '../data/supabase_auth_service.dart';

/// Production-safe College 360 sign-in screen (Email/Password + Google OAuth).
///
/// Security invariants:
/// - Real sign-in NEVER lets users choose or pass a role from the client.
///   Roles (`student`, `faculty`, `admin`, custom) are resolved from Supabase
///   `public.user_roles`.
/// - Offline preview lets users inspect Student, Faculty, or Admin views
///   locally without touching live auth or bypassing RLS.
class CollegeLoginScreen extends StatefulWidget {
  final ValueChanged<CollegeSessionUser> onSignedIn;
  final VoidCallback onContinueOffline;
  final ValueChanged<String>? onPreviewRoleSelected;
  final SupabaseAuthService? authService;

  const CollegeLoginScreen({
    super.key,
    required this.onSignedIn,
    required this.onContinueOffline,
    this.onPreviewRoleSelected,
    this.authService,
  });

  @override
  State<CollegeLoginScreen> createState() => _CollegeLoginScreenState();
}

class _CollegeLoginScreenState extends State<CollegeLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final SupabaseAuthService _auth;
  bool _isSignUp = false;
  bool _busy = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? SupabaseAuthService();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      if (_isSignUp) {
        final res = await _auth.signUpWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
          fullName: _nameController.text,
        );
        if (res.session == null) {
          if (!mounted) return;
          setState(() {
            _infoMessage =
                'Account created. Check your email for a confirmation link before signing in.';
            _isSignUp = false;
            _busy = false;
          });
          return;
        }
      } else {
        await _auth.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }

      final sessionUser = await _auth.fetchCurrentSessionUser();
      if (!mounted) return;
      if (sessionUser == null) {
        setState(() {
          _errorMessage =
              'Signed in, but could not load your campus profile. Please try again.';
          _busy = false;
        });
        return;
      }
      widget.onSignedIn(sessionUser);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = SupabaseAuthService.friendlyErrorMessage(error);
        _busy = false;
      });
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _busy = true;
      _errorMessage = null;
      _infoMessage = null;
    });
    try {
      await _auth.signInWithGoogle();
      if (!mounted) return;
      setState(() {
        _infoMessage = 'Complete Google sign-in in your browser to continue.';
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = SupabaseAuthService.friendlyErrorMessage(error);
        _busy = false;
      });
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _errorMessage =
            'Enter your email address first to receive a reset link.';
        _infoMessage = null;
      });
      return;
    }

    setState(() {
      _busy = true;
      _errorMessage = null;
      _infoMessage = null;
    });
    try {
      await _auth.sendPasswordReset(email);
    } catch (_) {
      // Avoid revealing whether the email exists.
    }
    if (!mounted) return;
    setState(() {
      _infoMessage =
          'If an account exists for that email, a reset link has been sent.';
      _busy = false;
    });
  }

  void _previewRole(String role) {
    if (widget.onPreviewRoleSelected != null) {
      widget.onPreviewRoleSelected!(role);
    } else {
      widget.onContinueOffline();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = CollegeColors.of(context);
    final supabaseReady = SupabaseService.isAvailable;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          Icons.school_rounded,
                          color: scheme.onPrimary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'COLLEGE 360',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                                color: scheme.primary,
                              ),
                            ),
                            Text(
                              _isSignUp ? 'Create account' : 'Sign in',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Single campus sign-in for students, faculty, and administrators. '
                    'Your role is loaded automatically from your institution account.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  if (!supabaseReady) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: c.warningBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: c.warningFg.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, size: 18, color: c.warningFg),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Offline preview build: Supabase keys are not passed via --dart-define. Use the preview buttons below to explore each portal.',
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_errorMessage != null) ...[
                    CollegeErrorBanner(
                      title: 'Sign-in issue',
                      message: _errorMessage!,
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_infoMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: c.successBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: c.successFg.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        _infoMessage!,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: c.successFg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_isSignUp) ...[
                            TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              decoration: const InputDecoration(
                                labelText: 'Full name',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                              validator: (v) {
                                if (_isSignUp &&
                                    (v == null || v.trim().length < 2)) {
                                  return 'Enter your full name';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'College email',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: (v) {
                              final val = (v ?? '').trim();
                              if (val.isEmpty || !val.contains('@')) {
                                return 'Enter a valid email address';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: _isSignUp
                                ? const [AutofillHints.newPassword]
                                : const [AutofillHints.password],
                            onFieldSubmitted: (_) =>
                                supabaseReady && !_busy ? _submitEmail() : null,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon:
                                  const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (v) {
                              if ((v ?? '').length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),
                          if (!_isSignUp)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: supabaseReady && !_busy
                                    ? _forgotPassword
                                    : null,
                                child: const Text('Forgot password?'),
                              ),
                            )
                          else
                            const SizedBox(height: 16),
                          CollegeOneLineButton(
                            label: _busy
                                ? 'Please wait…'
                                : (_isSignUp ? 'Create account' : 'Sign in'),
                            onPressed:
                                supabaseReady && !_busy ? _submitEmail : null,
                          ),
                          const SizedBox(height: 10),
                          CollegeOneLineButton(
                            label: 'Continue with Google',
                            icon: Icons.login_rounded,
                            outlined: true,
                            onPressed: supabaseReady && !_busy
                                ? _signInWithGoogle
                                : null,
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _isSignUp = !_isSignUp;
                                    _errorMessage = null;
                                    _infoMessage = null;
                                  }),
                            child: Text(
                              _isSignUp
                                  ? 'Already have an account? Sign in'
                                  : 'New here? Create an account',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!supabaseReady) ...[
                    const SizedBox(height: 18),
                    Text(
                      'OFFLINE PREVIEW (NO BACKEND CONNECTED)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _busy ? null : widget.onContinueOffline,
                      icon: const Icon(Icons.offline_bolt_outlined, size: 17),
                      label: const Text('Continue in offline preview'),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.school_outlined, size: 16),
                          label: const Text('Student'),
                          onPressed:
                              _busy ? null : () => _previewRole('student'),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.badge_outlined, size: 16),
                          label: const Text('Faculty'),
                          onPressed:
                              _busy ? null : () => _previewRole('faculty'),
                        ),
                        ActionChip(
                          avatar: const Icon(
                            Icons.admin_panel_settings_outlined,
                            size: 16,
                          ),
                          label: const Text('Admin'),
                          onPressed: _busy ? null : () => _previewRole('admin'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
