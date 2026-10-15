import 'osas_design.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/widgets/user_profile_avatar.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

part 'parts/applicant_verification_state.dart';

class ApplicantVerificationScreen extends StatefulWidget {
  final String token;

  const ApplicantVerificationScreen({
    super.key,
    required this.token,
  });

  @override
  State<ApplicantVerificationScreen> createState() =>
      _ApplicantVerificationScreenState();
}
