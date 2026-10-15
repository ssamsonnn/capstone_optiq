import 'package:evalsmart_app/theme/mobile_portal.dart';
import 'osas_design.dart';
import 'package:evalsmart_app/theme/app_shell.dart';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/screens/admission/admission_exams.dart';
import 'package:evalsmart_app/screens/admission/admission_intakes.dart';
import 'package:evalsmart_app/screens/admission/admission_programs.dart';
import 'package:evalsmart_app/screens/admission/standardized_admission_scanner.dart';
import 'package:evalsmart_app/screens/admission/standardized_webcam_scanner.dart';
import 'package:evalsmart_app/screens/admission/applicant_results.dart';
import 'package:evalsmart_app/screens/admission/applicant_verification.dart';
import 'package:evalsmart_app/screens/admission/osas_settings.dart';
import 'package:evalsmart_app/screens/auth/login.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

part 'parts/osas_modern_dashboard.dart';

class OsasDashboard extends StatefulWidget {
  final String username;
  final String token;

  const OsasDashboard({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<OsasDashboard> createState() => _OsasDashboardState();
}

class _OsasDashboardState extends State<OsasDashboard> {
  String _selectedMenu = 'Dashboard';

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  int _activeExams = 0;
  int _totalApplicants = 0;
  int _qualified = 0;
  int _notQualified = 0;
  int _pendingResults = 0;

  List<dynamic> _recentApplicants = [];

  bool _isLoadingStats = true;
  String? _statsError;

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    if (mounted) {
      setState(() {
        _isLoadingStats = true;
        _statsError = null;
      });
    }

    try {
      final exams = await AuthService.getAdmissionExams(widget.token);
      final applicants = await AuthService.getApplicants(widget.token);
      final results = await AuthService.getAdmissionResults(widget.token);

      final activeExams = exams
          .where((exam) => exam['is_active'] == true)
          .length;

      int qualified = 0;
      int notQualified = 0;
      int pendingInsideResults = 0;

      for (final result in results) {
        final rawStatus =
            result['qualification_status'] ??
            result['status'] ??
            result['result_status'] ??
            '';

        final status = rawStatus
            .toString()
            .trim()
            .toUpperCase()
            .replaceAll('_', ' ');

        if (status == 'QUALIFIED' ||
            status == 'PASSED' ||
            status == 'PASS') {
          qualified++;
        } else if (status == 'NOT QUALIFIED' ||
            status == 'FAILED' ||
            status == 'FAIL') {
          notQualified++;
        } else {
          pendingInsideResults++;
        }
      }

      final applicantsWithoutResults =
          applicants.length - results.length;

      int pendingResults = pendingInsideResults;

      if (applicantsWithoutResults > 0) {
        pendingResults += applicantsWithoutResults;
      }

      if (!mounted) return;

      setState(() {
        _activeExams = activeExams;
        _totalApplicants = applicants.length;
        _qualified = qualified;
        _notQualified = notQualified;
        _pendingResults = pendingResults;
        _recentApplicants = applicants.take(5).toList();
        _isLoadingStats = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingStats = false;
        _statsError = 'Admission data could not be loaded. Refresh to try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(data: OsasDesign.theme,
      child: Builder(builder: (context) => _buildOsasScaffold(context)));
  }

  Widget _buildOsasScaffold(BuildContext context) {
    final isMobile =
        MediaQuery.of(context).size.width < 900;

    if (isMobile) {
      return MobilePortalScaffold(
        title: _selectedMenu == 'Dashboard' ? 'EvalSmart OSAS' : _menuDisplayLabel(_selectedMenu),
        drawer: _buildSidebar(isMobile: true),
        body: _buildContent(),
        bottomNavigationBar: _buildMobileBottomNavigation(),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      body: AppWorkspace(child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSidebar(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              layoutBuilder: (currentChild, previousChildren) {
                return Stack(
                  fit: StackFit.expand,
                  alignment: Alignment.topLeft,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild,
                  ],
                );
              },
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              child: KeyedSubtree(
                key: ValueKey(_selectedMenu),
                child: _buildContent(),
              ),
            ),
          ),
        ],
      )),
    );
  }

