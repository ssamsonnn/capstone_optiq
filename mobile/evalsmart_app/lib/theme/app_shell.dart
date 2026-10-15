import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Edge-to-edge workspace with soft icy-blue light behind the page content.
/// Radial gradients keep the glow diffuse without an expensive blur layer.
class AppWorkspace extends StatelessWidget {
  final Widget child;
  const AppWorkspace({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.background, Color(0xFFD9EAF4)],
        ),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.35, -0.65),
            radius: 0.85,
            colors: [Color(0xB3EDF6FC), Color(0x00EDF6FC)],
            stops: [0.0, 1.0],
          ),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.8, 0.1),
              radius: 0.9,
              colors: [Color(0x33BCDDED), Color(0x00BCDDED)],
              stops: [0.0, 1.0],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}