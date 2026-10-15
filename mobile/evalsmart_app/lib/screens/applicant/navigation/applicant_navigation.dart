part of '../applicant_dashboard.dart';

extension _ApplicantNavigationActions on _ApplicantDashboardState {
  Widget _buildContent() {
    switch (_selectedMenu) {
      case 'Admission Requirements':
        return Align(
          alignment: Alignment.topLeft,
          child: _buildAdmissionRequirementsPage(),
        );

      case 'Exam Schedule':
        return _buildExamSchedulePage();

      case 'My Result':
        return _buildResultPage();

      case 'Qualification':
        return _buildQualificationPage();

      case 'Settings':
        return _buildApplicantSettingsPage();

      default:
        return _buildDashboardHome();
    }
  }

  Widget _buildMobileScaffold() {
    Widget content;

    switch (_selectedMenu) {
      case 'Admission Requirements':
        content = _buildAdmissionRequirementsPage();
        break;
      case 'Exam Schedule':
        content = _buildExamSchedulePage();
        break;
      case 'My Result':
        content = _buildResultPage();
        break;
      case 'Qualification':
        content = _buildQualificationPage();
        break;
      case 'Settings':
        content = _buildApplicantSettingsPage();
        break;
      default:
        content = _buildMobileDashboardHome();
    }

    return MobilePortalScaffold(
      body: content,
      bottomNavigationBar: _buildMobileBottomNavigation(),
    );
  }