  Widget _buildContent() {
    if (_isMobilePlatform &&
        !const {
          'Dashboard',
          'OMR Scanner',
          'Applicant Verification',
          'Applicant Results',
          'Settings',
        }.contains(_selectedMenu)) {
      return _buildDashboardHome();
    }

    switch (_selectedMenu) {
      case 'Admission Applications':
        return AdmissionIntakesScreen(
          token: widget.token,
        );

      case 'Admission Exams':
        return AdmissionExamsScreen(
          token: widget.token,
          embedded: true,
        );

      case 'Admission Programs':
        return AdmissionProgramsScreen(
          token: widget.token,
        );

      case 'Applicant Verification':
        return ApplicantVerificationScreen(
          token: widget.token,
        );

      case 'Applicant Results':
        return ApplicantResultsScreen(
          token: widget.token,
        );

      case 'OMR Scanner':
        if (kIsWeb) {
          return StandardizedWebcamScannerScreen(
            token: widget.token,
          );
        }

        if (_isMobilePlatform) {
          return StandardizedAdmissionScannerScreen(
            token: widget.token,
          );
        }

        return _buildDashboardHome();

      case 'Settings':
        return OsasSettingsScreen(
          username: widget.username,
          token: widget.token,
        );

      default:
        return _buildDashboardHome();
    }
  }

  Widget _buildSidebar({
    bool isMobile = false,
  }) {
    return Container(
      width: isMobile
          ? double.infinity
          : 250,
      decoration: BoxDecoration(
        color: AppColors.navigationPrimary,
        borderRadius: isMobile
            ? BorderRadius.zero
            : const BorderRadius.only(
                topRight: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
      ),
      padding: EdgeInsets.fromLTRB(
        isMobile ? 16 : 12,
        isMobile ? 20 : 18,
        isMobile ? 16 : 0,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(
              left: 10,
              right: isMobile ? 10 : 18,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.textDark.withValues(
                      alpha: 0.14,
                    ),
                    borderRadius:
                        BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: AppColors.textDark,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EvalSmart',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'OSAS | Admission Office',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _sidebarItem(
            Icons.dashboard_outlined,
            'Dashboard',
          ),
          if (_isMobilePlatform) ...[
            _sidebarItem(
              Icons.document_scanner_outlined,
              'OMR Scanner',
            ),
            _sidebarItem(
              Icons.how_to_reg_outlined,
              'Applicant Verification',
            ),
            _sidebarItem(
              Icons.fact_check_outlined,
              'Applicant Results',
            ),
          ] else ...[
            _sidebarItem(
              Icons.assignment_outlined,
              'Admission Exams',
            ),
            _sidebarItem(
              Icons.school_outlined,
              'Admission Programs',
            ),
            _sidebarItem(
              Icons.description_outlined,
              'Admission Applications',
            ),
            _sidebarItem(
              Icons.how_to_reg_outlined,
              'Applicant Verification',
            ),
            _sidebarItem(
              Icons.fact_check_outlined,
              'Applicant Results',
            ),
            if (kIsWeb)
              _sidebarItem(
                Icons.document_scanner_outlined,
                'OMR Scanner',
              ),
          ],
          _sidebarItem(
            Icons.settings_outlined,
            'Settings',
          ),
          const Spacer(),
          if (!isMobile)
            Padding(
              padding: const EdgeInsets.only(
                left: 8,
                right: 16,
                bottom: 10,
              ),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.textDark.withValues(
                    alpha: 0.10,
                  ),
                  border: Border.all(
                    color: AppColors.textDark.withValues(
                      alpha: 0.12,
                    ),
                  ),
                  borderRadius:
                      BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.textDark.withValues(
                          alpha: 0.16,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_outlined,
                        color: AppColors.textDark,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.username,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textDark,
                              fontSize: 12.5,
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'OSAS Admission Officer',
                            style: TextStyle(
                              color: AppColors.textDark
                                  .withValues(
                                alpha: 0.68,
                              ),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          _logoutItem(),
        ],
      ),
    );
  }

  Widget _logoutItem() {
    return Padding(
      padding: const EdgeInsets.only(
        left: 8,
        right: 16,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            final isMobile =
                MediaQuery.of(context).size.width <
                    700;

            if (isMobile &&
                Navigator.of(context).canPop()) {
              Navigator.of(context).pop();

              Future.microtask(
                _confirmLogout,
              );

              return;
            }

            _confirmLogout();
          },
          borderRadius:
              BorderRadius.circular(12),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 11,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.logout_rounded,
                  size: 19,
                  color: AppColors.textDark.withValues(
                    alpha: 0.88,
                  ),
                ),
                const SizedBox(width: 11),
                Text(
                  'Log Out',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textDark.withValues(
                      alpha: 0.88,
                    ),
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(16),
          ),
          title: const Text(
            'Logout',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          content: const Text(
            'Are you sure you want to log out?',
            style: TextStyle(
              color: AppColors.adminTextMuted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color:
                      AppColors.adminTextMuted,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    AppColors.adminPrimary,
                foregroundColor:
                    Colors.white,
                elevation: 0,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(10),
                ),
              ),
              child:
                  const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true &&
        mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const LoginScreen(),
        ),
        (route) => false,
      );
    }
  }

  Widget _buildDashboardHome() {
    return _buildModernDashboard();
  }

  Widget _buildMobileDashboardHome(
    List<_OsasStatData> stats,
  ) {
    return RefreshIndicator(
      color: AppColors.adminPrimary,
      onRefresh: _loadDashboardStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome, ${widget.username}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.adminText,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Here is your admission overview for today.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.adminTextMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 10.0;
                final width =
                    (constraints.maxWidth - spacing) / 2;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: stats.map((stat) {
                    return SizedBox(
                      width: width,
                      child: _mobileStatCard(stat),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 14),
            _buildMobileScanAction(),
            const SizedBox(height: 14),
            _buildMobileQuickTools(),
            const SizedBox(height: 16),
            _buildMobileRecentApplicants(),
            const SizedBox(height: 14),
            _buildMobileStatusSummary(),
          ],
        ),
      ),
    );
  }

