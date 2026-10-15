import 'package:flutter/material.dart';

import 'package:evalsmart_app/theme/app_theme.dart';

class StandardizedWebcamScannerScreen extends StatelessWidget {
  final String token;

  const StandardizedWebcamScannerScreen({
    super.key,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'The external USB webcam scanner is available on the EvalSmart web application.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.adminTextMuted,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
