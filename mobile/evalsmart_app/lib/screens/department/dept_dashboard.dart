import 'package:evalsmart_app/theme/mobile_portal.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/theme/app_theme.dart' show AppColors;
import 'package:evalsmart_app/theme/portal_header.dart';
import 'package:evalsmart_app/screens/admin/admin_design.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/widgets/account_profile_section.dart';
import 'package:evalsmart_app/widgets/user_profile_avatar.dart';

import 'package:evalsmart_app/screens/auth/login.dart';

part 'parts/dept_dashboard_state.dart';
part 'shared/department_shared.dart';
part 'navigation/department_navigation.dart';
part 'subjects/department_subjects.dart';
part 'programs/department_program_stanines.dart';

class DeptDashboard extends StatefulWidget {
  final String username;
  final String token;

  const DeptDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<DeptDashboard> createState() =>
      _DeptDashboardState();
}
