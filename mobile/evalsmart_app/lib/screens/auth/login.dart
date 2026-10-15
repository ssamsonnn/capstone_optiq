import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'mobile_login_view.dart';
import 'optiq_look_aperture.dart';

import 'package:google_fonts/google_fonts.dart';

import 'package:evalsmart_app/services/auth_service.dart';

import 'package:evalsmart_app/screens/auth/register.dart';

import 'package:evalsmart_app/screens/auth/forgot_password.dart';

import 'package:evalsmart_app/screens/admin/admin_dashboard.dart';

import 'package:evalsmart_app/screens/admission/osas_dashboard.dart';

import 'package:evalsmart_app/screens/department/dept_dashboard.dart';

import 'package:evalsmart_app/screens/student/student_dashboard.dart';

import 'package:evalsmart_app/screens/instructor/instructor_dashboard.dart';

import 'package:evalsmart_app/screens/applicant/applicant_dashboard.dart';

class LoginScreen extends StatefulWidget {

  const LoginScreen({super.key});

  @override

  State<LoginScreen> createState() => _LoginScreenState();

}

class _LoginScreenState extends State<LoginScreen> {

  static const Color blue = Color(0xFF108CF7);

  static const Color deepBlue = Color(0xFF183D69);

  static const Color bodyBlue = Color(0xFF45617E);

  static const Color borderBlue = Color(0xFFB9DBFF);

  static const Color pageBg = Color(0xFFF3F8FF);

  final TextEditingController _usernameController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;

  bool _obscurePassword = true;

  bool _rememberMe = false;

  _LoginSide _side = _LoginSide.login;

  bool _photosPaused = false;

  bool _introComplete = false;
  bool _showIntroLogo = false;
  bool _showIntroButton = false;
  bool _introRevealScheduled = false;
  Timer? _introRevealTimer;
  bool _showScannerCorners = false;

  bool _showFormContent = false;

  String? _errorMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // On web, show the slideshow first. Reveal the logo only after the
    // background has had a moment to settle.
    if (!kIsWeb || _introComplete || _introRevealScheduled) return;
    _introRevealScheduled = true;

    if (MediaQuery.of(context).disableAnimations) {
      _showIntroLogo = true;
      _showIntroButton = true;
      return;
    }

