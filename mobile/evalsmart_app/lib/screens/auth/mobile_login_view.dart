import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

/// A dedicated native sign-in surface. Authentication stays in LoginScreen.
class MobileLoginView extends StatelessWidget {
  const MobileLoginView({
    super.key,
    required this.usernameController,
    required this.passwordController,
    required this.isLoading,
    required this.obscurePassword,
    required this.onTogglePassword,
    required this.onLogin,
    required this.onForgotPassword,
    required this.onRegister,
    this.errorMessage,
  });

  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final bool isLoading;
  final bool obscurePassword;
  final String? errorMessage;
  final VoidCallback onTogglePassword;
  final VoidCallback onLogin;
  final VoidCallback onForgotPassword;
  final VoidCallback onRegister;

  static const _ink = AppColors.textDark;
  static const _muted = AppColors.textGray;
  static const _blue = AppColors.primaryStart;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.primaryEnd,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.primaryEnd,
        resizeToAvoidBottomInset: true,
        body: Stack(fit: StackFit.expand, children: [
          Positioned.fill(child: Image.asset(
            'assets/images/login_answer_sheet.png',
            fit: BoxFit.cover,
            alignment: const Alignment(.35, 0),
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) =>
                const ColoredBox(color: AppColors.primaryEnd),
          )),
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [
                AppColors.primaryEnd.withValues(alpha: .88),
                AppColors.primaryStart.withValues(alpha: .48),
                AppColors.textDark.withValues(alpha: .90),
              ],
            ),
          ))),
          SafeArea(child: LayoutBuilder(builder: (context, constraints) =>
            SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight:
                  (constraints.maxHeight - 48).clamp(0.0, double.infinity).toDouble()),
                child: Center(child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: Image.asset(
                        'assets/images/evalsmart_logo.png',
                        width: keyboardOpen ? 180 : 245,
                        height: keyboardOpen ? 60 : 82,
                        fit: BoxFit.contain, semanticLabel: 'EvalSmart',
                        errorBuilder: (_, __, ___) => const Text('EvalSmart',
                          style: TextStyle(color: Colors.white, fontSize: 30,
                            fontWeight: FontWeight.w700)),
                      )),
                      SizedBox(height: keyboardOpen ? 16 : 28),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: .97),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: AppColors.surfaceHighlight.withValues(alpha: .8)),
                          boxShadow: [BoxShadow(color: AppColors.textDark.withValues(alpha: .22),
                            blurRadius: 32, offset: const Offset(0, 12))],
                        ),
                        child: AutofillGroup(child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Welcome back', style: TextStyle(
                              color: _ink, fontSize: 28, height: 1.15,
                              fontWeight: FontWeight.w700, letterSpacing: -1,
                            )),
                            const SizedBox(height: 10),
                            const Text('Log in to access your exams and results.',
                              style: TextStyle(color: _muted, fontSize: 15, height: 1.5)),
                            const SizedBox(height: 24),
                            const _FieldLabel('Email or username'),
                            const SizedBox(height: 8),
                            TextField(
                              controller: usernameController,
                              enabled: !isLoading,
                              textInputAction: TextInputAction.next,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.username],
                              autocorrect: false,
                              enableSuggestions: false,
                              style: const TextStyle(color: _ink, fontSize: 16),
                              scrollPadding: const EdgeInsets.all(24),
                              decoration: _decoration('Enter email or username',
                                  Icons.person_outline_rounded),
                            ),
                            const SizedBox(height: 20),
                            const _FieldLabel('Password'),
                            const SizedBox(height: 8),
                            TextField(
                              controller: passwordController,
                              enabled: !isLoading,
                              obscureText: obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              autocorrect: false,
                              enableSuggestions: false,
                              style: const TextStyle(color: _ink, fontSize: 16),
                              scrollPadding: const EdgeInsets.all(24),
                              onSubmitted: (_) { if (!isLoading) onLogin(); },
                              decoration: _decoration('Enter password',
                                  Icons.lock_outline_rounded).copyWith(
                                suffixIcon: IconButton(
                                  tooltip: obscurePassword ? 'Show password' : 'Hide password',
                                  onPressed: isLoading ? null : onTogglePassword,
                                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                                  icon: Icon(obscurePassword
                                      ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                      color: _muted, size: 22),
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: isLoading ? null : onForgotPassword,
                                style: TextButton.styleFrom(
                                  foregroundColor: _blue,
                                  minimumSize: const Size(48, 48),
                                ),
                                child: const Text('Forgot password?',
                                    style: TextStyle(fontSize: 14)),
                              ),
                            ),
                            if (errorMessage != null) ...[
                              Semantics(
                                liveRegion: true,
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.adminDangerSoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(errorMessage!, style: const TextStyle(
                                    color: AppColors.error, fontSize: 14, height: 1.45,
                                  )),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            const SizedBox(height: 8),
                            FilledButton(
                              onPressed: isLoading ? null : onLogin,
                              style: FilledButton.styleFrom(
                                backgroundColor: _blue,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: AppColors.primarySoft,
                                minimumSize: const Size.fromHeight(56),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: isLoading
                                  ? Semantics(
                                      label: 'Logging in', liveRegion: true,
                                      child: const SizedBox(width: 24, height: 24,
                                        child: CircularProgressIndicator(strokeWidth: 2.5, color: _blue)),
                                    )
                                  : const Text('Log in', style: TextStyle(
                                      fontSize: 16, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        )),
                      ),
                    ],
                  ),
                )),
              ),
            ),
          )),
        ]),
      ),
    );
  }

  InputDecoration _decoration(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _muted, fontSize: 14),
    prefixIcon: Icon(icon, color: _muted, size: 22),
    filled: true,
    fillColor: AppColors.surfaceHighlight,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _blue, width: 2),
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(
    color: MobileLoginView._ink, fontSize: 14, fontWeight: FontWeight.w600,
  ));
}
