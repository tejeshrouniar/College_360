import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme/app_theme.dart';
import 'core/settings/app_preferences.dart';
import 'core/supabase/supabase_service.dart';
import 'core/widgets/practice_banner.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/data/supabase_auth_service.dart';
import 'features/auth/presentation/college_login_screen.dart';
import 'features/college_home/presentation/college_home_screen.dart';
import 'features/visit/data/visit_plan_store.dart';
import 'features/visit/presentation/visit_planner_screen.dart';
import 'features/issues/data/issue_notebook_store.dart';
import 'features/issues/presentation/issue_notebook_screen.dart';

import 'features/auth/domain/user_role.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/booking/presentation/booking_screen.dart';
import 'features/queue/presentation/track_queue_screen.dart';
import 'features/procurement/presentation/procurement_screen.dart';
import 'features/market/data/market_price_repository.dart';
import 'features/market/presentation/market_price_screen.dart';
import 'features/payment/presentation/payment_screen.dart';
import 'features/staff/presentation/staff_dashboard_screen.dart';
import 'features/driver/presentation/driver_dashboard_screen.dart';
import 'features/admin/presentation/admin_dashboard_screen.dart';
import 'features/ai_chat/data/ai_chat_api.dart';
import 'features/ai_chat/presentation/ai_chat_screen.dart';
import 'features/news/data/farmer_news_api.dart';
import 'features/news/presentation/news_screen.dart';

import 'features/booking/data/booking_repository_impl.dart';
import 'features/booking/data/demo_booking.dart';
import 'features/booking/domain/booking.dart';
import 'features/booking/domain/booking_repository.dart';

import 'features/queue/domain/queue_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Production error boundary: log unexpected widget errors and show a clean fallback.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  ErrorWidget.builder = (details) => Material(
        color: AppTheme.lightTheme().colorScheme.surface,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 40,
                  color: AppTheme.lightTheme().colorScheme.error,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Something went wrong displaying this section.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      );

  await AppPreferences.instance.load();

  // Safe, offline-resilient Supabase bootstrap (configured via --dart-define-from-file=.env.json).
  await SupabaseService.initialize();

  runApp(const College360App());
}

/// Primary College 360 application root.
class College360App extends StatelessWidget {
  final bool showSplash;

  const College360App({super.key, this.showSplash = true});

  // Cached ThemeData instances prevent rebuilding the full theme tree on toggle
  // and eliminate multi-frame ThemeData.lerp jitter.
  static final ThemeData _lightTheme = AppTheme.lightTheme();
  static final ThemeData _darkTheme = AppTheme.darkTheme();

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferences.instance;
    return AppPreferencesScope(
      preferences: preferences,
      child: AnimatedBuilder(
        animation: preferences,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'College 360',
          theme: _lightTheme,
          darkTheme: _darkTheme,
          themeMode: preferences.themeMode,
          themeAnimationStyle: AnimationStyle.noAnimation,
          locale: const Locale('en'),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final scale = media.textScaler.scale(1);
            return MediaQuery(
              data: media.copyWith(
                textScaler: preferences.largeText && scale < 1.25
                    ? const TextScaler.linear(1.25)
                    : media.textScaler,
              ),
              child: child!,
            );
          },
          home: showSplash
              ? const CollegeSplashScreen()
              : const CollegeAuthGate(),
        ),
      ),
    );
  }
}

/// Crisp 2.2-second branded launch splash screen matching the ITM Crimson Maroon
/// logo (`assets/images/college360_logo.png`), transitioning cleanly into Auth.
class CollegeSplashScreen extends StatefulWidget {
  final Duration duration;

  const CollegeSplashScreen({
    super.key,
    this.duration = const Duration(milliseconds: 2200),
  });

  @override
  State<CollegeSplashScreen> createState() => _CollegeSplashScreenState();
}