  Widget _buildApplicantSettingsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PortalHeader(
            portalLabel: 'APPLICANT PORTAL',
            title: 'Settings',
            subtitle: 'Manage your profile picture.',
          ),
          const SizedBox(height: 22),
          AccountProfileSection(
            token: widget.token,
            fallbackUsername: widget.username,
            roleLabel: 'Applicant',
            photoOnly: true,
          ),
        ],
      ),
    );
  }

  Future<void> _refreshMobileDashboard() async {
    await Future.wait([
      _loadAdmissionExams(),
      _loadMyBooking(),
      _loadMyResults(),
      _loadApplicantAdmissionIntakes(),
    ]);
  }

  Widget _buildMobileDashboardHome() {
    final latestResult = _myResults.isNotEmpty ? _myResults.first : null;
    final hasResult = latestResult != null;
    final status =
        latestResult?['qualification_status']?.toString() ?? 'PENDING';
    final isQualified = status == 'QUALIFIED';

    final stats = <Map<String, dynamic>>[
      {
        'label': 'Exam Status',
        'value': hasResult ? 'Processed' : 'Not Available',
        'icon': Icons.assignment_outlined,
      },
      {
        'label': 'Score',
        'value': hasResult
            ? '${latestResult['score'] ?? 0} / ${latestResult['total_items'] ?? 0}'
            : '--',
        'icon': Icons.grade_outlined,
      },
      {
        'label': 'Qualification',
        'value': hasResult
            ? (isQualified ? 'Qualified' : 'Not Qualified')
            : 'Pending',
        'icon': Icons.verified_outlined,
      },
      {
        'label': 'Schedule',
        'value': _myBooking == null ? 'Not Selected' : 'Selected',
        'icon': Icons.calendar_month_outlined,
      },
    ];

    return RefreshIndicator(
      onRefresh: _refreshMobileDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: MobilePortalHeader(eyebrow: 'APPLICANT PORTAL',
                title: 'Welcome, ${widget.username}', subtitle: 'Your admission progress at a glance',
                actions: [
                IconButton(tooltip: 'Refresh', onPressed: _refreshMobileDashboard,
                  icon: const Icon(Icons.refresh_rounded)),
                IconButton(tooltip: 'Logout', onPressed: _confirmLogout,
                  icon: const Icon(Icons.logout_rounded)),
              ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Overview',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Admission examination summary',
                    style: TextStyle(
                      color: AppColors.textGray,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  MobileMetricGrid(children: [
                for (final item in stats) _mobileStatCard(
                  label: item['label'] as String,
                  value: item['value'] as String,
                  icon: item['icon'] as IconData,
                ),
              ]),
                  const SizedBox(height: 24),
                  const Text(
                    'My Schedule',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildMyScheduleCard(),
                  const SizedBox(height: 24),
                  const Text(
                    'Quick Access',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Open the tools you use most.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _functionCard(
                    Icons.assignment_outlined,
                    'View Exam Result',
                    'Check your admission examination score.',
                    'My Result',
                  ),
                  _functionCard(
                    Icons.verified_outlined,
                    'Qualification Status',
                    'Check whether you qualified for admission.',
                    'Qualification',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mobileStatCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return MobileMetricCard(title: label, value: value, icon: icon);
  }

  Widget _buildMobileBottomNavigation() {
    int currentIndex;

    switch (_selectedMenu) {
      case 'Admission Requirements':
        currentIndex = 1;
        break;
      case 'Exam Schedule':
        currentIndex = 2;
        break;
      case 'My Result':
        currentIndex = 3;
        break;
      case 'Qualification':
        currentIndex = 4;
        break;
      case 'Settings':
        currentIndex = 5;
        break;
      default:
        currentIndex = 0;
    }

    return MobilePortalNavigation(
      selectedIndex: currentIndex,
      onSelected: (index) {
            final label = switch (index) {
              1 => 'Admission Requirements',
              2 => 'Exam Schedule',
              3 => 'My Result',
              4 => 'Qualification',
              5 => 'Settings',
              _ => 'Dashboard',
            };

            setState(() {
              _selectedMenu = label;
            });

            if (label == 'Dashboard') {
              _loadMyResults();
              _loadMyBooking();
            }

            if (label == 'Admission Requirements') {
              _loadApplicantAdmissionIntakes();
            }

            if (label == 'Exam Schedule') {
              _loadAdmissionExams();
              _loadMyBooking();
            }

            if (label == 'My Result' || label == 'Qualification') {
              _loadMyResults();
            }
          },
      items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.folder_open_outlined),
              activeIcon: Icon(Icons.folder_rounded),
              label: 'Requirements',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month_rounded),
              label: 'Schedule',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(Icons.assignment_rounded),
              label: 'Result',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.verified_outlined),
              activeIcon: Icon(Icons.verified_rounded),
              label: 'Status',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
    );
  }

  Widget _buildSidebar({
    bool isMobile = false,
  }) {
    return Container(
      width: isMobile
          ? double.infinity
          : 250,
      decoration: BoxDecoration(
        color: AdminColors.navigationPrimary,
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
                    color: AdminColors.adminSurface,
                    borderRadius:
                        BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: AdminColors.adminPrimary,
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
                          color: AdminColors.adminText,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Applicant Portal',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AdminColors.adminTextMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _sidebarItem(Icons.dashboard_outlined, 'Dashboard'),
          _sidebarItem(Icons.folder_open_outlined, 'Admission Requirements'),
          _sidebarItem(Icons.calendar_month_outlined, 'Exam Schedule'),
          _sidebarItem(Icons.assignment_outlined, 'My Result'),
          _sidebarItem(Icons.verified_outlined, 'Qualification'),
          _sidebarItem(Icons.settings_outlined, 'Settings'),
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
                  color: AdminColors.adminSurface.withValues(alpha: 0.72),
                  border: Border.all(
                    color: AdminColors.adminBorder,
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
                        color: AdminColors.adminPrimarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: AdminColors.adminPrimary,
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
                              color: AdminColors.adminText,
                              fontSize: 12.5,
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Applicant',
                            style: TextStyle(
                              color: AdminColors.adminTextMuted,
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

            if (label == 'My Result' ||
                label == 'Qualification' ||
                label == 'Dashboard') {
              _loadMyResults();
            }

            if (label == 'Admission Requirements') {
              _loadApplicantAdmissionIntakes();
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
                          ? AdminColors.adminSurface
                          : AdminColors.adminBackground,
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
                          painter: _ApplicantSidebarConcaveCornerPainter(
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
                          painter: _ApplicantSidebarConcaveCornerPainter(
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
                              ? AdminColors.adminPrimary
                              : AdminColors.adminText.withValues(alpha: 0.78),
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
                                ? AdminColors.adminPrimary
                                : AdminColors.adminText.withValues(alpha: 0.78),
                          ),
                          child: Text(
                            label,
                            maxLines: 2,
                            softWrap: true,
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

  Widget _buildDashboardHome() {
    final isCompact = MediaQuery.sizeOf(context).width < 950;
    final busy = _isLoadingRequirements ||
        _isLoadingResults ||
        _dashboardBookingLoading ||
        _dashboardExamsLoading;
    final failed = _dashboardRequirementsError ||
        _dashboardResultsError ||
        _dashboardBookingError ||
        _dashboardExamsError;

    Map<String, dynamic>? intake;
    for (final item in _admissionIntakes) {
      if (item['id'] == _selectedIntakeId) {
        intake = Map<String, dynamic>.from(item);
        break;
      }
    }

    final status = (_applicantApplication?['verification_status'] ??
            intake?['verification_status'] ??
            'NOT_SUBMITTED')
        .toString()
        .toUpperCase();
    final verified = status == 'VERIFIED' || status == 'VALID';
    final reviewing = status == 'FOR_VERIFICATION' || status == 'PENDING';
    final needsUpdate = status == 'INCOMPLETE' ||
        status == 'INVALID' ||
        status == 'REJECTED';
    final applied = intake?['has_applied'] == true ||
        _applicantApplication != null;
    final remarks = (_applicantApplication?['remarks'] ?? '').toString().trim();

    final examIds = _admissionExams
        .where((exam) =>
            exam['intake']?.toString() == _selectedIntakeId?.toString())
        .map((exam) => exam['id'].toString())
        .toSet();
    final results = _myResults
        .where((result) => examIds.contains(result['exam'].toString()))
        .toList();
    results.sort((a, b) => (b['processed_at'] ?? '')
        .toString()
        .compareTo((a['processed_at'] ?? '').toString()));

    final result = results.isEmpty ? null : results.first;
    final booking = _myBooking != null &&
            examIds.contains(_myBooking!['exam_id'].toString())
        ? _myBooking
        : null;
    final qualification =
        (result?['qualification_status'] ?? 'PENDING').toString().toUpperCase();
    final finalDecision = qualification == 'QUALIFIED' ||
        qualification == 'NOT_QUALIFIED';
    // The stepper reflects the real applicant flow:
    // requirements -> verification -> schedule -> result -> qualification.
    // `progressIndex` is the currently active step; all lower steps are done.
    final progressIndex = result != null
        ? (finalDecision ? 4 : 3)
        : booking != null
            ? 3
            : verified
                ? 2
                : reviewing
                    ? 1
                    : 0;

    var nextTitle = 'Submit your admission requirements';
    var nextDescription =
        'Upload the required documents to begin verification.';
    var nextButton = 'Upload Requirements';
    var nextPage = 'Admission Requirements';

    if (intake == null) {
      nextTitle = 'No admission application available';
      nextDescription =
          'Open Admission Requirements to view available applications.';
      nextButton = 'View Requirements';
    } else if (!applied) {
      nextTitle = 'Start your admission application';
      nextDescription =
          'Choose an available application before uploading requirements.';
      nextButton = 'Start Application';
    } else if (needsUpdate) {
      nextTitle = 'Update your admission requirements';
      nextDescription =
          'Review the OSAS remarks and resubmit the requested documents.';
      nextButton = 'Update Requirements';
    } else if (reviewing) {
      nextTitle = 'Your requirements are under review';
      nextDescription = 'OSAS will verify your submitted documents.';
      nextButton = 'View Requirements';
    } else if (verified) {
      nextTitle = 'Select your exam schedule';
      nextDescription =
          'Your requirements are verified. Choose an available schedule.';
      nextButton = 'Select Schedule';
      nextPage = 'Exam Schedule';
    }

    if (booking != null) {
      nextTitle = 'Prepare for your admission exam';
      nextDescription =
          'Review your selected schedule and attend at the assigned time.';
      nextButton = 'View Schedule';
      nextPage = 'Exam Schedule';
    }

    if (result != null) {
      nextTitle = finalDecision
          ? 'Your qualification result is available'
          : 'Your exam result is available';
      nextDescription = finalDecision
          ? 'Open Qualification to review your admission outcome.'
          : 'View your processed score while awaiting qualification.';
      nextButton = finalDecision ? 'View Qualification' : 'View Result';
      nextPage = finalDecision ? 'Qualification' : 'My Result';
    }

    final statusLabel = <String, String>{
          'NOT_SUBMITTED': 'Not Submitted',
          'FOR_VERIFICATION': 'For Verification',
          'PENDING': 'For Verification',
          'VERIFIED': 'Verified',
          'VALID': 'Verified',
          'INCOMPLETE': 'Incomplete',
          'INVALID': 'Invalid',
          'REJECTED': 'Rejected',
        }[status] ??
        status.replaceAll('_', ' ');
    final statusColor = verified
        ? const Color(0xFF15803D)
        : needsUpdate
            ? const Color(0xFFB42318)
            : const Color(0xFFB45309);

    final labels = const [
      'Requirements',
      'Verification',
      'Exam Schedule',
      'Exam Result',
      'Qualification',
    ];

    return RefreshIndicator(
      onRefresh: _refreshMobileDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          isCompact ? 18 : 24,
          isCompact ? 18 : 22,
          isCompact ? 18 : 24,
          40,
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminPageHeading(
                  title: 'Dashboard',
                  subtitle:
                      'Welcome back, ${widget.username}. Track your admission application, exam schedule, and results.',
                  actions: [
                    OutlinedButton.icon(
                      onPressed: busy ? null : _refreshMobileDashboard,
                      icon: busy
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Refresh'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
            _dashboardCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Admission Progress',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.adminText,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (busy) const LinearProgressIndicator(color: AppColors.adminPrimary),
                  if (failed && !busy)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Could not load the latest admission status.',
                              style: TextStyle(color: Color(0xFFB42318)),
                            ),
                          ),
                          TextButton(
                            onPressed: _refreshMobileDashboard,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final narrow = constraints.maxWidth < 650;
                      final steps = List.generate(labels.length, (index) {
                        final done = !busy && !failed && index < progressIndex;
                        final active = !busy && !failed && index == progressIndex;
                        final circle = Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: done || active
                                ? AdminColors.adminPrimary
                                : AdminColors.adminSurfaceMuted,
                          ),
                          child: done
                              ? const Icon(Icons.check, color: Colors.white, size: 20)
                              : Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: active
                                        ? Colors.white
                                        : AdminColors.adminTextMuted,
                                  ),
                                ),
                        );
                        final label = Text(
                          labels[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: done || active
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: AdminColors.adminText,
                          ),
                        );
                        return narrow
                            ? Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  children: [circle, const SizedBox(width: 12), label],
                                ),
                              )
                            : Expanded(
                                child: Column(
                                  children: [circle, const SizedBox(height: 10), label],
                                ),
                              );
                      });

                      if (narrow) return Column(children: steps);
                      return Stack(
                        children: [
                          Positioned(
                            top: 20,
                            left: constraints.maxWidth / 10,
                            right: constraints.maxWidth / 10,
                            child: Container(
                              height: 2,
                              color: AdminColors.adminBorder,
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: steps,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _dashboardColumns(
              [
                _dashboardCard(
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _dashboardIcon(Icons.description_outlined),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Next Step',
                              style: TextStyle(
                                fontSize: 13,
                                color: AdminColors.adminTextMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              busy ? 'Loading your admission progress…' : nextTitle,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AdminColors.adminText,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              busy ? 'Please wait while your records load.' : nextDescription,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AdminColors.adminTextMuted,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.adminPrimary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              onPressed: busy
                                  ? null
                                  : () => _dashboardNavigate(nextPage),
                              child: Text(nextButton),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  color: AdminColors.adminPrimarySoft,
                ),
                _dashboardCard(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Requirements Status',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.adminText,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              verified
                                  ? Icons.check_circle_outline
                                  : Icons.info_outline,
                              color: statusColor,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                busy ? 'Loading…' : statusLabel,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      TextButton(
                        onPressed: () => _dashboardNavigate('Admission Requirements'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.adminPrimary,
                          padding: EdgeInsets.zero,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('View Requirements'),
                            Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                      if (!busy && remarks.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          'OSAS remarks: $remarks',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AdminColors.adminTextMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              flex: const [2, 1],
            ),
            const SizedBox(height: 16),
            _dashboardCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Exam Schedule',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.adminText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _dashboardIcon(Icons.calendar_month_outlined),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              busy
                                  ? 'Loading schedule…'
                                  : booking == null
                                      ? 'No schedule selected'
                                      : (booking['exam_title'] ??
                                              'Admission Examination')
                                          .toString(),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AdminColors.adminText,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              booking == null
                                  ? 'Complete verification before booking your exam.'
                                  : '${booking['schedule_date'] ?? ''} • ${booking['start_time'] ?? ''} – ${booking['end_time'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AdminColors.adminTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Open exam schedules',
                        onPressed: () => _dashboardNavigate('Exam Schedule'),
                        icon: const Icon(
                          Icons.chevron_right,
                          color: AppColors.adminPrimary,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _dashboardColumns(
              [
                _dashboardMetric(
                  'Exam Status',
                  result != null
                      ? 'Processed'
                      : booking != null
                          ? 'Scheduled'
                          : 'Not Scheduled',
                  Icons.description_outlined,
                ),
                _dashboardMetric(
                  'Score',
                  result == null
                      ? 'Awaiting score'
                      : '${result['score'] ?? 0} / ${result['total_items'] ?? 0}',
                  Icons.bar_chart_rounded,
                ),
                _dashboardMetric(
                  'Qualification',
                  qualification == 'QUALIFIED'
                      ? 'Qualified'
                      : qualification == 'NOT_QUALIFIED'
                          ? 'Not Qualified'
                          : 'Pending',
                  Icons.workspace_premium_outlined,
                ),
              ],
              breakpoint: 750,
            ),
            const SizedBox(height: 16),
            _dashboardColumns(
              [
                _dashboardLink(
                  'View Exam Result',
                  'Check your admission examination score.',
                  Icons.description_outlined,
                  'My Result',
                ),
                _dashboardLink(
                  'Qualification Status',
                  'Check your admission qualification status.',
                  Icons.workspace_premium_outlined,
                  'Qualification',
                ),
              ],
              breakpoint: 750,
            ),
            const SizedBox(height: 8),
            const Text(
              'Applicant dashboard • Your admission journey at a glance.',
              style: TextStyle(
                fontSize: 11,
                color: AdminColors.adminTextMuted,
              ),
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dashboardCard(Widget child, {Color? color}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: color == null
          ? AdminDesign.panel
          : BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AdminColors.adminBorder),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12326483),
                  blurRadius: 18,
                  offset: Offset(0, 7),
                ),
              ],
            ),
      child: child,
    );
  }

  Widget _dashboardIcon(IconData icon) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: AdminColors.adminPrimarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: AdminColors.adminPrimary, size: 26),
    );
  }

  Widget _dashboardColumns(
    List<Widget> children, {
    List<int>? flex,
    double breakpoint = 900,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                if (index > 0) const SizedBox(height: 14),
                children[index],
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0) const SizedBox(width: 14),
              Expanded(
                flex: flex?[index] ?? 1,
                child: children[index],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _dashboardMetric(String title, String value, IconData icon) {
    return _dashboardCard(
      Row(
        children: [
          _dashboardIcon(icon),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.adminText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardLink(
    String title,
    String subtitle,
    IconData icon,
    String page,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _dashboardNavigate(page),
        child: _dashboardCard(
          Row(
            children: [
              _dashboardIcon(icon),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AdminColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AdminColors.adminTextMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _dashboardNavigate(String page) {
    setState(() => _selectedMenu = page);

    if (page == 'Admission Requirements') {
      _loadApplicantAdmissionIntakes();
    }
    if (page == 'Exam Schedule') {
      _loadAdmissionExams();
      _loadMyBooking();
    }
    if (page == 'My Result' || page == 'Qualification') {
      _loadMyResults();
    }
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
          onTap: _confirmLogout,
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
                  color: AdminColors.adminText,
                ),
                const SizedBox(width: 11),
                const Text(
                  'Logout',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AdminColors.adminText,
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
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to log out?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}

class _ApplicantSidebarConcaveCornerPainter extends CustomPainter {
  final bool isTop;

  const _ApplicantSidebarConcaveCornerPainter({
    required this.isTop,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AdminColors.adminBackground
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
  bool shouldRepaint(covariant _ApplicantSidebarConcaveCornerPainter oldDelegate) {
    return oldDelegate.isTop != isTop;
  }
}
