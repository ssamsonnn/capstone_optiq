import 'package:evalsmart_app/theme/mobile_portal.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/services/instructor_service.dart';
import 'package:evalsmart_app/screens/admin/admin_design.dart';
import 'package:evalsmart_app/theme/app_theme.dart' show AppColors;
import 'package:evalsmart_app/theme/portal_header.dart';
import 'package:evalsmart_app/widgets/account_profile_section.dart';
import 'package:evalsmart_app/widgets/user_profile_avatar.dart';
import 'package:evalsmart_app/utils/download_helper.dart';
import 'package:printing/printing.dart';
import 'package:evalsmart_app/screens/auth/login.dart';
import 'package:evalsmart_app/screens/instructor/scanner/instructor_academic_scanner.dart';
import 'package:evalsmart_app/screens/instructor/results/academic_answer_review.dart';
import 'bloom/bloom_progress.dart';
import 'sections/academic_section_dialog.dart';
import 'question_bank/question_bank_import_dialog.dart';
import 'question_bank/question_bank_browser.dart';

part 'parts/instructor_dashboard_state.dart';
part 'subjects/instructor_subjects.dart';
part 'exams/instructor_exams.dart';
part 'questions/instructor_questions.dart';
part 'question_bank/instructor_question_bank.dart';
part 'bloom/instructor_bloom.dart';
part 'schedules/instructor_schedules.dart';
part 'results/instructor_results.dart';
part 'navigation/instructor_navigation.dart';
part 'shared/instructor_shared.dart';

class InstructorDashboard extends StatefulWidget {
  final String username;
  final String token;

  const InstructorDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<InstructorDashboard> createState() => _InstructorDashboardState();
}
