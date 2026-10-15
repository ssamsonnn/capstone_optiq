part of '../instructor_dashboard.dart';

extension _InstructorNavigationActions on _InstructorDashboardState {
  // =========================================================
  // MOBILE: intentionally limited to the tasks that make sense
  // on a phone. Full exam/question/subject management remains
  // available on the web/desktop Instructor portal.
  // =========================================================

  Widget _buildMobileScaffold() {
    Widget content;

    switch (_selectedMenu) {
      case 'OMR Scanner':
        content = InstructorAcademicScannerScreen(token: widget.token);
        break;
      case 'Results':
        content = _buildMobileResults();
        break;
      case 'Settings':
        content = _buildMobileSettings();
        break;
      default:
        content = _buildMobileDashboard();
    }

    return MobilePortalScaffold(
      title: _selectedMenu == 'Dashboard' ? 'EvalSmart Instructor' : _mobileMenuLabel(_selectedMenu),
      drawer: _buildMobileDrawer(),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: KeyedSubtree(
          key: ValueKey<String>('${_selectedMenu}-${_selectedSubject?['id'] ?? 'none'}'),
          child: content,
        ),
      ),
      bottomNavigationBar: _buildMobileBottomNavigation(),
    );
  }

  String _mobileMenuLabel(String menu) {
    switch (menu) {
      case 'OMR Scanner':
        return 'OMR Scanner';
      case 'Results':
        return 'Results';
      case 'Settings':
        return 'Settings';
      default:
        return 'Dashboard';
    }
  }

  Widget _buildMobileDrawer() {
    return Container(
      color: AppColors.adminPrimary,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EvalSmart',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Instructor Portal',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _mobileDrawerItem(
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
            menu: 'Dashboard',
          ),
          _mobileDrawerItem(
            icon: Icons.document_scanner_outlined,
            label: 'OMR Scanner',
            menu: 'OMR Scanner',
          ),
          _mobileDrawerItem(
            icon: Icons.fact_check_outlined,
            label: 'Results',
            menu: 'Results',
          ),
          _mobileDrawerItem(
            icon: Icons.settings_outlined,
            label: 'Settings',
            menu: 'Settings',
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Instructor',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.68),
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
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
                Future.microtask(_confirmLogout);
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 19,
                      color: Colors.white.withValues(alpha: 0.90),
                    ),
                    const SizedBox(width: 11),
                    Text(
                      'Log Out',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.90),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileDrawerItem({
    required IconData icon,
    required String label,
    required String menu,
  }) {
    final active = _selectedMenu == menu;

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).pop();
            setState(() {
              _selectedMenu = menu;
              _selectedSubject = null;
              _selectedSubjectTab = 'Overview';
            });
            if (menu == 'Dashboard') {
              _loadSubjects();
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 19,
                  color: active
                      ? AppColors.adminPrimary
                      : Colors.white.withValues(alpha: 0.88),
                ),
                const SizedBox(width: 11),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active
                        ? AppColors.adminPrimary
                        : Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileDashboard() {
    final visibleSubjects = _subjects.take(3).toList();

    return RefreshIndicator(
      color: AppColors.adminPrimary,
      onRefresh: () => _loadSubjects(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MobilePortalHeader(eyebrow: 'INSTRUCTOR PORTAL', title: 'Welcome, ${widget.username}', subtitle: 'Scan answer sheets and review recorded results.'),
            const SizedBox(height: 16),
            MobileMetricGrid(children: [
_mobileStatCard(
                    title: 'Subjects',
                    value: _isLoadingSubjects ? '...' : '${_subjects.length}',
                    icon: Icons.menu_book_outlined,
                  ),
_mobileStatCard(
                    title: 'Students',
                    value: _isLoadingSubjects ? '...' : '${_totalStudents()}',
                    icon: Icons.people_outline_rounded,
                  ),
]),
            const SizedBox(height: 14),
            _buildMobileScanAction(),
            const SizedBox(height: 14),
            _buildMobileQuickTools(),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Assigned Subjects',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.adminText,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Read-only summary on mobile',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.adminTextMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_subjects.length > 3)
                  Text(
                    '${_subjects.length} total',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.adminPrimary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (_isLoadingSubjects)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.adminPrimary,
                  ),
                ),
              )
            else if (_subjectError != null && _subjects.isEmpty)
              _mobileEmptyCard(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to load subjects',
                subtitle: _subjectError!,
              )
            else if (_subjects.isEmpty)
              _mobileEmptyCard(
                icon: Icons.menu_book_outlined,
                title: 'No assigned subjects',
                subtitle: 'Your assigned subjects will appear here.',
              )
            else
              ...visibleSubjects.map(
                (subject) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _mobileSubjectSummaryCard(subject),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _mobileStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return MobileMetricCard(title: title, value: value, icon: icon);
  }

  Widget _buildMobileScanAction() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedMenu = 'OMR Scanner';
            _selectedSubject = null;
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
                      'Use the phone camera to scan academic OMR sheets.',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFFF5DDE3),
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
                  color: Colors.white,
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
    return MobileMetricGrid(children: [
_mobileToolCard(
            icon: Icons.fact_check_outlined,
            title: 'View',
            subtitle: 'Results',
            menu: 'Results',
          ),
_mobileToolCard(
            icon: Icons.settings_outlined,
            title: 'Account',
            subtitle: 'Settings',
            menu: 'Settings',
          ),
]);
  }

  Widget _mobileToolCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String menu,
  }) {
    return MobileActionTile(icon: icon, title: title, subtitle: subtitle, onTap: () {
          setState(() {
            _selectedMenu = menu;
            _selectedSubject = null;
          });
        });
  }

  Widget _mobileSubjectSummaryCard(Map<String, dynamic> subject) {
    final code = subject['code']?.toString() ?? '';
    final name = subject['name']?.toString() ?? 'Subject';
    final enrolled = _toInt(subject['enrolled_students']) ?? 0;
    final subjectId = _toInt(subject['id']);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: subjectId == null
            ? null
            : () {
                setState(() {
                  _selectedMenu = 'Results';
                  _selectedSubject = subject;
                  _selectedSubjectTab = 'Results';
                });
                _loadAcademicResultsForSubject(subjectId);
              },
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.adminBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.adminPrimarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.menu_book_outlined,
                  color: AppColors.adminPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (code.isNotEmpty)
                      Text(
                        code,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.adminPrimary,
                        ),
                      ),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$enrolled enrolled student${enrolled == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.adminTextMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileResults() {
    final selected = _selectedSubject;

    if (selected == null) {
      return RefreshIndicator(
        color: AppColors.adminPrimary,
        onRefresh: () => _loadSubjects(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Academic Results',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.adminText,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Choose a subject to view confirmed OMR scores and analytics.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.adminTextMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              if (_isLoadingSubjects)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.adminPrimary,
                    ),
                  ),
                )
              else if (_subjects.isEmpty)
                _mobileEmptyCard(
                  icon: Icons.menu_book_outlined,
                  title: 'No assigned subjects',
                  subtitle: 'There are no subjects available for results yet.',
                )
              else
                ..._subjects.map(
                  (subject) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _mobileSubjectSummaryCard(subject),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    final code = selected['code']?.toString() ?? '';
    final name = selected['name']?.toString() ?? 'Subject';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _selectedSubject = null;
                    _selectedSubjectTab = 'Overview';
                    _academicResults = [];
                    _academicResultsError = null;
                  });
                },
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.adminPrimary,
                  side: const BorderSide(color: AppColors.adminBorder),
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (code.isNotEmpty)
                      Text(
                        code,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.adminPrimary,
                        ),
                      ),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.adminText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildAcademicResults(selected),
        ],
      ),
    );
  }

  Widget _buildMobileSettings() {
    return _buildSettings(compact: true);
  }

  Widget _buildMobileBottomNavigation() {
    const menus = ['Dashboard', 'OMR Scanner', 'Results'];
    final index = menus.indexOf(_selectedMenu);
    // Settings remains available in the drawer; do not mark Home as selected.
    if (index < 0) return _buildUnselectedMobileBottomNavigation();
    return MobilePortalNavigation(
      selectedIndex: index,
      onSelected: (index) {
        final menu = menus[index];

          setState(() {
            _selectedMenu = menu;
            _selectedSubject = null;
            _selectedSubjectTab = 'Overview';
          });
          if (menu == 'Dashboard') {
            _loadSubjects();
          }
        
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.document_scanner_outlined), activeIcon: Icon(Icons.document_scanner_rounded), label: 'Scan'),
        BottomNavigationBarItem(icon: Icon(Icons.fact_check_outlined), activeIcon: Icon(Icons.fact_check_rounded), label: 'Results'),
      ],
    );
  }

  Widget _buildUnselectedMobileBottomNavigation() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 9),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: AppColors.adminBorder),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _mobileBottomNavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                menu: 'Dashboard',
              ),
            ),
            Expanded(
              child: _mobileBottomNavItem(
                icon: Icons.document_scanner_rounded,
                label: 'Scan',
                menu: 'OMR Scanner',
              ),
            ),
            Expanded(
              child: _mobileBottomNavItem(
                icon: Icons.fact_check_rounded,
                label: 'Results',
                menu: 'Results',
              ),
            ),
          ],
        ),
      ),
    );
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
            _selectedSubject = null;
            _selectedSubjectTab = 'Overview';
          });
          if (menu == 'Dashboard') {
            _loadSubjects();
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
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
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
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

  Widget _mobileEmptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return MobileEmptyCard(icon: icon, title: title, subtitle: subtitle);
  }

  // =========================================================
  // DESKTOP / WEB CONTENT
  // =========================================================

  Widget _buildContent() {
    Widget page;
    String pageKey;

    if (_selectedSubject != null) {
      final subjectId =
          _selectedSubject?['id']?.toString() ?? 'selected';

      page = _buildSubjectDetails();
      pageKey = 'subject-$subjectId-$_selectedSubjectTab';
    } else {
      switch (_selectedMenu) {
        case 'My Subjects':
          page = _buildMySubjects();
          pageKey = 'my-subjects';
          break;

        case 'OMR Scanner':
          page = InstructorAcademicScannerScreen(token: widget.token);
          pageKey = 'omr-scanner';
          break;

        case 'Settings':
          page = _buildSettings();
          pageKey = 'settings';
          break;

        default:
          page = _buildDashboard();
          pageKey = 'dashboard';
      }
    }

    return AnimatedSwitcher(
      duration: const Duration(
        milliseconds: 250,
      ),
      reverseDuration: const Duration(
        milliseconds: 180,
      ),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (
        currentChild,
        previousChildren,
      ) {
        return Stack(
          alignment: Alignment.topLeft,
          fit: StackFit.expand,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (
        child,
        animation,
      ) {
        final slideAnimation =
            Tween<Offset>(
          begin: const Offset(
            0.012,
            0,
          ),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
        );

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: slideAnimation,
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<String>(
          pageKey,
        ),
        child: page,
      ),
    );
  }

  // =========================================================
  // DESKTOP / WEB SIDEBAR
  // =========================================================

  Widget _buildSidebar() {
    return Container(
      width: 250,
      decoration: const BoxDecoration(
        color: AdminColors.navigationPrimary,
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 18, 0, 16),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                left: 10,
                right: 18,
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AdminColors.adminSurface,
                      borderRadius: BorderRadius.circular(
                        12,
                      ),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: AdminColors.adminPrimary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(
                    width: 12,
                  ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EvalSmart',
                          style: TextStyle(
                            color: AdminColors.adminText,
                            fontSize: 19,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                        SizedBox(
                          height: 2,
                        ),
                        Text(
                          'Instructor Portal',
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

            const SizedBox(height: 18),

            _sidebarItem(
              Icons.dashboard_rounded,
              'Dashboard',
            ),

            _sidebarItem(
              Icons.menu_book_rounded,
              'My Subjects',
            ),

            _sidebarItem(
              Icons.document_scanner_rounded,
              'OMR Scanner',
            ),

            _sidebarItem(
              Icons.settings_rounded,
              'Settings',
            ),

            const Spacer(),

            Padding(
              padding: const EdgeInsets.only(
                left: 8,
                right: 16,
                bottom: 10,
              ),
              child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.adminText.withValues(alpha: 0.10),
                border: Border.all(
                  color: AdminColors.adminText.withValues(alpha: 0.12),
                ),
                borderRadius: BorderRadius.circular(14),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AdminColors.adminText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Instructor',
                          style: TextStyle(
                            color: AdminColors.adminText.withValues(alpha: 0.68),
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
            InkWell(
              onTap: _confirmLogout,
              borderRadius: BorderRadius.circular(9),
              child: const Padding(
                padding: EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      color: AdminColors.adminText,
                      size: 19,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Logout',
                      style: TextStyle(
                        color: AdminColors.adminText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sidebarItem(
    IconData icon,
    String label,
  ) {
    final isSelected =
        _selectedMenu == label && _selectedSubject == null;

    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _selectedMenu = label;
              _selectedSubject = null;
              _selectedSubjectTab = 'Overview';
            });

            if (label == 'Dashboard' || label == 'My Subjects') {
              _loadSubjects();
            }
          },
          borderRadius: const BorderRadius.only(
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
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.adminBackground,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        bottomLeft: Radius.circular(24),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -1,
                  top: -12,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: isSelected ? 1 : 0,
                      child: const CustomPaint(
                        size: Size(12, 12),
                        painter: _InstructorSidebarConcaveCornerPainter(
                          isTop: true,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -1,
                  bottom: -12,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: isSelected ? 1 : 0,
                      child: const CustomPaint(
                        size: Size(12, 12),
                        painter: _InstructorSidebarConcaveCornerPainter(
                          isTop: false,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Row(
                    children: [
                      TweenAnimationBuilder<Color?>(
                        tween: ColorTween(
                          end: isSelected
                              ? AppColors.adminPrimary
                              : AdminColors.adminText.withValues(alpha: 0.78),
                        ),
                        duration: const Duration(milliseconds: 220),
                        builder: (context, color, _) {
                          return Icon(icon, size: 19, color: color);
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
                                : AdminColors.adminText.withValues(alpha: 0.78),
                          ),
                          child: Text(label),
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

  Widget _buildInstructorPageHeader({
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return AdminPageHeading(
      title: title,
      subtitle: subtitle,
      actions: trailing == null
          ? const []
          : [trailing],
    );
  }

  // =========================================================
  // DESKTOP / WEB DASHBOARD
  // =========================================================

  Widget _buildDashboard() {
    return Container(
      color: AdminColors.adminBackground,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          24,
          22,
          24,
          40,
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(
              maxWidth: 1480,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                AdminPageHeading(
                  title: 'Dashboard',
                  subtitle:
                      'Welcome back, ${widget.username}. Manage your subjects, students, schedules, and assessments here.',
                  actions: [
                    OutlinedButton.icon(
                      onPressed: _isRefreshingSubjects
                          ? null
                          : () {
                              _loadSubjects();
                            },
                      icon: _isRefreshingSubjects
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.refresh_rounded,
                              size: 17,
                            ),
                      label: const Text('Refresh'),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 26,
                ),

                AdminMetricGrid(
                  children: [
                    AdminMetricCard(
                      title: 'My Subjects',
                      value: '${_subjects.length}',
                      detail: 'Subjects you currently manage',
                      icon: Icons.menu_book_rounded,
                    ),
                    AdminMetricCard(
                      title: 'Enrolled Students',
                      value: '${_totalStudents()}',
                      detail: 'Students across your subjects',
                      icon: Icons.groups_2_rounded,
                    ),
                  ],
                ),

                const SizedBox(
                  height: 22,
                ),

                LayoutBuilder(
                  builder: (
                    context,
                    constraints,
                  ) {
                    final isWide =
                        constraints.maxWidth >=
                        1050;

                    if (!isWide) {
                      return Column(
                        children: [
                          _desktopWeeklyTimetable(),
                          const SizedBox(
                            height: 16,
                          ),
                          _desktopUpcomingActivities(),
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child:
                              _desktopWeeklyTimetable(),
                        ),
                        const SizedBox(
                          width: 16,
                        ),
                        Expanded(
                          flex: 2,
                          child:
                              _desktopUpcomingActivities(),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(
                  height: 22,
                ),

                _desktopSubjectSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _desktopMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
  }) {
    const primaryMaroon = AdminColors.adminPrimary;
    const softMaroon = AdminColors.adminPrimarySoft;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;
    const border = AdminColors.adminBorder;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 132,
      ),
      padding: const EdgeInsets.all(
        20,
      ),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.025,
            ),
            blurRadius: 14,
            offset: const Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: softMaroon,
              borderRadius:
                  BorderRadius.circular(
                13,
              ),
            ),
            child: Icon(
              icon,
              color: primaryMaroon,
              size: 24,
            ),
          ),
          const SizedBox(
            width: 16,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style:
                      const TextStyle(
                    color: mutedText,
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  value,
                  style:
                      const TextStyle(
                    color: darkText,
                    fontSize: 27,
                    height: 1,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
                const SizedBox(
                  height: 7,
                ),
                Text(
                  subtitle,
                  style:
                      const TextStyle(
                    color: mutedText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<String> _dashboardScheduleDays(
    Map<String, dynamic> subject,
  ) {
    final raw =
        subject['schedule_days'];

    if (raw is! List) {
      return [];
    }

    return raw
        .map(
          (item) =>
              item.toString().trim().toUpperCase(),
        )
        .where(
          (day) => day.isNotEmpty,
        )
        .toList();
  }

  int? _dashboardTimeMinutes(
    dynamic value,
  ) {
    final text =
        value?.toString().trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final parts =
        text.split(':');

    if (parts.length < 2) {
      return null;
    }

    final hour =
        int.tryParse(
      parts[0],
    );

    final minute =
        int.tryParse(
      parts[1],
    );

    if (
      hour == null ||
      minute == null
    ) {
      return null;
    }

    return (
      hour * 60 +
      minute
    );
  }

  String _dashboardFriendlyTime(
    dynamic value,
  ) {
    final minutes =
        _dashboardTimeMinutes(
      value,
    );

    if (minutes == null) {
      return (
        value?.toString().trim() ??
        ''
      );
    }

    final hour =
        minutes ~/ 60;

    final minute =
        minutes % 60;

    final displayHour =
        hour % 12 == 0
            ? 12
            : hour % 12;

    final period =
        hour < 12
            ? 'AM'
            : 'PM';

    return (
      '$displayHour:'
      '${minute.toString().padLeft(2, '0')} '
      '$period'
    );
  }

  String _dashboardScheduleTime(
    Map<String, dynamic> subject,
  ) {
    final start =
        _dashboardFriendlyTime(
      subject[
          'schedule_start_time'],
    );

    final end =
        _dashboardFriendlyTime(
      subject[
          'schedule_end_time'],
    );

    if (
      start.isNotEmpty &&
      end.isNotEmpty
    ) {
      return '$start - $end';
    }

    return (
      subject['schedule']
              ?.toString()
              .trim() ??
          ''
    );
  }

  String _dashboardMonthShort(
    int month,
  ) {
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

    return months[
      month - 1
    ];
  }

  String _dashboardWeekRangeLabel() {
    final end =
        _dashboardWeekStart.add(
      const Duration(
        days: 4,
      ),
    );

    if (
      _dashboardWeekStart.month ==
          end.month &&
      _dashboardWeekStart.year ==
          end.year
    ) {
      return (
        '${_dashboardMonthShort(_dashboardWeekStart.month)} '
        '${_dashboardWeekStart.day} - '
        '${end.day}, '
        '${end.year}'
      );
    }

    return (
      '${_dashboardMonthShort(_dashboardWeekStart.month)} '
      '${_dashboardWeekStart.day} - '
      '${_dashboardMonthShort(end.month)} '
      '${end.day}, '
      '${end.year}'
    );
  }

  bool _dashboardSameDate(
    DateTime a,
    DateTime b,
  ) {
    return (
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day
    );
  }

  List<({
    String code,
    String label,
    DateTime date,
  })> _dashboardVisibleDays() {
    final hasSaturday =
        _subjects.any(
      (subject) {
        return _dashboardScheduleDays(
          subject,
        ).contains(
          'SAT',
        );
      },
    );

    final count =
        hasSaturday
            ? 6
            : 5;

    const codes = [
      'MON',
      'TUE',
      'WED',
      'THU',
      'FRI',
      'SAT',
    ];

    const labels = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
    ];

    return List.generate(
      count,
      (index) {
        return (
          code: codes[index],
          label: labels[index],
          date:
              _dashboardWeekStart.add(
            Duration(
              days: index,
            ),
          ),
        );
      },
    );
  }

  Widget _desktopWeeklyTimetable() {
    const primaryMaroon =
        AdminColors.adminPrimary;
    const darkText =
        AdminColors.adminText;
    const mutedText =
        AdminColors.adminTextMuted;
    const border =
        AdminColors.adminBorder;

    final days =
        _dashboardVisibleDays();

    return Container(
      height: 430,
      padding: const EdgeInsets.all(
        20,
      ),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color: AdminColors.adminPrimarySoft,
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
                child: const Icon(
                  Icons
                      .calendar_month_outlined,
                  color:
                      primaryMaroon,
                  size: 20,
                ),
              ),
              const SizedBox(
                width: 11,
              ),
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'Weekly Schedule',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 17,
                        fontWeight:
                            FontWeight
                                .w800,
                      ),
                    ),
                    SizedBox(
                      height: 3,
                    ),
                    Text(
                      'Your scheduled classes for this week',
                      style: TextStyle(
                        color:
                            mutedText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _dashboardWeekRangeLabel(),
                style: const TextStyle(
                  color: mutedText,
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
              const SizedBox(
                width: 9,
              ),
              _dashboardWeekArrow(
                Icons
                    .chevron_left_rounded,
                () {
                  setState(() {
                    _dashboardWeekStart =
                        _dashboardWeekStart
                            .subtract(
                      const Duration(
                        days: 7,
                      ),
                    );
                  });
                },
              ),
              const SizedBox(
                width: 6,
              ),
              _dashboardWeekArrow(
                Icons
                    .chevron_right_rounded,
                () {
                  setState(() {
                    _dashboardWeekStart =
                        _dashboardWeekStart
                            .add(
                      const Duration(
                        days: 7,
                      ),
                    );
                  });
                },
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          Row(
            children: [
              const SizedBox(
                width: 50,
              ),
              for (final day
                  in days)
                Expanded(
                  child:
                      _dashboardDayHeader(
                    day,
                  ),
                ),
            ],
          ),

          const SizedBox(
            height: 8,
          ),

          Expanded(
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 50,
                  child:
                      _dashboardTimeAxis(),
                ),
                Expanded(
                  child:
                      _dashboardCalendarGrid(
                    days,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardWeekArrow(
    IconData icon,
    VoidCallback onPressed,
  ) {
    return InkWell(
      onTap: onPressed,
      borderRadius:
          BorderRadius.circular(
        8,
      ),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(
            8,
          ),
          border: Border.all(
            color: AdminColors.adminBorder,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: AdminColors.adminTextMuted,
        ),
      ),
    );
  }

  Widget _dashboardDayHeader(
    ({
      String code,
      String label,
      DateTime date,
    }) day,
  ) {
    const primaryMaroon =
        AdminColors.adminPrimary;

    final now =
        DateTime.now();

    final isToday =
        _dashboardSameDate(
      day.date,
      now,
    );

    return Container(
      margin:
          const EdgeInsets.symmetric(
        horizontal: 3,
      ),
      padding:
          const EdgeInsets.symmetric(
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: isToday
            ? AdminColors.adminPrimarySoft
            : const Color(
                0xFFF8F9FB,
              ),
        borderRadius:
            BorderRadius.circular(
          7,
        ),
      ),
      child: Column(
        children: [
          Text(
            day.label,
            style: TextStyle(
              color: isToday
                  ? primaryMaroon
                  : const Color(
                      0xFF344054,
                    ),
              fontSize: 10,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
          const SizedBox(
            height: 2,
          ),
          Text(
            '${_dashboardMonthShort(day.date.month)} ${day.date.day}',
            style: TextStyle(
              color: isToday
                  ? primaryMaroon
                  : AdminColors.adminTextMuted,
              fontSize: 9,
              fontWeight:
                  isToday
                      ? FontWeight.w700
                      : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardTimeAxis() {
    const labels = [
      (8, '8:00'),
      (10, '10:00'),
      (12, '12:00'),
      (14, '14:00'),
      (16, '16:00'),
    ];

    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        const startHour = 8;
        const endHour = 18;

        final height =
            constraints.maxHeight;

        return Stack(
          clipBehavior:
              Clip.none,
          children: [
            for (final item
                in labels)
              Positioned(
                top:
                    ((item.$1 -
                                startHour) /
                            (endHour -
                                startHour)) *
                        height -
                    6,
                right: 8,
                child: Text(
                  item.$2,
                  style:
                      const TextStyle(
                    color:
                        AdminColors.adminTextMuted,
                    fontSize: 9,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _dashboardCalendarGrid(
    List<({
      String code,
      String label,
      DateTime date,
    })> days,
  ) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        const startMinutes =
            8 * 60;
        const endMinutes =
            18 * 60;

        final totalMinutes =
            endMinutes -
            startMinutes;

        final gridHeight =
            constraints.maxHeight;

        final columnWidth =
            constraints.maxWidth /
            days.length;

        final children = <
            Widget>[];

        // Vertical column separators.
        for (
          int index = 0;
          index <= days.length;
          index++
        ) {
          children.add(
            Positioned(
              left:
                  columnWidth *
                  index,
              top: 0,
              bottom: 0,
              child: Container(
                width: 1,
                color: const Color(
                  0xFFE7E9EE,
                ),
              ),
            ),
          );
        }

        // Horizontal time lines every 2 hours.
        for (
          int hour = 8;
          hour <= 18;
          hour += 2
        ) {
          final top =
              ((hour * 60 -
                          startMinutes) /
                      totalMinutes) *
                  gridHeight;

          children.add(
            Positioned(
              left: 0,
              right: 0,
              top: top,
              child: Container(
                height: 1,
                color: const Color(
                  0xFFE7E9EE,
                ),
              ),
            ),
          );
        }

        for (
          int dayIndex = 0;
          dayIndex < days.length;
          dayIndex++
        ) {
          final day =
              days[dayIndex];

          final daySubjects =
              _subjects.where(
            (subject) {
              return _dashboardScheduleDays(
                subject,
              ).contains(
                day.code,
              );
            },
          ).toList();

          for (final subject
              in daySubjects) {
            final start =
                _dashboardTimeMinutes(
              subject[
                  'schedule_start_time'],
            );

            final end =
                _dashboardTimeMinutes(
              subject[
                  'schedule_end_time'],
            );

            if (
              start == null ||
              end == null ||
              end <= start
            ) {
              continue;
            }

            final visibleStart =
                start.clamp(
              startMinutes,
              endMinutes,
            );

            final visibleEnd =
                end.clamp(
              startMinutes,
              endMinutes,
            );

            if (
              visibleEnd <=
              visibleStart
            ) {
              continue;
            }

            // Calendar rows are displayed in 2-hour boxes
            // (8-10, 10-12, 12-14, etc.). For the compact event
            // card, center the card inside the box that contains
            // the class start time instead of anchoring the card
            // directly to the exact minute. This keeps the visual
            // card perfectly centered between the horizontal lines.
            const slotMinutes = 120;

            final relativeStart =
                visibleStart -
                startMinutes;

            final slotIndex =
                relativeStart ~/
                slotMinutes;

            final slotStart =
                startMinutes +
                (slotIndex *
                    slotMinutes);

            final slotEnd =
                (slotStart +
                        slotMinutes)
                    .clamp(
              startMinutes,
              endMinutes,
            );

            final slotTop =
                ((slotStart -
                            startMinutes) /
                        totalMinutes) *
                    gridHeight;

            final slotBottom =
                ((slotEnd -
                            startMinutes) /
                        totalMinutes) *
                    gridHeight;

            final slotHeight =
                slotBottom -
                slotTop;

            const eventHeight =
                34.0;

            final centeredTop =
                slotTop +
                ((slotHeight -
                            eventHeight) /
                        2);

            children.add(
              Positioned(
                left:
                    dayIndex *
                        columnWidth +
                    6,
                width:
                    columnWidth -
                    12,
                top: centeredTop,
                height:
                    eventHeight,
                child:
                    _dashboardScheduleBlock(
                  subject,
                ),
              ),
            );
          }
        }

        return Stack(
          clipBehavior:
              Clip.none,
          children: children,
        );
      },
    );
  }

  Widget _dashboardScheduleBlock(
    Map<String, dynamic> subject,
  ) {
    const primaryMaroon =
        AdminColors.adminPrimary;

    final code =
        subject['code']
                ?.toString() ??
            '';

    final name =
        subject['name']
                ?.toString() ??
            '';

    final time =
        _dashboardScheduleTime(
      subject,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _openSubject(
            subject,
          );
        },
        borderRadius:
            BorderRadius.circular(
          7,
        ),
        child: LayoutBuilder(
          builder: (
            context,
            constraints,
          ) {
            final compact =
                constraints.maxHeight <
                58;

            if (compact) {
              return Container(
                decoration: BoxDecoration(
                  color: AdminColors.adminPrimarySoft,
                  borderRadius:
                      BorderRadius.circular(
                    7,
                  ),
                  border: Border.all(
                    color: const Color(
                      0xFFEFC8D2,
                    ),
                  ),
                ),
                child: Stack(
                  alignment:
                      Alignment.center,
                  children: [
                    Positioned(
                      left: 5,
                      top: 5,
                      bottom: 5,
                      child: Container(
                        width: 3,
                        decoration:
                            BoxDecoration(
                          color:
                              primaryMaroon,
                          borderRadius:
                              BorderRadius.circular(
                            10,
                          ),
                        ),
                      ),
                    ),
                    // Center the label in the usable area AFTER the
                    // maroon accent bar. Equal left/right padding centers
                    // it geometrically in the whole card, but the accent
                    // makes it look left-heavy. This shifts the visual
                    // center slightly to the right.
                    Positioned.fill(
                      left: 24,
                      right: 8,
                      child: Center(
                        child: SizedBox(
                          width: double.infinity,
                          child: Text(
                            code,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            textAlign:
                                TextAlign.center,
                            style:
                                const TextStyle(
                              color:
                                  primaryMaroon,
                              fontSize: 8,
                              height: 1,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return Container(
              padding:
                  const EdgeInsets.fromLTRB(
                10,
                7,
                8,
                7,
              ),
              decoration: BoxDecoration(
                color: AdminColors.adminPrimarySoft,
                borderRadius:
                    BorderRadius.circular(
                  7,
                ),
                border: Border.all(
                  color: const Color(
                    0xFFEFC8D2,
                  ),
                ),
              ),
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 4,
                    decoration:
                        BoxDecoration(
                      color:
                          primaryMaroon,
                      borderRadius:
                          BorderRadius.circular(
                        10,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 7,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      mainAxisSize:
                          MainAxisSize.min,
                      children: [
                        Text(
                          code,
                          maxLines: 1,
                          overflow:
                              TextOverflow
                                  .ellipsis,
                          style:
                              const TextStyle(
                            color:
                                primaryMaroon,
                            fontSize: 9,
                            height: 1,
                            fontWeight:
                                FontWeight
                                    .w800,
                          ),
                        ),
                        const SizedBox(
                          height: 2,
                        ),
                        Text(
                          name,
                          maxLines: 1,
                          overflow:
                              TextOverflow
                                  .ellipsis,
                          style:
                              const TextStyle(
                            color:
                                AdminColors.adminText,
                            fontSize: 10,
                            height: 1,
                            fontWeight:
                                FontWeight
                                    .w600,
                          ),
                        ),
                        if (time
                            .isNotEmpty) ...[
                          const SizedBox(
                            height: 3,
                          ),
                          Text(
                            time,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                const TextStyle(
                              color:
                                  AdminColors.adminTextMuted,
                              fontSize: 8,
                              height: 1,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 4,
                  ),
                  const Align(
                    alignment:
                        Alignment.topCenter,
                    child: Icon(
                      Icons
                          .school_outlined,
                      color:
                          primaryMaroon,
                      size: 14,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }


  DateTime? _dashboardParseDate(
    dynamic value,
  ) {
    final text =
        value?.toString().trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    try {
      return DateTime.parse(
        text,
      ).toLocal();
    } catch (_) {
      return null;
    }
  }

  List<Map<String, dynamic>>
      _dashboardUpcomingTests() {
    final todayRaw =
        DateTime.now();

    final today =
        DateTime(
      todayRaw.year,
      todayRaw.month,
      todayRaw.day,
    );

    final tests =
        _dashboardTests.where(
      (test) {
        if (
          test['is_active'] ==
          false
        ) {
          return false;
        }

        final end =
            _dashboardParseDate(
          test['end_date'],
        );

        if (end == null) {
          return true;
        }

        final endDay =
            DateTime(
          end.year,
          end.month,
          end.day,
        );

        return !endDay.isBefore(
          today,
        );
      },
    ).toList();

    tests.sort(
      (a, b) {
        final aDate =
            _dashboardParseDate(
          a['start_date'],
        );

        final bDate =
            _dashboardParseDate(
          b['start_date'],
        );

        if (
          aDate == null &&
          bDate == null
        ) {
          return 0;
        }

        if (aDate == null) {
          return 1;
        }

        if (bDate == null) {
          return -1;
        }

        return aDate.compareTo(
          bDate,
        );
      },
    );

    return tests;
  }

  String _dashboardTestStatus(
    Map<String, dynamic> test,
  ) {
    final nowRaw =
        DateTime.now();

    final today =
        DateTime(
      nowRaw.year,
      nowRaw.month,
      nowRaw.day,
    );

    final start =
        _dashboardParseDate(
      test['start_date'],
    );

    final end =
        _dashboardParseDate(
      test['end_date'],
    );

    if (start != null) {
      final startDay =
          DateTime(
        start.year,
        start.month,
        start.day,
      );

      if (
        today.isBefore(
          startDay,
        )
      ) {
        return 'Upcoming';
      }
    }

    if (end != null) {
      final endDay =
          DateTime(
        end.year,
        end.month,
        end.day,
      );

      if (
        !today.isAfter(
          endDay,
        )
      ) {
        return 'Ongoing';
      }
    }

    return 'Active';
  }

  String _dashboardTestDateRange(
    Map<String, dynamic> test,
  ) {
    final start =
        _dashboardParseDate(
      test['start_date'],
    );

    final end =
        _dashboardParseDate(
      test['end_date'],
    );

    if (
      start == null &&
      end == null
    ) {
      return 'No date set';
    }

    String oneDate(
      DateTime value,
    ) {
      return (
        '${_dashboardMonthShort(value.month)} '
        '${value.day}, '
        '${value.year}'
      );
    }

    if (
      start != null &&
      end != null
    ) {
      if (
        start.year == end.year &&
        start.month == end.month
      ) {
        return (
          '${_dashboardMonthShort(start.month)} '
          '${start.day} - '
          '${end.day}, '
          '${end.year}'
        );
      }

      return (
        '${oneDate(start)} - '
        '${oneDate(end)}'
      );
    }

    return oneDate(
      start ?? end!,
    );
  }

  void _openDashboardTest(
    Map<String, dynamic> test,
  ) {
    final subject =
        test[
            '_dashboard_subject'];

    if (
      subject
          is Map<String, dynamic>
    ) {
      _openSubject(
        subject,
      );

      _selectSubjectTab(
        'Tests',
      );
    }
  }

  void _openFirstUpcomingTest() {
    final upcoming =
        _dashboardUpcomingTests();

    if (upcoming.isEmpty) {
      setState(() {
        _selectedMenu =
            'My Subjects';
        _selectedSubject =
            null;
      });

      return;
    }

    _openDashboardTest(
      upcoming.first,
    );
  }

  Widget _desktopUpcomingActivities() {
    const primaryMaroon =
        AdminColors.adminPrimary;
    const darkText =
        AdminColors.adminText;
    const mutedText =
        AdminColors.adminTextMuted;
    const border =
        AdminColors.adminBorder;

    final upcoming =
        _dashboardUpcomingTests();

    return Container(
      height: 430,
      padding: const EdgeInsets.all(
        20,
      ),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color: AdminColors.adminPrimarySoft,
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
                child: const Icon(
                  Icons
                      .campaign_outlined,
                  color:
                      primaryMaroon,
                  size: 20,
                ),
              ),
              const SizedBox(
                width: 11,
              ),
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'Upcoming Activities',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 17,
                        fontWeight:
                            FontWeight
                                .w800,
                      ),
                    ),
                    SizedBox(
                      height: 3,
                    ),
                    Text(
                      'Your upcoming tests, exams, and important dates',
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style: TextStyle(
                        color:
                            mutedText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed:
                    _openFirstUpcomingTest,
                icon: const Icon(
                  Icons
                      .arrow_forward_rounded,
                  size: 15,
                ),
                iconAlignment:
                    IconAlignment.end,
                label: const Text(
                  'View Tests',
                ),
                style:
                    TextButton.styleFrom(
                  foregroundColor:
                      primaryMaroon,
                  textStyle:
                      const TextStyle(
                    fontSize: 11,
                    fontWeight:
                        FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          if (
            _isLoadingDashboardTests
          )
            const Expanded(
              child: Center(
                child:
                    CircularProgressIndicator(
                  color:
                      primaryMaroon,
                ),
              ),
            )
          else if (
            _dashboardTestsError !=
            null
          )
            Expanded(
              child: Center(
                child: Text(
                  _dashboardTestsError!,
                  textAlign:
                      TextAlign.center,
                  style:
                      const TextStyle(
                    color:
                        Color(
                      0xFFDC2626,
                    ),
                    fontSize: 11,
                  ),
                ),
              ),
            )
          else if (
            upcoming.isEmpty
          )
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    Icon(
                      Icons
                          .event_available_outlined,
                      color:
                          Color(
                        0xFF98A2B3,
                      ),
                      size: 30,
                    ),
                    SizedBox(
                      height: 9,
                    ),
                    Text(
                      'No upcoming activities',
                      style:
                          TextStyle(
                        color:
                            mutedText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child:
                  SingleChildScrollView(
                child: Column(
                  children: [
                    for (final test
                        in upcoming.take(
                      4,
                    )) ...[
                      _dashboardActivityCard(
                        test,
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _dashboardActivityCard(
    Map<String, dynamic> test,
  ) {
    const primaryMaroon =
        AdminColors.adminPrimary;

    final title =
        test['title']
                ?.toString() ??
            'Academic Test';

    final subject =
        test[
            '_dashboard_subject'];

    final subjectCode =
        subject is Map
            ? subject['code']
                    ?.toString() ??
                ''
            : test[
                        'subject_code']
                    ?.toString() ??
                '';

    final questionCount =
        _toInt(
          test[
              'question_count'],
        ) ??
        0;

    final status =
        _dashboardTestStatus(
      test,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _openDashboardTest(
            test,
          );
        },
        borderRadius:
            BorderRadius.circular(
          11,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(
            14,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(
              11,
            ),
            border: Border.all(
              color: AdminColors.adminBorder,
            ),
          ),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color: AdminColors.adminPrimarySoft,
                  borderRadius:
                      BorderRadius.circular(
                    9,
                  ),
                ),
                child: const Icon(
                  Icons
                      .assignment_outlined,
                  color:
                      primaryMaroon,
                  size: 19,
                ),
              ),
              const SizedBox(
                width: 11,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                const TextStyle(
                              color:
                                  AdminColors.adminText,
                              fontSize: 14,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 8,
                        ),
                        Container(
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration:
                              BoxDecoration(
                            color:
                                AdminColors.adminPrimarySoft,
                            borderRadius:
                                BorderRadius
                                    .circular(
                              20,
                            ),
                          ),
                          child: Text(
                            status,
                            style:
                                const TextStyle(
                              color:
                                  primaryMaroon,
                              fontSize: 9,
                              fontWeight:
                                  FontWeight
                                      .w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (subjectCode
                        .isNotEmpty) ...[
                      const SizedBox(
                        height: 3,
                      ),
                      Text(
                        subjectCode,
                        style:
                            const TextStyle(
                          color:
                              AdminColors.adminTextMuted,
                          fontSize: 10,
                          fontWeight:
                              FontWeight
                                  .w600,
                        ),
                      ),
                    ],
                    const SizedBox(
                      height: 10,
                    ),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _dashboardActivityMeta(
                          Icons
                              .calendar_today_outlined,
                          _dashboardTestDateRange(
                            test,
                          ),
                        ),
                        _dashboardActivityMeta(
                          Icons
                              .description_outlined,
                          '$questionCount Questions',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dashboardActivityMeta(
    IconData icon,
    String text,
  ) {
    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 13,
          color: AdminColors.adminTextMuted,
        ),
        const SizedBox(
          width: 5,
        ),
        Text(
          text,
          style: const TextStyle(
            color: AdminColors.adminTextMuted,
            fontSize: 9,
          ),
        ),
      ],
    );
  }


  Widget _desktopSubjectSection() {
    const primaryMaroon = AdminColors.adminPrimary;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;
    const border = AdminColors.adminBorder;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        22,
      ),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'My Subjects',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 18,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),
                    SizedBox(
                      height: 4,
                    ),
                    Text(
                      'Open a subject to manage students, tests, questions, schedules, and results.',
                      style: TextStyle(
                        color: mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedMenu =
                        'My Subjects';
                    _selectedSubject =
                        null;
                  });
                },
                icon: const Icon(
                  Icons
                      .arrow_forward_rounded,
                  size: 17,
                ),
                label: const Text(
                  'View all',
                ),
                style:
                    TextButton.styleFrom(
                  foregroundColor:
                      primaryMaroon,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 18,
          ),

          if (_isLoadingSubjects)
            const SizedBox(
              height: 170,
              child: Center(
                child:
                    CircularProgressIndicator(
                  color:
                      primaryMaroon,
                ),
              ),
            )
          else if (_subjectError != null &&
              _subjects.isEmpty)
            _desktopSubjectEmptyState(
              icon: Icons
                  .cloud_off_rounded,
              title:
                  'Unable to load subjects',
              subtitle:
                  _subjectError!,
              buttonLabel:
                  'Try Again',
              onPressed: () {
                _loadSubjects();
              },
            )
          else if (_subjects.isEmpty)
            _desktopSubjectEmptyState(
              icon: Icons
                  .menu_book_outlined,
              title:
                  'No subjects yet',
              subtitle:
                  'Create your first subject from the My Subjects page.',
              buttonLabel:
                  'Go to My Subjects',
              onPressed: () {
                setState(() {
                  _selectedMenu =
                      'My Subjects';
                  _selectedSubject =
                      null;
                });
              },
            )
          else
            LayoutBuilder(
              builder: (
                context,
                constraints,
              ) {
                final width =
                    constraints.maxWidth;

                final columns =
                    width >= 1120
                        ? 3
                        : width >= 720
                            ? 2
                            : 1;

                final gap = 14.0;

                final cardWidth =
                    (width -
                            (gap *
                                (columns -
                                    1))) /
                        columns;

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final subject
                        in _subjects.take(
                      6,
                    ))
                      SizedBox(
                        width: cardWidth,
                        child:
                            _desktopSubjectCard(
                          subject,
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _desktopSubjectCard(
    Map<String, dynamic> subject,
  ) {
    const primaryMaroon = AdminColors.adminPrimary;
    const softMaroon = AdminColors.adminPrimarySoft;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;
    const border = AdminColors.adminBorder;

    final code =
        subject['code']?.toString() ??
            '';
    final name =
        subject['name']?.toString() ??
            'Unnamed Subject';
    final schedule =
        subject['schedule']
                ?.toString()
                .trim() ??
            '';
    final departmentCode =
        subject['department_code']
                ?.toString()
                .trim() ??
            '';
    final enrolled =
        _toInt(
          subject['enrolled_students'],
        ) ??
        0;

    return Material(
      color: AdminColors.adminSurface,
      borderRadius:
          BorderRadius.circular(
        12,
      ),
      child: InkWell(
        onTap: () {
          _openSubject(
            subject,
          );
        },
        borderRadius:
            BorderRadius.circular(
          12,
        ),
        child: Container(
          padding: const EdgeInsets.all(
            17,
          ),
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              12,
            ),
            border: Border.all(
              color: border,
            ),
          ),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: softMaroon,
                  borderRadius:
                      BorderRadius
                          .circular(
                    11,
                  ),
                ),
                child: const Icon(
                  Icons
                      .menu_book_rounded,
                  color: primaryMaroon,
                  size: 21,
                ),
              ),
              const SizedBox(
                width: 12,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment:
                          WrapCrossAlignment
                              .center,
                      children: [
                        Text(
                          code,
                          style:
                              const TextStyle(
                            color:
                                primaryMaroon,
                            fontSize: 11,
                            fontWeight:
                                FontWeight
                                    .w800,
                          ),
                        ),
                        if (departmentCode
                            .isNotEmpty)
                          Container(
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration:
                                BoxDecoration(
                              color:
                                  const Color(
                                0xFFF3F4F6,
                              ),
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                20,
                              ),
                            ),
                            child: Text(
                              departmentCode,
                              style:
                                  const TextStyle(
                                color:
                                    mutedText,
                                fontSize: 9,
                                fontWeight:
                                    FontWeight
                                        .w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    Text(
                      name,
                      maxLines: 2,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
                        color: darkText,
                        fontSize: 15,
                        fontWeight:
                            FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(
                      height: 11,
                    ),
                    Wrap(
                      spacing: 13,
                      runSpacing: 7,
                      children: [
                        _desktopSubjectMeta(
                          Icons
                              .groups_2_outlined,
                          '$enrolled student${enrolled == 1 ? '' : 's'}',
                        ),
                        if (schedule
                            .isNotEmpty)
                          _desktopSubjectMeta(
                            Icons
                                .schedule_rounded,
                            schedule,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: 8,
              ),
              const Padding(
                padding:
                    EdgeInsets.only(
                  top: 11,
                ),
                child: Icon(
                  Icons
                      .chevron_right_rounded,
                  color: Color(
                    0xFF98A2B3,
                  ),
                  size: 21,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _desktopSubjectMeta(
    IconData icon,
    String text,
  ) {
    const mutedText = AdminColors.adminTextMuted;

    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: mutedText,
        ),
        const SizedBox(
          width: 5,
        ),
        Text(
          text,
          style: const TextStyle(
            color: mutedText,
            fontSize: 10,
            fontWeight:
                FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _desktopSubjectEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    const primaryMaroon = AdminColors.adminPrimary;
    const softMaroon = AdminColors.adminPrimarySoft;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 34,
      ),
      decoration: BoxDecoration(
        color: const Color(
          0xFFFAFAFB,
        ),
        borderRadius:
            BorderRadius.circular(
          12,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration:
                const BoxDecoration(
              color: softMaroon,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: primaryMaroon,
              size: 23,
            ),
          ),
          const SizedBox(
            height: 13,
          ),
          Text(
            title,
            textAlign:
                TextAlign.center,
            style: const TextStyle(
              color: darkText,
              fontSize: 15,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
          const SizedBox(
            height: 5,
          ),
          ConstrainedBox(
            constraints:
                const BoxConstraints(
              maxWidth: 500,
            ),
            child: Text(
              subtitle,
              textAlign:
                  TextAlign.center,
              style: const TextStyle(
                color: mutedText,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(
            height: 15,
          ),
          OutlinedButton(
            onPressed: onPressed,
            style:
                OutlinedButton.styleFrom(
              foregroundColor:
                  primaryMaroon,
              side: const BorderSide(
                color: primaryMaroon,
              ),
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius
                        .circular(
                  9,
                ),
              ),
            ),
            child: Text(
              buttonLabel,
            ),
          ),
        ],
      ),
    );
  }

  int _totalStudents() {
    int total = 0;

    for (final subject
        in _subjects) {
      total +=
          _toInt(
            subject[
                'enrolled_students'],
          ) ??
          0;
    }

    return total;
  }

  // =========================================================
  // MY SUBJECTS
  // =========================================================

}

class _InstructorSidebarConcaveCornerPainter extends CustomPainter {
  final bool isTop;

  const _InstructorSidebarConcaveCornerPainter({
    required this.isTop,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AdminColors.navigationPrimary
      ..style = PaintingStyle.fill;

    final path = Path();

    if (isTop) {
      path
        ..moveTo(0, size.height)
        ..quadraticBezierTo(0, 0, size.width, 0)
        ..lineTo(size.width, size.height)
        ..close();
    } else {
      path
        ..moveTo(0, 0)
        ..quadraticBezierTo(0, size.height, size.width, size.height)
        ..lineTo(size.width, 0)
        ..close();
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(
    covariant _InstructorSidebarConcaveCornerPainter oldDelegate,
  ) {
    return oldDelegate.isTop != isTop;
  }
}