class _CollegeSplashScreenState extends State<CollegeSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
    _navTimer = Timer(widget.duration, _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) == true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration:
            reduce ? Duration.zero : const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const CollegeAuthGate(),
        transitionsBuilder: (_, animation, _, child) =>
            reduce ? child : FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.burgundyPrimary,
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/images/college360_logo.png',
                      width: 132,
                      height: 132,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'COLLEGE 360',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your unified campus companion',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    width: 110,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: const LinearProgressIndicator(
                        minHeight: 3,
                        backgroundColor: Color(0x44FFFFFF),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFFE0B45A),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Restores the Supabase session (including Google OAuth callbacks) and routes
/// signed-in users into the 4-tab `CollegeHomeScreen`.
class CollegeAuthGate extends StatefulWidget {
  const CollegeAuthGate({super.key});

  @override
  State<CollegeAuthGate> createState() => _CollegeAuthGateState();
}

class _CollegeAuthGateState extends State<CollegeAuthGate> {
  final SupabaseAuthService _auth = SupabaseAuthService();
  StreamSubscription<AuthState>? _authSub;

  CollegeSessionUser? _user;
  bool _offlinePreview = false;
  String _previewRole = 'student';
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
    _authSub = _auth.authChanges?.listen((event) {
      if (event.event == AuthChangeEvent.signedIn ||
          event.event == AuthChangeEvent.tokenRefreshed) {
        _restoreSession();
      } else if (event.event == AuthChangeEvent.signedOut) {
        if (!mounted) return;
        setState(() {
          _user = null;
          _offlinePreview = false;
          _restoring = false;
        });
      }
    });
  }

  Future<void> _restoreSession() async {
    final sessionUser = await _auth.fetchCurrentSessionUser();
    if (!mounted) return;
    setState(() {
      _user = sessionUser;
      if (sessionUser != null) _offlinePreview = false;
      _restoring = false;
    });
  }

  Future<void> _signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not sign out right now. Please try again.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _user = null;
      _offlinePreview = false;
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_user == null && !_offlinePreview) {
      return CollegeLoginScreen(
        authService: _auth,
        onSignedIn: (user) => setState(() {
          _user = user;
          _offlinePreview = false;
        }),
        onContinueOffline: () => setState(() {
          _previewRole = 'student';
          _offlinePreview = true;
        }),
        onPreviewRoleSelected: (role) => setState(() {
          _previewRole = role;
          _offlinePreview = true;
        }),
      );
    }

    final user = _user;
    final activeRole = user?.primaryRole ?? _previewRole;
    final defaultName = switch (activeRole) {
      'admin' => 'Campus Admin',
      'faculty' => 'Dr. Meera Nair',
      _ => 'Student',
    };
    return CollegeHomeScreen(
      key: ValueKey(user?.id ?? 'offline-$activeRole'),
      userRole: activeRole,
      userName: user?.fullName ?? defaultName,
      userEmail: user?.email,
      onLogout: _signOut,
    );
  }
}

