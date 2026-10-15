import 'package:evalsmart_app/theme/mobile_portal.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Shared banner header used by every portal page.
///
/// Keeping the dimensions here prevents the header from shifting or resizing
/// when the user moves between dashboards and inner pages.
class PortalHeader extends StatelessWidget {
  static const double height = 124;
  static const double radius = 18;
  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(16, 12, 16, 28);
  static const EdgeInsets contentPadding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 17,
  );

  final String portalLabel;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final Color backgroundColor;
  final Color? darkBackgroundColor;

  const PortalHeader({
    super.key,
    required this.portalLabel,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.backgroundColor = AppColors.adminPrimary,
    this.darkBackgroundColor = AppColors.adminPrimaryDark,
  });

  @override
  Widget build(BuildContext context) {
    if (MobilePortalScope.active(context)) {
      return MobilePortalHeader(eyebrow: portalLabel, title: title,
        subtitle: subtitle, actions: trailing == null ? const [] : [trailing!]);
    }
    final dark = darkBackgroundColor ?? backgroundColor;

    return Container(
      width: double.infinity,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.20,
              child: Image.asset(
                'assets/images/enverga_login_background.png',
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    backgroundColor,
                    dark.withValues(alpha: 0.88),
                    Colors.transparent,
                  ],
                  stops: const [0, 0.48, 1],
                ),
              ),
            ),
          ),
          Padding(
            padding: contentPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        portalLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 10.5,
                          letterSpacing: 0.7,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 18),
                  trailing!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
