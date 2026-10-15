import 'package:evalsmart_app/theme/mobile_portal.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/screens/admin/admin_design.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/services/student_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart' show AppColors;
import 'package:evalsmart_app/widgets/account_profile_section.dart';
import 'package:evalsmart_app/widgets/user_profile_avatar.dart';

import 'package:evalsmart_app/screens/auth/login.dart';

part 'parts/student_dashboard_state.dart';
part 'subjects/student_subjects.dart';
part 'shared/student_shared.dart';
part 'navigation/student_navigation.dart';
part 'results/student_results.dart';
part 'exams/student_exams.dart';

const Color _studentPrimary = AppColors.primaryStart;
const Color _studentPrimaryDark = AppColors.primaryEnd;
const Color _studentSoft = AppColors.primarySoft;
const Color _studentBackground = AppColors.background;
const Color _studentBorder = AppColors.border;
const Color _studentTextDark = AppColors.textDark;
const Color _studentTextMuted = AppColors.textGray;

class StudentDashboard extends StatefulWidget {
  final String username;
  final String token;
  final String studentNumber;
  final String schoolEmail;

  const StudentDashboard({
    super.key,
    required this.username,
    required this.token,
    this.studentNumber = '',
    this.schoolEmail = '',
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}
