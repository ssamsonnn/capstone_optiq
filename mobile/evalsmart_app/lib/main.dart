import 'package:flutter/material.dart';
import 'theme/app_theme.dart';

import 'package:evalsmart_app/screens/auth/login.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EvalSmart',
      theme: AppTheme.light,
      home: const LoginScreen(),
    );
  }
}