  Widget _mobileStatCard(
    _OsasStatData stat,
  ) {
    return Container(
      constraints: const BoxConstraints(minHeight: 104),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: stat.backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: stat.iconBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  stat.icon,
                  size: 18,
                  color: stat.iconColor,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.north_east_rounded,
                size: 15,
                color: stat.iconColor.withValues(alpha: 0.7),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _isLoadingStats ? '...' : stat.value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.adminTextMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileScanAction() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedMenu = 'OMR Scanner';
          });
        },
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: AppColors.adminPrimary,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.adminPrimary.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.document_scanner_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Scan Answer Sheet',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Capture and process a standardized OMR sheet',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.background,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.adminPrimary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileQuickTools() {
    return Row(
      children: [
        Expanded(
          child: _mobileToolCard(
            icon: Icons.how_to_reg_outlined,
            title: 'Verify',
            subtitle: 'Applicants',
            menu: 'Applicant Verification',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _mobileToolCard(
            icon: Icons.fact_check_outlined,
            title: 'View',
            subtitle: 'Results',
            menu: 'Applicant Results',
          ),
        ),
      ],
    );
  }

  Widget _mobileToolCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String menu,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedMenu = menu;
          });
        },
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.adminBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: AppColors.adminPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.adminTextMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileRecentApplicants() {
    final recent = _recentApplicants.take(3).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent Applicants',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.adminText,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedMenu = 'Applicant Verification';
                  });
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.adminPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: const Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (_isLoadingStats)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.adminPrimary,
                ),
              ),
            )
          else if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No applicant records yet.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.adminTextMuted,
                ),
              ),
            )
          else
            ...recent.asMap().entries.map((entry) {
              final applicant = entry.value;
              final name = _applicantName(applicant);
              final email = _applicantEmail(applicant);
              final code = _applicantCode(applicant);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            size: 19,
                            color: AppColors.adminPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.adminText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.adminTextMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F7F9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            code,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (entry.key != recent.length - 1)
                    const Divider(
                      height: 1,
                      color: AppColors.adminBorder,
                    ),
                ],
              );
            }),
        ],
      ),
    );
  }

  Widget _buildMobileStatusSummary() {
    final total =
        _qualified + _notQualified + _pendingResults;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Applicant Status',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.adminText,
                  ),
                ),
              ),
              Text(
                _isLoadingStats ? '...' : '$total total',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.adminTextMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _mobileStatusItem(
                  label: 'Qualified',
                  value: _qualified,
                  color: const Color(0xFF15803D),
                  background: const Color(0xFFECFDF3),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _mobileStatusItem(
                  label: 'Pending',
                  value: _pendingResults,
                  color: const Color(0xFFD97706),
                  background: const Color(0xFFFFF7ED),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _mobileStatusItem(
                  label: 'Not Qual.',
                  value: _notQualified,
                  color: const Color(0xFFDC2626),
                  background: const Color(0xFFFEF2F2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mobileStatusItem({
    required String label,
    required int value,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            _isLoadingStats ? '...' : value.toString(),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: AppColors.adminTextMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomNavigation() {
    final destinations = <String>['Dashboard', 'Applicant Verification',
      if (kIsWeb || _isMobilePlatform) 'OMR Scanner', 'Applicant Results', 'Settings'];
    final index = destinations.indexOf(_selectedMenu);
    // A browser can also open management pages from the drawer. Avoid marking
    // another destination active when those pages are shown.
    if (index < 0) return const SizedBox.shrink();
    return NavigationBar(backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primarySoft, selectedIndex: index,
      onDestinationSelected: (value) => _openModernPage(destinations[value]),
      destinations: [
        const NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
        const NavigationDestination(icon: Icon(Icons.how_to_reg_outlined), label: 'Verify'),
        if (kIsWeb || _isMobilePlatform)
          const NavigationDestination(icon: Icon(Icons.document_scanner_outlined), label: 'Scan'),
        const NavigationDestination(icon: Icon(Icons.fact_check_outlined), label: 'Results'),
        const NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
      ]);
  }

  Widget _mobileBottomNavItem({
    required IconData icon,
    required String label,
    required String menu,
  }) {
    final active = _selectedMenu == menu;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedMenu = menu;
          });

          if (menu == 'Dashboard') {
            _loadDashboardStats();
          }
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.adminPrimary.withValues(alpha: 0.10)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: active
                      ? AppColors.adminPrimary
                      : AppColors.adminTextMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: active
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: active
                      ? AppColors.adminPrimary
                      : AppColors.adminTextMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardHeader({
    required bool isMobile,
  }) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: isMobile ? 112 : 124,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.adminPrimary,
            AppColors.adminPrimaryDark,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -26,
            top: -42,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.055),
              ),
            ),
          ),
          Positioned(
            right: 72,
            bottom: -66,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.035),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : 20,
              vertical: isMobile ? 15 : 17,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OFFICE OF STUDENT AFFAIRS AND SERVICES',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isMobile ? 9.5 : 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Admission Dashboard',
                        style: TextStyle(
                          fontSize: isMobile ? 22 : 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Welcome, ${widget.username}. Monitor applicants, exams, verification, and results in one place.',
                        maxLines: isMobile ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isMobile ? 10.5 : 11.5,
                          height: 1.35,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isMobile) ...[
                  const SizedBox(width: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatCurrentDate(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox({
    required _OsasStatData stat,
  }) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: 90,
      ),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: stat.backgroundColor,
        border: Border.all(
          color:
              AppColors.adminBorder,
        ),
        borderRadius:
            BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: 0.025,
            ),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: stat.iconBackground,
              borderRadius:
                  BorderRadius.circular(13),
            ),
            child: Icon(
              stat.icon,
              size: 21,
              color: stat.iconColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Text(
                  _isLoadingStats
                      ? '...'
                      : stat.value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight:
                        FontWeight.w800,
                    color:
                        AppColors.adminText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  stat.label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors
                        .adminTextMuted,
                    fontWeight:
                        FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.78,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chevron_right_rounded,
              color: stat.iconColor,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentApplicantsPanel() {
    return _dashboardPanel(
      title: 'Recent Applicants',
      icon: Icons.groups_2_outlined,
      trailing: TextButton.icon(
        onPressed: () {
          setState(() {
            _selectedMenu = 'Applicant Verification';
          });
        },
        icon: const Text(
          'View All',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        label: const Icon(
          Icons.arrow_forward_rounded,
          size: 16,
        ),
        style: TextButton.styleFrom(
          foregroundColor:
              AppColors.adminPrimary,
        ),
      ),
      child: _isLoadingStats
          ? const Padding(
              padding:
                  EdgeInsets.symmetric(
                vertical: 30,
              ),
              child:
                  CircularProgressIndicator(
                color:
                    AppColors.adminPrimary,
              ),
            )
          : _recentApplicants.isEmpty
              ? const Padding(
                  padding:
                      EdgeInsets.symmetric(
                    vertical: 28,
                  ),
                  child: Text(
                    'No applicant records available yet.',
                    style: TextStyle(
                      color: AppColors
                          .adminTextMuted,
                      fontSize: 12,
                    ),
                  ),
                )
              : Column(
                  children:
                      _recentApplicants
                          .asMap()
                          .entries
                          .map(
                    (entry) {
                      final index =
                          entry.key;
                      final applicant =
                          entry.value;

                      final name =
                          _applicantName(
                        applicant,
                      );

                      final email =
                          _applicantEmail(
                        applicant,
                      );

                      final code =
                          _applicantCode(
                        applicant,
                      );

                      return Column(
                        children: [
                          Padding(
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration:
                                      BoxDecoration(
                                    color: const Color(
                                      0xFFD8D5DD,
                                    ),
                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      10,
                                    ),
                                  ),
                                  child:
                                      const Icon(
                                    Icons
                                        .person_outline_rounded,
                                    color: AppColors
                                        .adminPrimary,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(
                                  width: 11,
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,
                                    children: [
                                      Text(
                                        name,
                                        maxLines:
                                            1,
                                        overflow:
                                            TextOverflow
                                                .ellipsis,
                                        style:
                                            const TextStyle(
                                          fontSize:
                                              12.5,
                                          fontWeight:
                                              FontWeight
                                                  .w700,
                                          color: AppColors
                                              .adminText,
                                        ),
                                      ),
                                      const SizedBox(
                                        height:
                                            2,
                                      ),
                                      Text(
                                        email,
                                        maxLines:
                                            1,
                                        overflow:
                                            TextOverflow
                                                .ellipsis,
                                        style:
                                            const TextStyle(
                                          fontSize:
                                              10.5,
                                          color: AppColors
                                              .adminTextMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(
                                  width: 10,
                                ),
                                Expanded(
                                  flex: 2,
                                  child:
                                      Align(
                                    alignment:
                                        Alignment
                                            .centerRight,
                                    child:
                                        Container(
                                      padding:
                                          const EdgeInsets
                                              .symmetric(
                                        horizontal:
                                            10,
                                        vertical:
                                            6,
                                      ),
                                      decoration:
                                          BoxDecoration(
                                        color:
                                            const Color(
                                          0xFFD8D5DD,
                                        ),
                                        borderRadius:
                                            BorderRadius
                                                .circular(
                                          20,
                                        ),
                                      ),
                                      child:
                                          Text(
                                        code,
                                        maxLines:
                                            1,
                                        overflow:
                                            TextOverflow
                                                .ellipsis,
                                        style:
                                            const TextStyle(
                                          fontSize:
                                              10.5,
                                          fontWeight:
                                              FontWeight
                                                  .w600,
                                          color: AppColors
                                              .adminTextMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (index !=
                              _recentApplicants
                                      .length -
                                  1)
                            const Divider(
                              height: 1,
                              color: AppColors
                                  .adminBorder,
                            ),
                        ],
                      );
                    },
                  ).toList(),
                ),
    );
  }

  Widget _buildApplicantStatusPanel() {
    final total = _qualified +
        _notQualified +
        _pendingResults;

    return _dashboardPanel(
      title: 'Applicant Status Overview',
      icon: Icons.donut_large_rounded,
      child: Column(
        children: [
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: SizedBox(
                  height: 168,
                  child: Stack(
                    alignment:
                        Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(
                          150,
                          150,
                        ),
                        painter:
                            _OsasDonutPainter(
                          values: [
                            _qualified,
                            _notQualified,
                            _pendingResults,
                          ],
                          colors: const [
                            Color(
                              0xFF22A65A,
                            ),
                            Color(
                              0xFFDC2626,
                            ),
                            Color(
                              0xFFD97706,
                            ),
                          ],
                          backgroundColor:
                              const Color(
                            0xFFC5C1CD,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize:
                            MainAxisSize.min,
                        children: [
                          Text(
                            _isLoadingStats
                                ? '...'
                                : total
                                    .toString(),
                            style:
                                const TextStyle(
                              fontSize: 27,
                              fontWeight:
                                  FontWeight
                                      .w800,
                              color: AppColors
                                  .adminText,
                            ),
                          ),
                          const Text(
                            'Total',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors
                                  .adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    _statusLegendRow(
                      color: const Color(
                        0xFF22A65A,
                      ),
                      label: 'Qualified',
                      value: _qualified,
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    _statusLegendRow(
                      color: const Color(
                        0xFFDC2626,
                      ),
                      label:
                          'Not Qualified',
                      value:
                          _notQualified,
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    _statusLegendRow(
                      color: const Color(
                        0xFFD97706,
                      ),
                      label: 'Pending',
                      value:
                          _pendingResults,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusLegendRow({
    required Color color,
    required String label,
    required int value,
  }) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color:
                  AppColors.adminTextMuted,
            ),
          ),
        ),
        Text(
          _isLoadingStats
              ? '...'
              : value.toString(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.adminText,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionsPanel() {
    final actions = _isMobilePlatform
        ? [
            _OsasActionData(
              icon: Icons.document_scanner_outlined,
              title: 'Scan Answer Sheet',
              subtitle:
                  'Capture the official standardized answer sheet using the phone camera',
              targetMenu: 'OMR Scanner',
              softColor: AppColors.background,
              iconColor: AppColors.adminPrimary,
            ),
            _OsasActionData(
              icon: Icons.how_to_reg_outlined,
              title: 'Verify Applicants',
              subtitle:
                  'Review applicant requirements and verification status',
              targetMenu: 'Applicant Verification',
              softColor: const Color(0xFFFFF7ED),
              iconColor: const Color(0xFFD97706),
            ),
            _OsasActionData(
              icon: Icons.bar_chart_outlined,
              title: 'View Results',
              subtitle:
                  'Check scores, stanines, and qualification results',
              targetMenu: 'Applicant Results',
              softColor: AppColors.surface,
              iconColor: const Color(0xFF2563EB),
            ),
          ]
        : [
            _OsasActionData(
              icon: Icons.assignment_outlined,
              title: 'Manage Exams',
              subtitle:
                  'Create and manage entrance examinations',
              targetMenu: 'Admission Exams',
              softColor: AppColors.background,
              iconColor: AppColors.adminPrimary,
            ),
            _OsasActionData(
              icon: Icons.school_outlined,
              title: 'Manage Programs',
              subtitle:
                  'Manage programs and qualification criteria',
              targetMenu: 'Admission Programs',
              softColor: const Color(0xFFF9EFFB),
              iconColor: const Color(0xFF8B3FA8),
            ),
            _OsasActionData(
              icon: Icons.how_to_reg_outlined,
              title: 'Verify Applicants',
              subtitle:
                  'Review and process applicant requirements',
              targetMenu: 'Applicant Verification',
              softColor: const Color(0xFFFFF7ED),
              iconColor: const Color(0xFFD97706),
            ),
            _OsasActionData(
              icon: Icons.bar_chart_outlined,
              title: 'View Results',
              subtitle:
                  'Check applicant results and qualifications',
              targetMenu: 'Applicant Results',
              softColor: AppColors.surface,
              iconColor: const Color(0xFF2563EB),
            ),
          ];

    return _dashboardPanel(
      title: 'Quick Actions',
      icon: Icons.bolt_rounded,
      subtitle: _isMobilePlatform
          ? 'Mobile tools are limited to scanning, verification, and results.'
          : 'Go directly to the tools you use most.',
      child: LayoutBuilder(
        builder: (
          context,
          constraints,
        ) {
          final columns = _isMobilePlatform
              ? 1
              : constraints.maxWidth >= 900
                  ? 4
                  : constraints.maxWidth >= 520
                      ? 2
                      : 1;

          const spacing = 12.0;

          final width =
              (constraints.maxWidth - ((columns - 1) * spacing)) / columns;

          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: actions.map(
              (action) {
                return SizedBox(
                  width: width,
                  child: _quickActionCard(
                    action,
                  ),
                );
              },
            ).toList(),
          );
        },
      ),
    );
  }

  Widget _quickActionCard(
    _OsasActionData action,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedMenu =
                action.targetMenu;
          });
        },
        borderRadius:
            BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: 112,
          ),
          padding:
              const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: action.softColor,
            borderRadius:
                BorderRadius.circular(14),
            border: Border.all(
              color:
                  AppColors.adminBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white
                      .withValues(
                    alpha: 0.78,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),
                child: Icon(
                  action.icon,
                  color:
                      action.iconColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment:
                      MainAxisAlignment.center,
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      action.title,
                      style:
                          const TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            FontWeight.w800,
                        color: AppColors
                            .adminText,
                      ),
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Text(
                      action.subtitle,
                      maxLines: 2,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        fontSize: 10.5,
                        height: 1.3,
                        color: AppColors
                            .adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons
                    .arrow_forward_ios_rounded,
                color: action.iconColor,
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dashboardPanel({
    required String title,
    required IconData icon,
    required Widget child,
    String? subtitle,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
        borderRadius:
            BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: 0.025,
            ),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(
                    0xFFD8D5DD,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    9,
                  ),
                ),
                child: Icon(
                  icon,
                  color:
                      AppColors.adminPrimary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      title,
                      style:
                          const TextStyle(
                        fontSize: 14.5,
                        fontWeight:
                            FontWeight.w800,
                        color: AppColors
                            .adminText,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(
                        height: 2,
                      ),
                      Text(
                        subtitle,
                        style:
                            const TextStyle(
                          fontSize: 10.5,
                          color: AppColors
                              .adminTextMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                trailing,
            ],
          ),
          const SizedBox(height: 9),
          child,
        ],
      ),
    );
  }

  Widget _sidebarItem(
    IconData icon,
    String label,
  ) {
    final isSelected = _selectedMenu == label;
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Padding(
      padding: EdgeInsets.only(
        left: isMobile ? 0 : 6,
        bottom: 4,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _selectedMenu = label;
            });

            if (label == 'Dashboard') {
              _loadDashboardStats();
            }

            if (isMobile && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
          borderRadius: isMobile
              ? BorderRadius.circular(14)
              : const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  bottomLeft: Radius.circular(24),
                ),
          child: SizedBox(
            height: 44,
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    end: isSelected ? 1.0 : 0.0,
                  ),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Align(
                      alignment: Alignment.centerRight,
                      child: FractionallySizedBox(
                        widthFactor: value,
                        heightFactor: 1,
                        alignment: Alignment.centerRight,
                        child: child,
                      ),
                    );
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isMobile
                          ? AppColors.textDark
                          : AppColors.adminBackground,
                      borderRadius: isMobile
                          ? BorderRadius.circular(14)
                          : const BorderRadius.only(
                              topLeft: Radius.circular(24),
                              bottomLeft: Radius.circular(24),
                            ),
                    ),
                  ),
                ),
                if (!isMobile)
                  Positioned(
                    right: -1,
                    top: -12,
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: isSelected ? 1 : 0,
                        child: const CustomPaint(
                          size: Size(12, 12),
                          painter: _SidebarConcaveCornerPainter(
                            isTop: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (!isMobile)
                  Positioned(
                    right: -1,
                    bottom: -12,
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: isSelected ? 1 : 0,
                        child: const CustomPaint(
                          size: Size(12, 12),
                          painter: _SidebarConcaveCornerPainter(
                            isTop: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                  ),
                  child: Row(
                    children: [
                      TweenAnimationBuilder<Color?>(
                        tween: ColorTween(
                          end: isSelected
                              ? AppColors.adminPrimary
                              : AppColors.textDark.withValues(alpha: 0.88),
                        ),
                        duration: const Duration(milliseconds: 220),
                        builder: (context, color, _) {
                          return Icon(
                            icon,
                            size: 19,
                            color: color,
                          );
                        },
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOut,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? AppColors.adminPrimary
                                : AppColors.textDark.withValues(alpha: 0.88),
                          ),
                          child: Text(
                            _menuDisplayLabel(label),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _menuDisplayLabel(String menuKey) {
    return menuKey;
  }

  String _formatCurrentDate() {
    final now = DateTime.now();

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    const weekdays = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];

    final weekday =
        weekdays[now.weekday - 1];

    final month =
        months[now.month - 1];

    return '$weekday, $month ${now.day}, ${now.year}';
  }

  String _applicantName(dynamic raw) {
    if (raw is! Map) {
      return 'Applicant';
    }

    final applicant =
        Map<String, dynamic>.from(raw);

    final firstName =
        (applicant['first_name'] ?? '')
            .toString()
            .trim();

    final lastName =
        (applicant['last_name'] ?? '')
            .toString()
            .trim();

    final fullName =
        '$firstName $lastName'.trim();

    if (fullName.isNotEmpty) {
      return fullName;
    }

    for (final key in [
      'full_name',
      'name',
      'username',
      'email',
    ]) {
      final value =
          (applicant[key] ?? '')
              .toString()
              .trim();

      if (value.isNotEmpty) {
        return value;
      }
    }

    return 'Applicant';
  }

  String _applicantEmail(dynamic raw) {
    if (raw is! Map) {
      return 'No email available';
    }

    final applicant =
        Map<String, dynamic>.from(raw);

    final email =
        (applicant['email'] ?? '')
            .toString()
            .trim();

    if (email.isNotEmpty) {
      return email;
    }

    final username =
        (applicant['username'] ?? '')
            .toString()
            .trim();

    if (username.isNotEmpty) {
      return username;
    }

    return 'No email available';
  }

  String _applicantCode(dynamic raw) {
    if (raw is! Map) {
      return 'Applicant';
    }

    final applicant =
        Map<String, dynamic>.from(raw);

    for (final key in [
      'applicant_code',
      'applicant_id',
      'student_number',
      'id',
    ]) {
      final value = applicant[key];

      if (value != null &&
          value.toString().trim().isNotEmpty) {
        return '#${value.toString()}';
      }
    }

    return 'Applicant';
  }
}

class _OsasStatData {
  final IconData icon;
  final String label;
  final String value;
  final Color backgroundColor;
  final Color iconBackground;
  final Color iconColor;

  const _OsasStatData({
    required this.icon,
    required this.label,
    required this.value,
    required this.backgroundColor,
    required this.iconBackground,
    required this.iconColor,
  });
}

class _OsasActionData {
  final IconData icon;
  final String title;
  final String subtitle;
  final String targetMenu;
  final Color softColor;
  final Color iconColor;

  const _OsasActionData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.targetMenu,
    required this.softColor,
    required this.iconColor,
  });
}

class _OsasDonutPainter extends CustomPainter {
  final List<int> values;
  final List<Color> colors;
  final Color backgroundColor;

  const _OsasDonutPainter({
    required this.values,
    required this.colors,
    required this.backgroundColor,
  });

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final center =
        Offset(
      size.width / 2,
      size.height / 2,
    );

    final radius =
        math.min(
              size.width,
              size.height,
            ) /
            2 -
        12;

    const strokeWidth = 22.0;

    final rect =
        Rect.fromCircle(
      center: center,
      radius: radius,
    );

    final backgroundPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2,
      false,
      backgroundPaint,
    );

    final total = values.fold<int>(
      0,
      (sum, value) => sum + value,
    );

    if (total <= 0) {
      return;
    }

    double startAngle =
        -math.pi / 2;

    for (int i = 0;
        i < values.length;
        i++) {
      final value = values[i];

      if (value <= 0) {
        continue;
      }

      final sweepAngle =
          (value / total) *
              math.pi *
              2;

      final paint = Paint()
        ..color = colors[i]
        ..style =
            PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(
    covariant _OsasDonutPainter oldDelegate,
  ) {
    return oldDelegate.values != values ||
        oldDelegate.colors != colors ||
        oldDelegate.backgroundColor !=
            backgroundColor;
  }
}

class _SidebarConcaveCornerPainter extends CustomPainter {
  final bool isTop;

  const _SidebarConcaveCornerPainter({
    required this.isTop,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.adminBackground
      ..style = PaintingStyle.fill;

    final path = Path();

    if (isTop) {
      // White cut-out above the active tab. This makes the maroon area
      // look like it has a rounded bottom-right corner.
      path
        ..moveTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          0,
        )
        ..close();
    } else {
      // White cut-out below the active tab. This makes the maroon area
      // look like it has a rounded top-right corner.
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..quadraticBezierTo(
          size.width,
          0,
          0,
          0,
        )
        ..close();
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SidebarConcaveCornerPainter oldDelegate) {
    return oldDelegate.isTop != isTop;
  }
}

