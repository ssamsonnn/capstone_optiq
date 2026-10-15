import 'osas_design.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

part 'parts/admission_intakes_state.dart';

class AdmissionIntakesScreen extends StatefulWidget {
  final String token;

  const AdmissionIntakesScreen({super.key, required this.token});

  @override
  State<AdmissionIntakesScreen> createState() => _AdmissionIntakesScreenState();
}
