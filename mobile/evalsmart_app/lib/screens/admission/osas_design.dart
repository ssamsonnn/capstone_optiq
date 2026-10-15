import 'package:evalsmart_app/theme/mobile_portal.dart';
import 'package:flutter/material.dart';
import 'package:evalsmart_app/theme/app_theme.dart' show AppColors;

/// Ice Blue: reference-inspired frosted surfaces, scoped to the OSAS portal.
class OsasColors {
  static const adminBackground = AppColors.background;
  static const adminSurface = AppColors.surface;
  static const adminSurfaceMuted = AppColors.surfaceMuted;
  static const navigationPrimary = AppColors.navigationPrimary;
  static const adminPrimary = AppColors.adminPrimary;
  static const adminPrimaryDark = AppColors.adminPrimaryDark;
  static const adminPrimarySoft = AppColors.adminPrimarySoft;
  static const adminText = AppColors.textDark;
  static const adminTextMuted = AppColors.textGray;
  static const adminBorder = AppColors.border;
  static const adminGlassHighlight = AppColors.surfaceHighlight;
  static const adminGlassTint = AppColors.surfaceTint;
  static const adminAccentCyan = AppColors.skyAccent;
  static const adminSuccess = AppColors.adminSuccess;
  static const adminSuccessSoft = AppColors.adminSuccessSoft;
  static const adminWarning = AppColors.adminWarning;
  static const adminWarningSoft = AppColors.adminWarningSoft;
  static const adminDanger = AppColors.adminDanger;
  static const adminDangerSoft = AppColors.adminDangerSoft;
  static const background = adminBackground;
  static const surface = adminSurface;
  static const surfaceMuted = adminSurfaceMuted;
  static const sidebarBg = navigationPrimary;
  static const sidebarText = adminText;
  static const textDark = adminText;
  static const textGray = adminTextMuted;
  static const primaryStart = adminPrimary;
  static const primaryEnd = adminPrimaryDark;
  static const primarySoft = adminPrimarySoft;
  static const border = adminBorder;
  static const success = adminSuccess;
  static const error = adminDanger;
  static const shadow = AppColors.shadow;
}

class OsasDesign {
  static ThemeData get theme {
    final scheme = ColorScheme.fromSeed(seedColor: OsasColors.adminPrimary,
      brightness: Brightness.light).copyWith(
        primary: OsasColors.adminPrimary, onPrimary: Colors.white,
        primaryContainer: OsasColors.adminPrimarySoft,
        onPrimaryContainer: OsasColors.adminText,
        surface: OsasColors.adminSurface, onSurface: OsasColors.adminText,
        onSurfaceVariant: OsasColors.adminTextMuted,
        outline: OsasColors.adminTextMuted, outlineVariant: OsasColors.adminBorder,
        error: OsasColors.adminDanger);
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    return base.copyWith(
      scaffoldBackgroundColor: OsasColors.adminBackground,
      textTheme: base.textTheme.apply(bodyColor: OsasColors.adminText,
        displayColor: OsasColors.adminText),
      dividerColor: OsasColors.adminBorder,
      appBarTheme: const AppBarTheme(backgroundColor: OsasColors.adminBackground,
        foregroundColor: OsasColors.adminText, surfaceTintColor: Colors.transparent,
        elevation: 0),
      cardTheme: CardThemeData(color: OsasColors.adminSurface,
        surfaceTintColor: Colors.transparent, elevation: 0, shape: shape),
      dialogTheme: DialogThemeData(backgroundColor: OsasColors.adminGlassHighlight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
      inputDecorationTheme: InputDecorationTheme(filled: true,
        fillColor: OsasColors.adminSurfaceMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: OsasColors.adminBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: OsasColors.adminPrimary, width: 2))),
      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
        backgroundColor: OsasColors.adminPrimary, foregroundColor: Colors.white,
        elevation: 0, minimumSize: const Size(44, 44), shape: shape)),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        backgroundColor: OsasColors.adminPrimary, foregroundColor: Colors.white,
        minimumSize: const Size(44, 44), shape: shape)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        foregroundColor: OsasColors.adminPrimary,
        side: const BorderSide(color: OsasColors.adminBorder),
        minimumSize: const Size(44, 44), shape: shape)),
      popupMenuTheme: PopupMenuThemeData(color: OsasColors.adminSurface,
        surfaceTintColor: Colors.transparent, shape: shape),
      navigationBarTheme: const NavigationBarThemeData(
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent),
    );
  }

  static BoxDecoration get panel => BoxDecoration(
    // A painted frosted finish keeps scrolling light on phones and the web.
    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [OsasColors.adminGlassHighlight, OsasColors.adminGlassTint]),
    borderRadius: BorderRadius.circular(18),
    boxShadow: const [
      BoxShadow(color: Color(0x16326483), blurRadius: 22, offset: Offset(0, 8)),
    ]);
}

class OsasWorkspace extends StatelessWidget {
  final Widget child;
  const OsasWorkspace({super.key, required this.child});
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: OsasColors.adminBackground, child: child);
}

