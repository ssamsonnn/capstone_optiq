import 'package:flutter/material.dart';

import 'package:evalsmart_app/theme/app_theme.dart';

class InstructorAcademicScannerScreen extends StatelessWidget {
  final String token;

  const InstructorAcademicScannerScreen({
    super.key,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Text(
          'The direct Academic OMR camera scanner is available on the EvalSmart web application.',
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
