import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialIdentifier;

  const ForgotPasswordScreen({super.key, this.initialIdentifier = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _email;
  bool _sending = false;
  bool _submitted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialIdentifier);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _error =
          'Enter your username or email.');
      return;
    }
    setState(() { _sending = true; _error = null; });
    try {
      final response = await http.post(
        Uri.parse('${AuthService.baseUrl}/password-reset/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'identifier': email}),
      ).timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (response.statusCode == 200) {
        setState(() => _submitted = true);
      } else if (response.statusCode == 429) {
        setState(() => _error = 'Too many requests. Please wait before trying again.');
      } else if (response.statusCode == 400) {
        setState(() => _error = 'Please enter a valid username or email address.');
      } else if (response.statusCode == 503) {
        String message = 'The email service is unavailable. Please contact the administrator.';
        try {
          final data = jsonDecode(response.body);
          if (data is Map && data['detail'] is String) message = data['detail'] as String;
        } catch (_) {}
        setState(() => _error = message);
      } else {
        setState(() => _error = 'Unable to request a reset. Please try again later.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to connect. Please check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Forgot password')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_submitted ? Icons.mark_email_read_outlined : Icons.lock_reset,
                      size: 44, color: AppColors.adminPrimary),
                    const SizedBox(height: 20),
                    Text(_submitted ? 'Check your email' : 'Reset your password',
                      style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 12),
                    Text(_submitted
                      ? 'If this account is eligible and email delivery succeeds, the reset link will arrive at the recovery email saved in your profile. Applicants receive it at their registered application email. Check the inbox and spam folder; the link expires in 15 minutes.'
                      : 'Enter your username, account email, school email or recovery email. The link goes only to the recovery email saved in your profile. Applicants receive it at their registered application email.'),
                    if (!_submitted) ...[
                      const SizedBox(height: 24),
                      TextField(
                        controller: _email,
                        enabled: !_sending,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.send,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          labelText: 'Username or email',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(_error!, style: const TextStyle(color: AppColors.adminDanger)),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _sending ? null : _send,
                        child: Text(_sending ? 'Sending…' : 'Send reset link'),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Back to sign in'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