class OsasPageHeading extends StatelessWidget {
  final String title, subtitle;
  final List<Widget> actions;
  const OsasPageHeading({super.key, required this.title,
    required this.subtitle, this.actions = const []});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    if (MobilePortalScope.active(context)) return MobilePortalHeader(eyebrow: 'OSAS PORTAL', title: title, subtitle: subtitle, actions: actions);
    final heading = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 26, height: 1.2,
        fontWeight: FontWeight.w700, color: OsasColors.adminText)),
      const SizedBox(height: 7),
      Text(subtitle, style: const TextStyle(fontSize: 13, height: 1.5,
        color: OsasColors.adminTextMuted)),
    ]);
    if (box.maxWidth < 780 || MediaQuery.textScalerOf(context).scale(14) > 19) return Column(crossAxisAlignment: CrossAxisAlignment.start,
      children: [heading, if (actions.isNotEmpty) ...[
        const SizedBox(height: 16), Wrap(spacing: 10, runSpacing: 10, children: actions)]]);
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(child: heading), if (actions.isNotEmpty) ...[
        const SizedBox(width: 20), Wrap(spacing: 10, runSpacing: 10, children: actions)]]);
  });
}

class OsasPanel extends StatelessWidget {
  final Widget child;
  final String? title, subtitle;
  final Widget? action;
  final EdgeInsetsGeometry padding;
  const OsasPanel({super.key, required this.child, this.title, this.subtitle,
    this.action, this.padding = const EdgeInsets.all(20)});
  @override
  Widget build(BuildContext context) {
    if (MobilePortalScope.active(context)) return MobilePanel(child: child, title: title, subtitle: subtitle, action: action, padding: padding == const EdgeInsets.all(20) ? const EdgeInsets.all(16) : padding);
    return Container(width: double.infinity,
    decoration: OsasDesign.panel, padding: padding,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (title != null) ...[
        Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(title!, style: const TextStyle(fontSize: 16,
            fontWeight: FontWeight.w600, color: OsasColors.adminText)),
            if (subtitle != null) ...[const SizedBox(height: 4), Text(subtitle!,
              style: const TextStyle(fontSize: 12, height: 1.5, color: OsasColors.adminTextMuted))]])),
          if (action != null) action!]), const SizedBox(height: 18)], child]));
  }
}

class OsasMetricCard extends StatelessWidget {
  final String title, value, detail;
  final IconData icon;
  final Color? accent;
  const OsasMetricCard({super.key, required this.title, required this.value,
    required this.icon, this.detail = '', this.accent});
  @override
  Widget build(BuildContext context) {
    if (MobilePortalScope.active(context)) return MobileMetricCard(title: title, value: value, icon: icon, detail: detail, accent: accent ?? AppColors.primaryStart);
    return Container(decoration: OsasDesign.panel,
    padding: const EdgeInsets.all(18), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
      children: [Row(children: [Expanded(child: Text(title,
        style: const TextStyle(fontSize: 13, color: OsasColors.adminTextMuted))),
        const SizedBox(width: 8), Container(padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: accent == null
                ? const [OsasColors.adminAccentCyan, OsasColors.adminPrimary]
                : [accent!.withValues(alpha: .82), accent!]),
            borderRadius: BorderRadius.circular(10),
            boxShadow: [BoxShadow(color: (accent ?? OsasColors.adminPrimary).withValues(alpha: .16),
              blurRadius: 10, offset: const Offset(0, 3))]),
          child: Icon(icon, size: 20, color: Colors.white))]),
        const SizedBox(height: 12), Text(value, style: const TextStyle(fontSize: 30,
          height: 1.15, fontWeight: FontWeight.w700, color: OsasColors.adminText)),
        if (detail.isNotEmpty) ...[const SizedBox(height: 7), Text(detail,
          style: const TextStyle(fontSize: 12, color: OsasColors.adminTextMuted))]]));
  }
}

class OsasMetricGrid extends StatelessWidget {
  final List<Widget> children;
  const OsasMetricGrid({super.key, required this.children});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    if (MobilePortalScope.active(context)) return MobileMetricGrid(children: children);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final columns = box.maxWidth >= 950 && scale <= 1.3 ? 4 : box.maxWidth >= 500 ? 2 : 1;
    final width = (box.maxWidth - (columns - 1) * 14) / columns;
    return Wrap(spacing: 14, runSpacing: 14,
      children: children.map((child) => SizedBox(width: width, child: child)).toList());
  });
}

class OsasEmptyState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final Widget? action;
  const OsasEmptyState({super.key, required this.icon, required this.title,
    required this.message, this.action});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 26),
    child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(
        color: OsasColors.adminPrimarySoft, borderRadius: BorderRadius.circular(16)),
        child: Icon(icon, size: 28, color: OsasColors.adminPrimary)),
      const SizedBox(height: 16), Text(title, textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 7), ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380),
        child: Text(message, textAlign: TextAlign.center, style: const TextStyle(
          fontSize: 13, height: 1.5, color: OsasColors.adminTextMuted))),
      if (action != null) ...[const SizedBox(height: 16), action!]])));
}
