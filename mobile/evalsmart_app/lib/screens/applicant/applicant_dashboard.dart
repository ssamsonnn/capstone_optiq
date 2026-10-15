import 'package:evalsmart_app/theme/mobile_portal.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/widgets/account_profile_section.dart';
import 'package:evalsmart_app/theme/app_theme.dart' show AppColors;
import 'package:evalsmart_app/screens/admin/admin_design.dart';
import 'package:evalsmart_app/screens/auth/login.dart';
import 'package:file_picker/file_picker.dart';
import 'package:desktop_drop/desktop_drop.dart';

part 'parts/applicant_dashboard_state.dart';
part 'booking/applicant_booking.dart';
part 'navigation/applicant_navigation.dart';
part 'results/applicant_results.dart';
part 'requirements/applicant_requirements.dart';

class PortalHeader extends StatelessWidget {
  final String portalLabel;
  final String title;
  final String subtitle;

  const PortalHeader({
    super.key,
    required this.portalLabel,
    required this.title,
    required this.subtitle,
  });

  static const double height = 124;
  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(24, 22, 24, 40);

  @override
  Widget build(BuildContext context) {
    if (MobilePortalScope.active(context)) return MobilePortalHeader(eyebrow: portalLabel, title: title, subtitle: subtitle);
    return AdminPageHeading(
      title: title,
      subtitle: subtitle,
    );
  }
}

class ApplicantDashboard extends StatefulWidget {
  final String username;
  final String token;

  const ApplicantDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<ApplicantDashboard> createState() => _ApplicantDashboardState();
}
