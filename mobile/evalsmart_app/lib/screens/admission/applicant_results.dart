import 'osas_design.dart';
import 'package:flutter/material.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

part 'parts/applicant_results_state.dart';

class ApplicantResultsScreen extends StatefulWidget {
  final String token;

  const ApplicantResultsScreen({
    super.key,
    required this.token,
  });

  @override
  State<ApplicantResultsScreen> createState() =>
      _ApplicantResultsScreenState();
}
