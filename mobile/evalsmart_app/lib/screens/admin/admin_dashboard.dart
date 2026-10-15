import 'package:evalsmart_app/theme/mobile_portal.dart';
import 'package:flutter/material.dart';

import 'admin_design.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/services/user_service.dart';
import 'package:evalsmart_app/screens/admin/user_management.dart';
import 'package:evalsmart_app/widgets/account_profile_section.dart';

part 'parts/admin_dashboard_state.dart';
part 'navigation/admin_navigation.dart';
part 'shared/admin_shared.dart';
part 'parts/admin_modern_views.dart';

class AdminDashboard extends StatefulWidget {
  final String username;
  final String token;

  const AdminDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}
