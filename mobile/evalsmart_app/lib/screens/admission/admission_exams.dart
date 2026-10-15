import 'osas_design.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

import 'package:evalsmart_app/utils/download_helper.dart';

import 'dart:typed_data';
import 'package:printing/printing.dart';

part 'parts/admission_exams_state.dart';
part 'exams/admission_exams.dart';
part 'shared/admission_shared.dart';
part 'paper_generation/admission_paper_generation.dart';
part 'schedules/admission_schedules.dart';

class AdmissionExamsScreen extends StatefulWidget {
  final String token;
  final bool embedded;

  const AdmissionExamsScreen({
    super.key,
    required this.token,
    this.embedded = false,
  });

  @override
  State<AdmissionExamsScreen> createState() => _AdmissionExamsScreenState();
}