    _introRevealTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted && !_introComplete) {
        setState(() => _showIntroLogo = true);
      }
    });
  }

  @override

  void dispose() {
    _introRevealTimer?.cancel();

    _usernameController.dispose();

    _passwordController.dispose();

    super.dispose();

  }

  Future<void> _handleLogin() async {

    if (_isLoading) return;

    final username = _usernameController.text.trim();

    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {

      setState(() {

        _errorMessage =

            'Please enter your username/student email and password.';

      });

      return;

    }

    setState(() {

      _isLoading = true;

      _errorMessage = null;

    });

    try {

      final result = await AuthService.login(username, password);

      if (!mounted) return;

      final role = result['role']?.toString().trim().toUpperCase();

      final resultUsername = result['username']?.toString() ?? username;

      final displayName = result['display_name']?.toString().trim() ?? '';

      final studentNumber =

          result['student_number']?.toString().trim() ?? '';

      final schoolEmail = result['school_email']?.toString().trim() ?? '';

      final accessToken = result['access']?.toString() ?? '';

      if (accessToken.isEmpty) {

        setState(() {

          _errorMessage =

              'Login failed. Access token was not received.';

        });

        return;

      }

      Widget destination;

      if (role == 'ADMIN') {

        destination = AdminDashboard(

          username: resultUsername,

          token: accessToken,

        );

      } else if (role == 'OSAS') {

        destination = OsasDashboard(

          username: resultUsername,

          token: accessToken,

        );

      } else if (role == 'DEPT_HEAD') {

        destination = DeptDashboard(

          username: resultUsername,

          token: accessToken,

        );

      } else if (role == 'INSTRUCTOR') {

        destination = InstructorDashboard(

          username: resultUsername,

          token: accessToken,

        );

      } else if (role == 'STUDENT') {

        destination = StudentDashboard(

          username: displayName.isNotEmpty

              ? displayName

              : resultUsername,

          token: accessToken,

          studentNumber: studentNumber,

          schoolEmail: schoolEmail,

        );

      } else if (role == 'APPLICANT') {

        destination = ApplicantDashboard(

          username: resultUsername,

          token: accessToken,

        );

      } else {

        setState(() {

          _errorMessage =

              'This account does not have an available dashboard yet.';

        });

        return;

      }

      if (!mounted) return;

      Navigator.pushReplacement(

        context,

        MaterialPageRoute(builder: (_) => destination),

      );

    } catch (e) {

      if (!mounted) return;

      final error = e.toString().toLowerCase();

      String message;

      if (error.contains('no active account') ||

          error.contains('invalid username') ||

          error.contains('invalid credentials') ||

          error.contains('unauthorized') ||

          error.contains('401')) {

        message = 'Invalid username or password.';

      } else if (error.contains('too many sign-in attempts')) {

        message = e.toString().replaceFirst('Exception: ', '');

      } else if (error.contains('failed to fetch') ||

          error.contains('clientfailed') ||

          error.contains('clientexception') ||

          error.contains('xmlhttprequest') ||

          error.contains('socketexception') ||

          error.contains('connection refused') ||

          error.contains('network')) {

        message =

            'Unable to connect to the server. Please try again later.';

      } else {

        message = 'Login failed. Please try again.';

      }

      setState(() {

        _errorMessage = message;

      });

    } finally {

      if (mounted) {

        setState(() {

          _isLoading = false;

        });

      }

    }

  }

  Future<void> _startLoginTransition() async {

    if (_introComplete) return;

    _introRevealTimer?.cancel();

    setState(() {

      _introComplete = true;

      _side = _LoginSide.login;

      _showScannerCorners = false;

      _showFormContent = false;

    });

    if (!mounted) return;

    if (MediaQuery.of(context).disableAnimations) {

      setState(() {

        _showScannerCorners = true;

        _showFormContent = true;

      });

      return;

    }

    // Let the diagonal transition settle before the scanner appears.

    await Future<void>.delayed(const Duration(milliseconds: 1650));
    if (!mounted) return;
    setState(() => _showScannerCorners = true);

    // Give the scanner corners time to flash and settle before the form enters.

    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (!mounted) return;
    setState(() => _showFormContent = true);

  }

  Duration get _motionDuration => MediaQuery.of(context).disableAnimations

      ? Duration.zero

      : const Duration(milliseconds: 1650);

  void _selectSide(_LoginSide side) {

    if (_side == side) return;

    if (side != _LoginSide.login) FocusScope.of(context).unfocus();

    setState(() => _side = side);

  }

  @override

  Widget build(BuildContext context) {

    // Native phones and tablets have their own sign-in flow at any orientation.

    if (!kIsWeb &&

        (defaultTargetPlatform == TargetPlatform.android ||

            defaultTargetPlatform == TargetPlatform.iOS)) {

      return MobileLoginView(

        usernameController: _usernameController,

        passwordController: _passwordController,

        isLoading: _isLoading,

        obscurePassword: _obscurePassword,

        errorMessage: _errorMessage,

        onTogglePassword: () =>

            setState(() => _obscurePassword = !_obscurePassword),

        onLogin: _handleLogin,

        onForgotPassword: () => Navigator.of(context).push(MaterialPageRoute(

          builder: (_) => ForgotPasswordScreen(

            initialIdentifier: _usernameController.text.trim(),

          ),

        )),

        onRegister: () => Navigator.of(context).push(MaterialPageRoute(

          builder: (_) => const RegisterScreen(),

        )),

      );

    }

    return Scaffold(

      backgroundColor: pageBg,

      body: Stack(

        fit: StackFit.expand,

        children: [

          // Keep the base surface identical to the right panel so no

          // differently-colored triangle shows through the diagonal seam.

          const Positioned.fill(

            child: ColoredBox(color: Color(0xFFD8E9F8)),

          ),

          SafeArea(

            child: LayoutBuilder(

              builder: (context, constraints) {

                final desktop = constraints.maxWidth >= 1000;

                return Stack(

                  fit: StackFit.expand,

                  children: [

                    desktop ? _buildDesktop() : _buildMobile(),

                    if (kIsWeb && !_introComplete) _buildFullScreenIntro(),

                  ],

                );

              },

            ),

          ),

        ],

      ),

    );

  }

  void _onIntroWordmarkComplete() {
    if (!mounted || _introComplete || _showIntroButton) return;
    setState(() => _showIntroButton = true);
  }

  Widget _buildFullScreenIntro() {

    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Positioned.fill(

      child: Material(

        color: Colors.transparent,

        child: Stack(

          fit: StackFit.expand,

          children: [

            // Keep the existing slideshow on the opening screen.

            _LoginPhotoSlideshow(active: !_photosPaused),

            const DecoratedBox(

              decoration: BoxDecoration(

                gradient: LinearGradient(

                  begin: Alignment.topLeft,

                  end: Alignment.bottomRight,

                  colors: [

                    Color(0xBB10365B),

                    Color(0x77175486),

                    Color(0xD40B3158),

                  ],

                ),

              ),

            ),

            Builder(
              builder: (context) {
                final screenWidth = MediaQuery.of(context).size.width;
                final introFontSize = (screenWidth * 0.075)
                    .clamp(38.0, 92.0)
                    .toDouble();
                final introMarkSize = (screenWidth * 0.085)
                    .clamp(44.0, 98.0)
                    .toDouble();

                return SizedBox.expand(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Center the aperture independently from the button so
                      // its first frame is exactly at screen center.
                      Center(
                        child: IgnorePointer(
                          ignoring: !_showIntroLogo,
                          child: AnimatedOpacity(
                            opacity: _showIntroLogo ? 1.0 : 0.0,
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 850),
                            curve: Curves.easeInOutCubic,
                            child: _buildWordmark(
                              fontSize: introFontSize,
                              markSize: introMarkSize,
                              color: Colors.white,
                              animate: _showIntroLogo,
                              onAnimationComplete: _onIntroWordmarkComplete,
                            ),
                          ),
                        ),
                      ),
                      // The button fades in only after the full OptiQ mark is built.
                      Align(
                        alignment: Alignment.center,
                        child: Transform.translate(
                          offset: Offset(0, introMarkSize / 2 + 38 + 28),
                          child: AnimatedOpacity(
                            opacity: _showIntroButton ? 1.0 : 0.0,
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 700),
                            curve: Curves.easeOutCubic,
                            child: IgnorePointer(
                              ignoring: !_showIntroButton,
                              child: FilledButton(
                                onPressed: _showIntroButton
                                    ? _startLoginTransition
                                    : null,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF176ACA),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 38,
                                    vertical: 18,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  elevation: 8,
                                  shadowColor: const Color(0x663078BD),
                                ),
                                child: Text(
                                  'Get Started',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

          ],

        ),

      ),

    );

  }

  // The full-screen intro plays the aperture once; panels behind it use the finished mark.
  Widget _buildWordmark({
    required double fontSize,
    required double markSize,
    required Color color,
    bool animate = true,
    bool facingFront = false,
    VoidCallback? onAnimationComplete,
  }) {
    return _OptiqWordmark(
      fontSize: fontSize,
      markSize: markSize,
      color: color,
      reduceMotion: MediaQuery.of(context).disableAnimations,
      playAnimation: animate,
      facingFront: facingFront,
      onAnimationComplete: onAnimationComplete,
    );
  }

  Widget _buildDesktop() {

    final target = _introComplete ? 0.58 : 1.0;

    return LayoutBuilder(

      builder: (context, constraints) => TweenAnimationBuilder<double>(

        tween: Tween<double>(begin: 1.0, end: target),

        duration: _motionDuration,

        curve: Curves.easeInOutCubic,

        builder: (context, fraction, child) {

          final width = constraints.maxWidth;

          final cut = width * 0.18;

          return Stack(

            fit: StackFit.expand,

            children: [

              // Paint the login surface first; the photo owns the diagonal.

              Positioned(

                left: width * fraction,

                right: 0,

                top: 0,

                bottom: 0,

                child: _buildRightPanel(),

              ),

              Positioned(

                left: 0,

                top: 0,

                bottom: 0,

                width: width * fraction,

                child: ClipPath(

                  clipper: _DiagonalClipper(cut: cut),

                  child: _buildPicturePanel(diagonalPadding: cut),

                ),

              ),

              // The small diagonal gap belongs to the right-side selector.

              Positioned(

                left: width * fraction - cut,

                top: 0,

                bottom: 0,

                width: cut,

                child: ClipPath(

                  clipper: const _RightWedgeClipper(),

                  child: GestureDetector(

                    behavior: HitTestBehavior.opaque,

                    onTap: () => _selectSide(_LoginSide.login),

                    child: const ColoredBox(color: Color(0xFFD8E9F8)),

                  ),

                ),

              ),

            ],

          );

        },

      ),

    );

  }

  Widget _buildPicturePanel({

    double diagonalPadding = 0,

    bool mobile = false,

  }) {

    return Stack(

      fit: StackFit.expand,

      children: [

        // Keep the existing background photo treatment and color overlay.

        _LoginPhotoSlideshow(active: !_photosPaused),

        const DecoratedBox(

          decoration: BoxDecoration(

            gradient: LinearGradient(

              begin: Alignment.topLeft,

              end: Alignment.bottomRight,

              colors: [

                Color(0xBB10365B),

                Color(0x77175486),

                Color(0xD40B3158),

              ],

            ),

          ),

        ),

        if (!kIsWeb || _introComplete)
        Center(

          child: Padding(

            padding: EdgeInsets.symmetric(

              horizontal: mobile ? 20 : 36,

              vertical: 24,

            ),

            child: _buildWordmark(

              fontSize: mobile ? 48 : 64,

              markSize: mobile ? 50 : 66,

              color: Colors.white,
              animate: false,
              facingFront: true,

            ),

          ),

        ),

      ],

    );

  }

  Widget _buildRightPanel() {

    return Stack(

      fit: StackFit.expand,

      children: [

        // The base color must stay exactly 0xFFD8E9F8 along the left edge: the
        // diagonal wedge next to the photo is that flat color, so any change
        // there shows up as a triangle. The soft glows below stay on the right
        // side and fade out long before the left edge.
        const ColoredBox(color: Color(0xFFD8E9F8)),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.6, -0.7),
              radius: 0.6,
              colors: [Color(0x80FFFFFF), Color(0x00FFFFFF)],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.55, 0.8),
              radius: 0.6,
              colors: [Color(0x40A9CDEE), Color(0x00A9CDEE)],
            ),
          ),
        ),

        if (_showScannerCorners)

          Positioned.fill(

            child: IgnorePointer(

              child: _ScannerCornerOverlay(

                duration: MediaQuery.of(context).disableAnimations

                    ? Duration.zero

                    : const Duration(milliseconds: 1500),

              ),

            ),

          ),

        // The form is built as soon as the scanner starts (hidden), so the
        // heavy first build/layout/font work is not done on the first frame
        // of the fade. It only becomes visible and clickable when
        // _showFormContent turns on.
        if (_showScannerCorners || _showFormContent)
          LayoutBuilder(

            builder: (context, constraints) => SingleChildScrollView(

              padding: const EdgeInsets.fromLTRB(20, 28, 24, 32),

              child: ConstrainedBox(

                constraints: BoxConstraints(

                  minHeight: (constraints.maxHeight - 60)

                      .clamp(0.0, double.infinity)

                      .toDouble(),

                ),

                child: Center(

                  child: TweenAnimationBuilder<double>(

                    tween: Tween<double>(
                      begin: 0.0,
                      end: _showFormContent ? 1.0 : 0.0,
                    ),

                    duration: MediaQuery.of(context).disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 1200),
                    curve: Curves.easeInOutCubic,
                    builder: (context, value, child) {
                      final progress = value.clamp(0.0, 1.0).toDouble();
                      // `child` is a cached layer (RepaintBoundary), so the fade
                      // only blends one finished picture instead of repainting
                      // the whole form every frame.
                      return IgnorePointer(
                        ignoring: !_showFormContent,
                        child: Transform.translate(
                          offset: Offset(0, (1.0 - progress) * 14),
                          child: Opacity(opacity: progress, child: child),
                        ),
                      );
                    },
                    child: RepaintBoundary(
                      child: _buildGlassCard(child: _buildLoginCard()),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],

    );

  }

  // Subtle frosted-glass panel, same family as the dashboard cards:
  // translucent white, soft blur, light edge, gentle blue shadow.
  // Blur is OFF by default: the panel behind the card is almost flat, so the
  // blur is nearly invisible but costs a lot of frame time in the browser.
  // Set to true to get the real frosted blur back (slower on weak PCs).
  static const bool _glassBlur = false;

  Widget _buildGlassCard({required Widget child, double t = 1.0}) {
    const radius = BorderRadius.all(Radius.circular(28));
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Color.fromARGB((0x1A * t).round(), 0x1E, 0x5A, 0x94),
              blurRadius: 36,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: _maybeBlur(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.fromARGB((0xB3 * t).round(), 255, 255, 255),
                    Color.fromARGB((0x80 * t).round(), 255, 255, 255),
                  ],
                ),
                border: Border.all(
                  color: Color.fromARGB((0xCC * t).round(), 255, 255, 255),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(30, 32, 30, 28),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _maybeBlur({required Widget child}) => _glassBlur
      ? BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: child,
        )
      : child;

  Widget _buildLoginCard() {

    return ConstrainedBox(

      constraints: const BoxConstraints(maxWidth: 360),

      child: AutofillGroup(

        child: Column(

          mainAxisSize: MainAxisSize.min,

          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [

            Text(

              'Welcome back',

              style: GoogleFonts.poppins(

                color: const Color(0xFF173B60),

                fontSize: 30,

                height: 1.12,

                fontWeight: FontWeight.w800,

                letterSpacing: -1.0,

              ),

            ),

            const SizedBox(height: 5),

            Text(

              'Sign in to continue.',

              style: GoogleFonts.poppins(

                color: const Color(0xFF6D829B),

                fontSize: 12,

                height: 1.45,

              ),

            ),

            const SizedBox(height: 22),

            TextField(

              controller: _usernameController,

              enabled: !_isLoading,

              onTap: () => _selectSide(_LoginSide.login),

              textInputAction: TextInputAction.next,

              keyboardType: TextInputType.emailAddress,

              autofillHints: const [AutofillHints.username],

              autocorrect: false,

              style: const TextStyle(

                fontSize: 12,

                color: Color(0xFF284661),

              ),

              decoration: _inputDecoration(

                'Email / username',

                Icons.mail_outline_rounded,

              ),

            ),

            const SizedBox(height: 12),

            TextField(

              controller: _passwordController,

              enabled: !_isLoading,

              onTap: () => _selectSide(_LoginSide.login),

              obscureText: _obscurePassword,

              textInputAction: TextInputAction.done,

              autofillHints: const [AutofillHints.password],

              autocorrect: false,

              enableSuggestions: false,

              onSubmitted: (_) => _handleLogin(),

              style: const TextStyle(

                fontSize: 12,

                color: Color(0xFF284661),

              ),

              decoration: _inputDecoration(

                'Password',

                Icons.lock_outline_rounded,

              ).copyWith(

                suffixIcon: IconButton(

                  tooltip:

                      _obscurePassword ? 'Show password' : 'Hide password',

                  onPressed: () => setState(

                    () => _obscurePassword = !_obscurePassword,

                  ),

                  icon: Icon(

                    _obscurePassword

                        ? Icons.visibility_outlined

                        : Icons.visibility_off_outlined,

                    size: 17,

                    color: const Color(0xFF7290AD),

                  ),

                ),

              ),

            ),

            const SizedBox(height: 7),

            Row(

              children: [

                SizedBox(

                  width: 20,

                  height: 20,

                  child: Checkbox(

                    value: _rememberMe,

                    onChanged: _isLoading

                        ? null

                        : (value) => setState(

                              () => _rememberMe = value ?? false,

                            ),

                    side: const BorderSide(

                      color: Color(0xFF9CB4CC),

                      width: 1,

                    ),

                    shape: RoundedRectangleBorder(

                      borderRadius: BorderRadius.circular(3),

                    ),

                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,

                    visualDensity: VisualDensity.compact,

                  ),

                ),

                const SizedBox(width: 7),

                Expanded(

                  child: Text(

                    'Keep me signed in',

                    style: GoogleFonts.poppins(

                      color: const Color(0xFF6D829B),

                      fontSize: 10.5,

                    ),

                  ),

                ),

                TextButton(

                  style: TextButton.styleFrom(

                    padding: const EdgeInsets.symmetric(

                      horizontal: 0,

                      vertical: 4,

                    ),

                    minimumSize: Size.zero,

                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,

                    foregroundColor: const Color(0xFF3478B8),

                  ),

                  onPressed: _isLoading

                      ? null

                      : () {

                          Navigator.of(context).push(

                            MaterialPageRoute(

                              builder: (_) => ForgotPasswordScreen(

                                initialIdentifier:

                                    _usernameController.text.trim(),

                              ),

                            ),

                          );

                        },

                  child: Text(

                    'Forgot password?',

                    style: GoogleFonts.poppins(

                      fontSize: 10.5,

                      fontWeight: FontWeight.w600,

                    ),

                  ),

                ),

              ],

            ),

            if (_errorMessage != null) ...[

              const SizedBox(height: 10),

              Semantics(

                liveRegion: true,

                child: Container(

                  padding: const EdgeInsets.all(12),

                  decoration: BoxDecoration(

                    color: const Color(0xFFFFF1F2),

                    borderRadius: BorderRadius.circular(9),

                  ),

                  child: Text(

                    _errorMessage!,

                    style: const TextStyle(

                      color: Color(0xFFB42318),

                      fontSize: 12,

                      height: 1.5,

                    ),

                  ),

                ),

              ),

            ],

            const SizedBox(height: 8),

            DecoratedBox(

              decoration: BoxDecoration(

                gradient: const LinearGradient(

                  colors: [Color(0xFF35A9F5), Color(0xFF1687E8)],

                ),

                borderRadius: BorderRadius.circular(8),

                boxShadow: const [

                  BoxShadow(

                    color: Color(0x33328DD8),

                    blurRadius: 13,

                    offset: Offset(0, 5),

                  ),

                ],

              ),

              child: FilledButton(

                onPressed: _isLoading ? null : _handleLogin,

                style: FilledButton.styleFrom(

                  backgroundColor: Colors.transparent,

                  disabledBackgroundColor: const Color(0xFF8ABFEA),

                  shadowColor: Colors.transparent,

                  foregroundColor: Colors.white,

                  minimumSize: const Size.fromHeight(42),

                  padding: const EdgeInsets.symmetric(horizontal: 14),

                  shape: RoundedRectangleBorder(

                    borderRadius: BorderRadius.circular(8),

                  ),

                ),

                child: _isLoading

                    ? const SizedBox(

                        width: 18,

                        height: 18,

                        child: CircularProgressIndicator(

                          strokeWidth: 2,

                          color: Colors.white,

                        ),

                      )

                    : Center(

                        child: Text(

                          'Log in',

                          textAlign: TextAlign.center,

                          style: GoogleFonts.poppins(

                            fontSize: 12,

                            fontWeight: FontWeight.w600,

                          ),

                        ),

                      ),

              ),

            ),

            const SizedBox(height: 12),

            Wrap(

              alignment: WrapAlignment.center,

              crossAxisAlignment: WrapCrossAlignment.center,

              children: [

                Text(

                  'New to OptiQ?',

                  style: GoogleFonts.poppins(

                    color: const Color(0xFF6D829B),

                    fontSize: 10.5,

                  ),

                ),

                TextButton(

                  style: TextButton.styleFrom(

                    padding: const EdgeInsets.only(

                      left: 3,

                      right: 0,

                      top: 4,

                      bottom: 4,

                    ),

                    minimumSize: Size.zero,

                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,

                    foregroundColor: const Color(0xFF3478B8),

                  ),

                  onPressed: _isLoading

                      ? null

                      : () {

                          Navigator.of(context).push(

                            MaterialPageRoute(

                              builder: (_) => const RegisterScreen(),

                            ),

                          );

                        },

                  child: Text(

                    'Register here',

                    style: GoogleFonts.poppins(

                      fontSize: 10.5,

                      fontWeight: FontWeight.w700,

                    ),

                  ),

                ),

              ],

            ),

            const SizedBox(height: 4),

            Wrap(

              alignment: WrapAlignment.center,

              spacing: 8,

              runSpacing: 0,

              children: [

                TextButton(

                  style: TextButton.styleFrom(

                    padding: const EdgeInsets.symmetric(

                      horizontal: 3,

                      vertical: 4,

                    ),

                    minimumSize: Size.zero,

                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,

                    foregroundColor: const Color(0xFF6D829B),

                  ),

                  onPressed: _isLoading

                      ? null

                      : () => ScaffoldMessenger.of(context).showSnackBar(

                            const SnackBar(

                              content: Text(

                                'Please contact your administrator to request an instructor account.',

                              ),

                            ),

                          ),

                  child: Text(

                    'Instructor? Request an account',

                    textAlign: TextAlign.center,

                    style: GoogleFonts.poppins(fontSize: 10),

                  ),

                ),

                TextButton(

                  style: TextButton.styleFrom(

                    padding: const EdgeInsets.symmetric(

                      horizontal: 3,

                      vertical: 4,

                    ),

                    minimumSize: Size.zero,

                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,

                    foregroundColor: const Color(0xFF6D829B),

                  ),

                  onPressed: _isLoading

                      ? null

                      : () => ScaffoldMessenger.of(context).showSnackBar(

                            const SnackBar(

                              content: Text(

                                'Please contact your administrator for assistance.',

                              ),

                            ),

                          ),

                  child: Text(

                    'Questions or concerns?',

                    textAlign: TextAlign.center,

                    style: GoogleFonts.poppins(fontSize: 10),

                  ),

                ),

              ],

            ),

          ],

        ),

      ),

    );

  }

  InputDecoration _inputDecoration(String label, IconData icon) {

    return InputDecoration(

      hintText: label,

      hintStyle: GoogleFonts.poppins(

        color: const Color(0xFF8A9EB4),

        fontSize: 10.5,

      ),

      prefixIcon: Icon(

        icon,

        size: 16,

        color: const Color(0xFF7393B2),

      ),

      filled: true,

      fillColor: Colors.white,

      isDense: true,

      contentPadding: const EdgeInsets.symmetric(

        horizontal: 12,

        vertical: 10,

      ),

      border: OutlineInputBorder(

        borderRadius: BorderRadius.circular(8),

        borderSide: BorderSide.none,

      ),

      enabledBorder: OutlineInputBorder(

        borderRadius: BorderRadius.circular(8),

        borderSide: const BorderSide(

          color: Color(0xFFE2EBF4),

          width: 0.8,

        ),

      ),

      focusedBorder: OutlineInputBorder(

        borderRadius: BorderRadius.circular(8),

        borderSide: const BorderSide(

          color: Color(0xFF3A9BDE),

          width: 1.2,

        ),

      ),

    );

  }

  Widget _buildMobile() {

    return Stack(

      children: [

        Positioned.fill(child: _buildPicturePanel(mobile: true)),

        Align(

          alignment: Alignment.bottomCenter,

          child: SingleChildScrollView(

            padding: const EdgeInsets.fromLTRB(16, 220, 16, 24),

            child: _buildLoginCard(),

          ),

        ),

      ],

    );

  }

}

class _OptiqWordmark extends StatefulWidget {
  final double fontSize;
  final double markSize;
  final Color color;
  final bool reduceMotion;
  final bool playAnimation;
  // Left-panel mark: the shaded aperture, facing front, never following.
  final bool facingFront;
  final VoidCallback? onAnimationComplete;

  const _OptiqWordmark({
    required this.fontSize,
    required this.markSize,
    required this.color,
    required this.reduceMotion,
    required this.playAnimation,
    this.facingFront = false,
    this.onAnimationComplete,
  });

  @override
  State<_OptiqWordmark> createState() => _OptiqWordmarkState();
}

class _OptiqWordmarkState extends State<_OptiqWordmark>
    with SingleTickerProviderStateMixin {
  // The selected section of the Lottie contains the aperture morph.
  // The full sequence is about 4.5 seconds for a 10-second composition.
  static const double _finalProgress = 0.56;
  static const double _durationFactor = 0.80;

  // Keep the aperture in the screen center briefly, move it right to Q,
  // then sweep left past Q, i, t, and p.
  static const double _holdAtCenterEnd = 0.10;
  static const double _moveToQEnd = 0.36;
  // Where the visible ring ends, as a fraction of the mark size measured from
  // its left edge (the Lottie's ring reaches 200 of its 256 half-width).
  static const double _ringReach = 0.5 + 200 / 512;

  // Space between the aperture and the 'p', as a fraction of the mark size.
  // The Lottie has about 11% empty margin around the ring, so a small negative
  // value pulls 'ptiQ' in until the ring and the 'p' nearly touch.
  // More negative = closer, 0.0 = the old spacing.
  static const double _gapFactor = -0.03;

  late final AnimationController _controller = AnimationController(vsync: this);
  Duration? _compositionDuration;
  bool _assetFailed = false;
  bool _errorCallbackScheduled = false;
  bool _completionNotified = false;
  // Once the Lottie has played, the finished aperture hands over to a live one
  // that watches the cursor (optiq_look_aperture.dart).
  bool _lookAtCursor = false;

  @override
  void didUpdateWidget(covariant _OptiqWordmark oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!oldWidget.playAnimation && widget.playAnimation) {
      _completionNotified = false;
    }

    if (oldWidget.reduceMotion != widget.reduceMotion ||
        oldWidget.playAnimation != widget.playAnimation) {
      _configurePlayback();
    }
  }

  void _onCompositionLoaded(LottieComposition composition) {
    if (_compositionDuration != null) return;
    _compositionDuration = composition.duration;
    _configurePlayback();
  }

  void _configurePlayback() {
    final compositionDuration = _compositionDuration;
    if (compositionDuration == null || _assetFailed) return;

    _controller.stop();
    _lookAtCursor = false;

    if (!widget.playAnimation) {
      // Background/panel wordmarks stay on the finished aperture frame.
      _controller.value = _finalProgress;
      return;
    }

    if (widget.reduceMotion) {
      _controller.value = _finalProgress;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _notifyAnimationComplete();
      });
      return;
    }

    final playbackDuration = Duration(
      milliseconds: (compositionDuration.inMilliseconds *
              _finalProgress *
              _durationFactor)
          .round(),
    );

    _controller.value = 0.0;
    unawaited(
      _controller
          .animateTo(
            _finalProgress,
            duration: playbackDuration,
            curve: Curves.linear,
          )
          .then((_) {
        if (mounted && widget.playAnimation) _notifyAnimationComplete();
      }),
    );
  }

  void _notifyAnimationComplete() {
    if (_completionNotified || !mounted) return;
    _completionNotified = true;
    // Web only: the cursor-following aperture is for the browser intro.
    // Reduced motion keeps the Lottie's last frame.
    if (kIsWeb && !widget.reduceMotion) setState(() => _lookAtCursor = true);
    widget.onAnimationComplete?.call();
  }

  void _handleAssetError() {
    if (_errorCallbackScheduled || _assetFailed) return;
    _errorCallbackScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _assetFailed = true);
      if (widget.playAnimation) _notifyAnimationComplete();
    });
  }

  TextStyle _wordmarkTextStyle(double size) => GoogleFonts.poppins(
        color: widget.color,
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1,
        letterSpacing: -size * 0.035,
      );

  double _letterOpacity({
    required double overallProgress,
    required double apertureLeft,
    required double glyphLeft,
    required double fadeDistance,
  }) {
    if (widget.reduceMotion || !widget.playAnimation) return 1.0;

    // Text stays hidden while the aperture is travelling from center to Q.
    // A letter appears in its own final position, and only after the ring's
    // trailing (right) edge has swept past the letter's left edge, so every
    // letter fades in with clear space between it and the aperture.
    // This gives the Q -> i -> t -> p reveal.
    if (overallProgress <= _moveToQEnd) return 0.0;
    if (overallProgress >= 1.0) return 1.0;

    final ringRight = apertureLeft + widget.markSize * _ringReach;
    final passedDistance = glyphLeft - ringRight;
    if (passedDistance <= 0) return 0.0;

    return Curves.easeOutCubic.transform(
      (passedDistance / fadeDistance).clamp(0.0, 1.0).toDouble(),
    );
  }

  double _apertureLeftForProgress({
    required double progress,
    required double centerLeft,
    required double qTargetLeft,
  }) {
    if (widget.reduceMotion || !widget.playAnimation) return 0.0;

    // Phase 1: hold in the screen center while it fades in.
    if (progress <= _holdAtCenterEnd) return centerLeft;

    // Phase 2: travel from the screen center to the Q position.
    if (progress <= _moveToQEnd) {
      final phase = ((progress - _holdAtCenterEnd) /
              (_moveToQEnd - _holdAtCenterEnd))
          .clamp(0.0, 1.0)
          .toDouble();
      final eased = Curves.easeInOutCubic.transform(phase);
      return centerLeft + (qTargetLeft - centerLeft) * eased;
    }

    // Phase 3: reverse direction and sweep left to the final O position.
    final phase = ((progress - _moveToQEnd) / (1.0 - _moveToQEnd))
        .clamp(0.0, 1.0)
        .toDouble();
    final eased = Curves.easeInOutCubic.transform(phase);
    return qTargetLeft * (1.0 - eased);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_assetFailed) {
      return Semantics(
        label: 'OptiQ',
        child: Text('OptiQ', style: _wordmarkTextStyle(widget.fontSize)),
      );
    }

    final textStyle = _wordmarkTextStyle(widget.fontSize);
    final textPainter = TextPainter(
      text: TextSpan(text: 'ptiQ', style: textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final textWidth = textPainter.width;
    final textHeight = textPainter.height;
    final caretOffsets = List<double>.generate(
      5,
      (index) => textPainter
          .getOffsetForCaret(TextPosition(offset: index), Rect.zero)
          .dx,
    );

    final gap = widget.markSize * _gapFactor;
    final totalWidth = widget.markSize + gap + textWidth;
    final totalHeight = widget.markSize > textHeight
        ? widget.markSize
        : textHeight;

    // With this footprint centered, centerLeft puts the aperture's center
    // exactly on the viewport center at the first visible frame.
    final centerLeft = (totalWidth - widget.markSize) / 2;
    final glyphLefts = List<double>.generate(
      4,
      (index) => widget.markSize + gap + caretOffsets[index],
    );
    final glyphWidths = List<double>.generate(
      4,
      (index) => caretOffsets[index + 1] - caretOffsets[index],
    );
    final glyphCenters = List<double>.generate(
      4,
      (index) => glyphLefts[index] + glyphWidths[index] / 2,
    );

    // The initial rightward move targets the center of the Q glyph.
    final qTargetLeft = glyphCenters[3] - widget.markSize / 2;

    // Fade over a short distance, but always finish before the aperture
    // reaches its resting place, so the last letter is fully shown at the end.
    final restClearance = glyphLefts[0] - widget.markSize * _ringReach;
    final fadeCap = widget.markSize * 0.05;
    final fadeDistance = restClearance > 0
        ? (restClearance * 0.8 < fadeCap ? restClearance * 0.8 : fadeCap)
        : 1.0;

    const letters = ['p', 't', 'i', 'Q'];

    return Semantics(
      label: 'OptiQ',
      child: SizedBox(
        width: totalWidth,
        height: totalHeight,
        child: AnimatedBuilder(
          animation: _controller,
          child: SizedBox(
            width: widget.markSize,
            height: widget.markSize,
            child: Lottie.asset(
              'assets/animations/optiq_aperture_dark_ui.json',
              controller: _controller,
              // Keep Lottie from starting a second, automatic playback.
              animate: false,
              repeat: false,
              fit: BoxFit.contain,
              options: LottieOptions(enableApplyingOpacityToLayers: true),
              onLoaded: _onCompositionLoaded,
              errorBuilder: (context, error, stackTrace) {
                _handleAssetError();
                return SizedBox(
                  width: widget.markSize,
                  height: widget.markSize,
                );
              },
            ),
          ),
          builder: (context, aperture) {
            final progress = widget.reduceMotion || !widget.playAnimation
                ? 1.0
                : (_controller.value / _finalProgress)
                    .clamp(0.0, 1.0)
                    .toDouble();

            final apertureLeft = _apertureLeftForProgress(
              progress: progress,
              centerLeft: centerLeft,
              qTargetLeft: qTargetLeft,
            );

            final qOpacity = _letterOpacity(
              overallProgress: progress,
              apertureLeft: apertureLeft,
              glyphLeft: glyphLefts[3],
              fadeDistance: fadeDistance,
            );
            final iOpacity = _letterOpacity(
              overallProgress: progress,
              apertureLeft: apertureLeft,
              glyphLeft: glyphLefts[2],
              fadeDistance: fadeDistance,
            );
            final tOpacity = _letterOpacity(
              overallProgress: progress,
              apertureLeft: apertureLeft,
              glyphLeft: glyphLefts[1],
              fadeDistance: fadeDistance,
            );
            final pOpacity = _letterOpacity(
              overallProgress: progress,
              apertureLeft: apertureLeft,
              glyphLeft: glyphLefts[0],
              fadeDistance: fadeDistance,
            );
            final opacityByIndex = [pOpacity, tOpacity, iOpacity, qOpacity];

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: apertureLeft,
                  top: (totalHeight - widget.markSize) / 2,
                  width: widget.markSize,
                  height: widget.markSize,
                  child: _lookAtCursor
                      ? OptiqLookAperture(size: widget.markSize)
                      // Left panel (web): same shaded aperture as the intro one,
                      // but it just faces front and ignores the cursor.
                      : (widget.facingFront &&
                              kIsWeb &&
                              !widget.reduceMotion)
                          ? OptiqLookAperture(size: widget.markSize, still: true)
                          : aperture!,
                ),
                for (var index = 0; index < letters.length; index++)
                  Positioned(
                    left: glyphLefts[index],
                    top: (totalHeight - textHeight) / 2,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: opacityByIndex[index],
                        child: Text(
                          letters[index],
                          maxLines: 1,
                          softWrap: false,
                          style: textStyle,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

enum _LoginSide { login }

class _ScannerCornerOverlay extends StatefulWidget {

  final Duration duration;

  const _ScannerCornerOverlay({required this.duration});

  @override

  State<_ScannerCornerOverlay> createState() => _ScannerCornerOverlayState();

}

class _ScannerCornerOverlayState extends State<_ScannerCornerOverlay>

    with SingleTickerProviderStateMixin {

  late final AnimationController _controller = AnimationController(

    vsync: this,

    duration: widget.duration,

  )..forward();

  @override

  void dispose() {

    _controller.dispose();

    super.dispose();

  }

  @override

  Widget build(BuildContext context) {

    return AnimatedBuilder(

      animation: _controller,

      builder: (context, _) {

        final t = Curves.easeOutCubic.transform(_controller.value);

        return CustomPaint(

          painter: _ScannerCornersPainter(progress: t),

        );

      },

    );

  }

}

class _ScannerCornersPainter extends CustomPainter {

  final double progress;

  const _ScannerCornersPainter({required this.progress});

  @override

  void paint(Canvas canvas, Size size) {

    // Softer flash that fades gently and settles without a harsh flicker.

    final flash = progress < 0.40

        ? Curves.easeOutCubic.transform(progress / 0.40)

        : progress < 0.72

            ? 1.0 -

                Curves.easeInOutCubic.transform(

                  (progress - 0.40) / 0.32,

                ) *

                    0.28

            : 0.72 +

                Curves.easeOutCubic.transform(

                  (progress - 0.72) / 0.28,

                ) *

                    0.08;

    final opacity = (0.08 + flash * 0.68)

        .clamp(0.0, 0.80)

        .toDouble();

    final paint = Paint()

      ..color = Color.fromRGBO(24, 115, 202, opacity)

      ..style = PaintingStyle.stroke

      ..strokeWidth = 2.5

      ..strokeCap = StrokeCap.round

      ..strokeJoin = StrokeJoin.round;

    final frameWidth = (size.width - 20).clamp(0.0, 460.0).toDouble();

    final frameHeight = (size.height * 0.50)

        .clamp(350.0, 390.0)

        .toDouble();

    final insetX = ((size.width - frameWidth) / 2) + (1 - progress) * 4;

    final insetY = ((size.height - frameHeight) / 2) + (1 - progress) * 4;

    final left = insetX;

    final top = insetY;

    final right = size.width - insetX;

    final bottom = size.height - insetY;

    const length = 30.0;

    const radius = 7.0;

    final path = Path()

      ..moveTo(left, top + length)

      ..lineTo(left, top + radius)

      ..quadraticBezierTo(left, top, left + radius, top)

      ..lineTo(left + length, top)

      ..moveTo(right - length, top)

      ..lineTo(right - radius, top)

      ..quadraticBezierTo(right, top, right, top + radius)

      ..lineTo(right, top + length)

      ..moveTo(left, bottom - length)

      ..lineTo(left, bottom - radius)

      ..quadraticBezierTo(left, bottom, left + radius, bottom)

      ..lineTo(left + length, bottom)

      ..moveTo(right - length, bottom)

      ..lineTo(right - radius, bottom)

      ..quadraticBezierTo(right, bottom, right, bottom - radius)

      ..lineTo(right, bottom - length);

    canvas.drawPath(path, paint);

  }

  @override

  bool shouldRepaint(covariant _ScannerCornersPainter oldDelegate) =>

      oldDelegate.progress != progress;

}

class _DiagonalClipper extends CustomClipper<Path> {

  final double cut;

  const _DiagonalClipper({required this.cut});

  @override

  Path getClip(Size size) => Path()

    ..moveTo(0, 0)

    ..lineTo(size.width, 0)

    ..lineTo(size.width - cut, size.height)

    ..lineTo(0, size.height)

    ..close();

  @override

  bool shouldReclip(covariant _DiagonalClipper oldClipper) =>

      oldClipper.cut != cut;

}

class _RightWedgeClipper extends CustomClipper<Path> {

  const _RightWedgeClipper();

  @override

  Path getClip(Size size) => Path()

    ..moveTo(size.width, 0)

    ..lineTo(size.width, size.height)

    ..lineTo(0, size.height)

    ..close();

  @override

  bool shouldReclip(covariant _RightWedgeClipper oldClipper) => false;

}

class _LoginBackdropPainter extends CustomPainter {

  const _LoginBackdropPainter();

  @override

  void paint(Canvas canvas, Size size) {

    final stroke = Paint()

      ..color = const Color(0x283F7BAD)

      ..style = PaintingStyle.stroke

      ..strokeWidth = 1;

    final center = Offset(size.width * 0.96, size.height * 0.10);

    for (final radius in [110.0, 175.0, 240.0]) {

      canvas.drawCircle(center, radius, stroke);

    }

    final fill = Paint()..color = const Color(0x303887BB);

    for (var row = 0; row < 4; row++) {

      for (var column = 0; column < 5; column++) {

        canvas.drawCircle(

          Offset(

            size.width * 0.68 + column * 18,

            size.height - 44 - row * 18,

          ),

          2,

          fill,

        );

      }

    }

  }

  @override

  bool shouldRepaint(covariant _LoginBackdropPainter oldDelegate) => false;

}

class _LoginPhotoSlideshow extends StatefulWidget {

  final bool active;

  const _LoginPhotoSlideshow({required this.active});

  @override

  State<_LoginPhotoSlideshow> createState() => _LoginPhotoSlideshowState();

}

class _LoginPhotoSlideshowState extends State<_LoginPhotoSlideshow>

    with WidgetsBindingObserver {

  static const _photos = [

    'assets/images/login_bubbles_pen.png',

    'assets/images/login_answer_sheet.png',

  ];

  Timer? _timer;

  bool _secondPhoto = false;

  bool _reduceMotion = false;

  bool _foreground = true;

  bool _preloaded = false;

  @override

  void initState() {

    super.initState();

    WidgetsBinding.instance.addObserver(this);

  }

  @override

  void didChangeDependencies() {

    super.didChangeDependencies();

    _reduceMotion = MediaQuery.of(context).disableAnimations;

    if (!_preloaded) {

      _preloaded = true;

      for (final photo in _photos) {

        precacheImage(

          AssetImage(photo),

          context,

          onError: (error, stackTrace) {},

        );

      }

    }

    _syncTimer();

  }

  @override

  void didUpdateWidget(covariant _LoginPhotoSlideshow oldWidget) {

    super.didUpdateWidget(oldWidget);

    if (oldWidget.active != widget.active) _syncTimer();

  }

  @override

  void didChangeAppLifecycleState(AppLifecycleState state) {

    _foreground = state == AppLifecycleState.resumed;

    _syncTimer();

  }

  void _syncTimer() {

    final shouldPlay = widget.active && _foreground && !_reduceMotion;

    if (!shouldPlay) {

      _timer?.cancel();

      _timer = null;

    } else {

      _timer ??= Timer.periodic(const Duration(seconds: 6), (_) {

        if (mounted) setState(() => _secondPhoto = !_secondPhoto);

      });

    }

  }

  @override

  void dispose() {

    _timer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();

  }

  Widget _photo(String asset) => Image.asset(

        asset,

        fit: BoxFit.cover,

        alignment: const Alignment(0.35, 0),

        excludeFromSemantics: true,

        errorBuilder: (context, error, stackTrace) =>

            const ColoredBox(color: Color(0xFF286A99)),

      );

  @override

  Widget build(BuildContext context) => Stack(

        fit: StackFit.expand,

        children: [

          _photo(_photos[0]),

          AnimatedOpacity(

            opacity: _secondPhoto ? 1 : 0,

            duration: _reduceMotion

                ? Duration.zero

                : const Duration(milliseconds: 1400),

            curve: Curves.easeInOut,

            child: _photo(_photos[1]),

          ),

        ],

      );

}