class KrishiQueueApp extends StatelessWidget {
  const KrishiQueueApp({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferences.instance;
    return AppPreferencesScope(
      preferences: preferences,
      child: AnimatedBuilder(
        animation: preferences,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Krishi Queue',
          theme: AppTheme.lightTheme(),
          locale: Locale(preferences.hindi ? 'hi' : 'en'),
          supportedLocales: const [Locale('hi'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            // Respect device accessibility settings; the app toggle adds a larger
            // minimum without reducing the user's chosen system text size.
            final scale = media.textScaler.scale(1);
            return MediaQuery(
              data: media.copyWith(
                textScaler: preferences.largeText && scale < 1.25
                    ? const TextScaler.linear(1.25)
                    : media.textScaler,
              ),
              child: child!,
            );
          },
          home: const AuthGate(),
        ),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  UserRole? _role;
  bool _restoring = true;
  bool _guest = false;
  AuthService? _authService;
  int _sessionGeneration = 0;
  final Map<String, VisitPlanStore> _visitStores = {};
  final Map<String, IssueNotebookStore> _issueStores = {};

  late BookingRepository _bookingRepository;
  late final MarketPriceRepositoryImpl _marketPriceRepository;
  late final GeminiAiChatApi _aiChatApi;
  late final FarmerNewsApi _farmerNewsApi;

  @override
  void initState() {
    super.initState();

    _bookingRepository = BookingRepositoryImpl(demoBooking);
    _marketPriceRepository = MarketPriceRepositoryImpl();
    _aiChatApi = GeminiAiChatApi();
    _farmerNewsApi = FarmerNewsApi();
    _authService = AuthService.tryCreate();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final generation = _sessionGeneration;
    UserRole? role;
    try {
      role = await _authService?.currentRole();
    } catch (_) {
      // Offline help remains available when a cached session needs refreshing.
    }
    if (mounted && generation == _sessionGeneration && !_guest) {
      setState(() {
        _role = role;
        _restoring = false;
      });
    }
  }

  @override
  void dispose() {
    _marketPriceRepository.dispose();
    _aiChatApi.dispose();
    _farmerNewsApi.dispose();
    super.dispose();
  }

  VisitPlanStore get _planStore {
    final owner = _guest ? 'guest' : (_authService?.currentUser?.id ?? 'guest');
    return _visitStores.putIfAbsent(owner, () => VisitPlanStore(owner: owner));
  }

  IssueNotebookStore get _issueStore {
    final owner = _guest ? 'guest' : (_authService?.currentUser?.id ?? 'guest');
    return _issueStores.putIfAbsent(
      owner,
      () => IssueNotebookStore(owner: owner),
    );
  }

  void _openIssues() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => IssueNotebookScreen(store: _issueStore),
      ),
    );
  }

  void _continueOffline() => setState(() {
    _sessionGeneration++;
    _guest = true;
    _role = UserRole.farmer;
    _restoring = false;
  });

  void _openPlan() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisitPlannerScreen(store: _planStore),
      ),
    );
  }

  void _handleLoginSuccess(UserRole role) {
    _sessionGeneration++;
    _authService ??= AuthService.tryCreate();
    setState(() {
      _role = role;
      _guest = false;
      _bookingRepository = BookingRepositoryImpl(demoBooking);
    });
  }

  Future<void> _logout() async {
    _sessionGeneration++;
    try {
      await _authService?.signOut();
    } catch (_) {
      if (!mounted) return;
      final p = AppPreferences.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            p.text(
              'Could not sign out. Please try again before sharing this phone.',
              'साइन आउट नहीं हो सका। फ़ोन देने से पहले फिर कोशिश करें।',
            ),
          ),
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _role = null;
      _guest = false;
      _bookingRepository = BookingRepositoryImpl(demoBooking);
    });
  }

  void _openBooking() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticePage(
          child: BookingScreen(
            repository: _bookingRepository,
            marketPriceRepository: _marketPriceRepository,
            onBookingConfirmed: _openToken,
          ),
        ),
      ),
    );
  }

  void _openToken() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            PracticePage(child: TokenScreen(repository: _bookingRepository)),
      ),
    );
  }

  void _openTrackQueue() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticePage(
          child: TrackQueueScreen(repository: _bookingRepository),
        ),
      ),
    );
  }

  void _openMarketPrice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MarketPriceScreen(repository: _marketPriceRepository),
      ),
    );
  }

  void _openPayment() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            PracticePage(child: PaymentScreen(repository: _bookingRepository)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = _role;

    if (_restoring) {
      final p = AppPreferences.of(context);
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text(p.text('Opening Krishi Queue…', 'कृषि क्यू खुल रहा है…')),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _continueOffline,
                  child: Text(
                    p.text('Use offline help now', 'अभी ऑफलाइन सहायता खोलें'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (role == null) {
      return LoginScreen(
        onLoginSuccess: _handleLoginSuccess,
        onContinueOffline: _continueOffline,
      );
    }

    switch (role) {
      case UserRole.farmer:
        return HomeScreen(
          key: ValueKey(_guest ? 'guest' : _authService?.currentUser?.id),
          repository: _bookingRepository,
          onBookSlot: _openBooking,
          onTokenTap: _openToken,
          onTrackQueueTap: _openTrackQueue,
          onMarketPriceTap: _openMarketPrice,
          onPaymentTap: _openPayment,
          newsScreen: NewsScreen(api: _farmerNewsApi),
          chatScreen: AiChatScreen(
            bookingRepository: _bookingRepository,
            marketPriceRepository: _marketPriceRepository,
            api: _aiChatApi,
          ),
          onLogout: _logout,
          onPlanVisit: _openPlan,
          onIssuesTap: _openIssues,
          issueStore: _issueStore,
          onClearIssueNotes: () => _issueStore.clear(),
          onClearLocalData: () => _planStore.clear(),
        );

      case UserRole.staff:
        return PracticePage(
          child: StaffDashboardScreen(
            repository: _bookingRepository,
            onLogout: _logout,
          ),
        );

      case UserRole.driver:
        return PracticePage(
          child: DriverDashboardScreen(
            repository: _bookingRepository,
            onLogout: _logout,
          ),
        );

      case UserRole.admin:
        return PracticePage(
          child: AdminDashboardScreen(
            repository: _bookingRepository,
            onLogout: _logout,
          ),
        );
    }
  }
}

class TokenScreen extends StatefulWidget {
  final BookingRepository repository;

  const TokenScreen({super.key, required this.repository});

  @override
  State<TokenScreen> createState() => _TokenScreenState();
}

class _TokenScreenState extends State<TokenScreen> {
  late final BookingRepository _repository;

  Booking? booking;

  @override
  void initState() {
    super.initState();

    _repository = widget.repository;

    _loadBooking();
  }

  Future<void> _loadBooking() async {
    final loadedBooking = await _repository.getBooking();

    if (!mounted) {
      return;
    }

    setState(() {
      booking = loadedBooking;
    });
  }

  Future<void> _advanceQueue() async {
    final currentBooking = booking;

    if (currentBooking == null) {
      return;
    }

    final updatedQueue = QueueEngine.advanceQueue(currentBooking.queueState);

    final updatedBooking = currentBooking.copyWith(queueState: updatedQueue);

    final savedBooking = await _repository.updateBooking(updatedBooking);

    if (!mounted) {
      return;
    }

    setState(() {
      booking = savedBooking;
    });
  }

  void _openProcurement() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            PracticePage(child: ProcurementScreen(repository: _repository)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentBooking = booking;

    if (currentBooking == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final queue = currentBooking.queueState;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Token',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadBooking,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Text(
                    'PRACTICE TOKEN · NOT VALID FOR PROCUREMENT',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    queue.token,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: QrImageView(
                      data: 'KRISHI-QUEUE-PRACTICE-NOT-VALID:${queue.token}',
                      size: 190,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Queue',
                    value: '#${queue.queuePosition}',
                    icon: Icons.people_alt_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'ETA',
                    value: '${queue.estimatedWaitMinutes} min',
                    icon: Icons.access_time_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.storefront_outlined,
                      label: 'Centre',
                      value: queue.centre,
                    ),
                    _InfoRow(
                      icon: Icons.grass_outlined,
                      label: 'Crop',
                      value: queue.crop,
                    ),
                    _InfoRow(
                      icon: Icons.scale_outlined,
                      label: 'Quantity',
                      value: '${queue.quantityQuintals} Quintals',
                    ),
                    _InfoRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Date',
                      value: queue.deliveryDate,
                    ),
                    _InfoRow(
                      icon: Icons.access_time_outlined,
                      label: 'Slot',
                      value: queue.slot,
                      isLast: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: InkWell(
                onTap: _openProcurement,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.timeline_rounded,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Procurement Status',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Gate → Weighing → Quality → Billing → Payment',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _advanceQueue,
              icon: const Icon(Icons.fast_forward_rounded),
              label: const Text('Simulate Queue Movement'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.primaryGreen, size: 21),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 13),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.textSecondary),
          const SizedBox(width: 11),
          SizedBox(
            width: 75,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
