part of '../dept_dashboard.dart';

extension _DepartmentNavigationActions
    on _DeptDashboardState {
  Widget _buildOsasMobileDashboard() {
    final loading =
        _isLoadingSubjects ||
        _isLoadingInstructors ||
        _isLoadingStudents;

    return RefreshIndicator(
      color: AppColors.adminPrimary,
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          14,
          16,
          14,
          28,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            MobilePortalHeader(eyebrow: 'DEPARTMENT PORTAL', title: 'Welcome, ${widget.username}', subtitle: 'Your department, instructors and students at a glance.'),

            const SizedBox(height: 18),

            const Text(
              'Overview',
              style: TextStyle(
                fontSize: 15,
                fontWeight:
                    FontWeight.w800,
                color:
                    AppColors.adminText,
              ),
            ),

            const SizedBox(height: 10),

            if (loading)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 34,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(
                    color: AppColors
                        .adminPrimary,
                  ),
                ),
              )
            else ...[
              MobileMetricGrid(children: [
_mobileDeptStatCard(
                      title: 'Instructors',
                      value: _instructors
                          .length
                          .toString(),
                      icon:
                          Icons.school_outlined,
                    ),
_mobileDeptStatCard(
                      title: 'Students',
                      value: _students
                          .length
                          .toString(),
                      icon:
                          Icons.groups_outlined,
                    ),
]),
            ],

            const SizedBox(height: 22),

            const Text(
              'Quick Access',
              style: TextStyle(
                fontSize: 15,
                fontWeight:
                    FontWeight.w800,
                color:
                    AppColors.adminText,
              ),
            ),

            const SizedBox(height: 3),

            const Text(
              'Department tools available on mobile',
              style: TextStyle(
                fontSize: 10.5,
                color: AppColors
                    .adminTextMuted,
              ),
            ),

            const SizedBox(height: 12),

            _mobileDeptAction(
              icon:
                  Icons.school_outlined,
              title: 'Instructors',
              subtitle:
                  'View instructors in your department',
              onTap: () async {
                setState(() {
                  _selectedMenu =
                      'Instructors';
                });

                await _loadInstructors();
              },
            ),

            const SizedBox(height: 10),

            _mobileDeptAction(
              icon:
                  Icons.groups_outlined,
              title: 'Students',
              subtitle:
                  'View students in your department',
              onTap: () async {
                setState(() {
                  _selectedMenu =
                      'Students';
                });

                await _loadStudents();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileDashboard() {
    final loading =
        _isLoadingSubjects ||
        _isLoadingInstructors ||
        _isLoadingStudents;

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.fromLTRB(
                20,
                18,
                20,
                26,
              ),
              decoration:
                  const BoxDecoration(
                color:
                    AppColors.sidebarBg,
                borderRadius:
                    BorderRadius.only(
                  bottomLeft:
                      Radius.circular(
                    26,
                  ),
                  bottomRight:
                      Radius.circular(
                    26,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration:
                            BoxDecoration(
                          color: AppColors
                              .primaryStart,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            11,
                          ),
                        ),
                        child:
                            const Icon(
                          Icons
                              .account_tree_outlined,
                          color:
                              Colors.white,
                          size: 21,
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
                              'EvalSmart',
                              style:
                                  TextStyle(
                                color:
                                    Colors.white,
                                fontSize: 18,
                                fontWeight:
                                    FontWeight
                                        .w700,
                              ),
                            ),
                            Text(
                              'Department Head Portal',
                              style:
                                  TextStyle(
                                color: AppColors
                                    .sidebarText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        tooltip: 'Refresh',
                        onPressed: () {
                          _loadDashboardData();
                        },
                        style: IconButton
                            .styleFrom(
                          backgroundColor:
                              Colors.white
                                  .withValues(
                            alpha: 0.10,
                          ),
                          foregroundColor:
                              Colors.white,
                        ),
                        icon:
                            const Icon(
                          Icons
                              .refresh_rounded,
                          size: 21,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 26,
                  ),

                  Text(
                    'Welcome back,',
                    style: TextStyle(
                      color: Colors.white
                          .withValues(
                        alpha: 0.72,
                      ),
                      fontSize: 13,
                    ),
                  ),

                  const SizedBox(
                    height: 4,
                  ),

                  Text(
                    widget.username,
                    maxLines: 1,
                    overflow:
                        TextOverflow.ellipsis,
                    style:
                        const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      height: 1.1,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  Container(
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration:
                        BoxDecoration(
                      color: Colors.white
                          .withValues(
                        alpha: 0.10,
                      ),
                      borderRadius:
                          BorderRadius
                              .circular(
                        20,
                      ),
                    ),
                    child:
                        const Text(
                      'Department Head',
                      style:
                          TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight:
                            FontWeight
                                .w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding:
                  const EdgeInsets.fromLTRB(
                18,
                22,
                18,
                30,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  if (loading)
                    const Padding(
                      padding:
                          EdgeInsets.symmetric(
                        vertical: 28,
                      ),
                      child: Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child:
                              _mobileDeptStatCard(
                            title: 'Subjects',
                            value: _subjects
                                .length
                                .toString(),
                            icon: Icons
                                .menu_book_outlined,
                          ),
                        ),

                        const SizedBox(
                          width: 12,
                        ),

                        Expanded(
                          child:
                              _mobileDeptStatCard(
                            title:
                                'Instructors',
                            value: _instructors
                                .length
                                .toString(),
                            icon: Icons
                                .school_outlined,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 12,
                    ),

                    SizedBox(
                      width: double.infinity,
                      child:
                          _mobileDeptStatCard(
                        title: 'Students',
                        value: _students
                            .length
                            .toString(),
                        icon: Icons
                            .groups_outlined,
                        horizontal: true,
                      ),
                    ),
                  ],

                  const SizedBox(
                    height: 28,
                  ),

                  const Text(
                    'Quick Access',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight:
                          FontWeight.w800,
                      color:
                          AppColors.textDark,
                    ),
                  ),

                  const SizedBox(
                    height: 3,
                  ),

                  const Text(
                    'Manage your department',
                    style: TextStyle(
                      color:
                          AppColors.textGray,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(
                    height: 12,
                  ),

                  _mobileDeptAction(
                    icon:
                        Icons.school_outlined,
                    title: 'Instructors',
                    subtitle:
                        'View instructors in your department',
                    onTap: () async {
                      setState(() {
                        _selectedMenu =
                            'Instructors';
                      });

                      await _loadInstructors();
                    },
                  ),

                  const SizedBox(
                    height: 10,
                  ),

                  _mobileDeptAction(
                    icon:
                        Icons.groups_outlined,
                    title: 'Students',
                    subtitle:
                        'View students in your department',
                    onTap: () async {
                      setState(() {
                        _selectedMenu =
                            'Students';
                      });

                      await _loadStudents();
                    },
                  ),

                  const SizedBox(
                    height: 10,
                  ),

                  _mobileDeptAction(
                    icon: Icons
                        .rule_folder_outlined,
                    title:
                        'Admission Stanine',
                    subtitle:
                        'Set required stanine for your programs',
                    onTap: () async {
                      setState(() {
                        _selectedMenu =
                            'Admission Stanine';
                      });

                      await this
                          ._loadProgramStanines();
                    },
                  ),

                  const SizedBox(
                    height: 10,
                  ),

                  _mobileDeptAction(
                    icon:
                        Icons.bar_chart_outlined,
                    title: 'Reports',
                    subtitle:
                        'View department examination reports',
                    onTap: () {
                      setState(() {
                        _selectedMenu =
                            'Reports';
                      });
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildContent() {
    switch (_selectedMenu) {
      case 'Instructors':
        return _buildInstructorsPage();

      case 'Students':
        return _buildStudentsPage();

      case 'Admission Stanine':
        return this._buildProgramStaninesPage();

      case 'Reports':
        return _buildComingSoon(
          'Reports',
          'View department examination reports.',
          Icons.bar_chart_outlined,
        );

      case 'Settings':
        return _buildDepartmentSettingsPage();

      default:
        return _buildDashboardHome();
    }
  }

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 10, right: 18),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AdminColors.adminText.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: AdminColors.adminText,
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
                          color: AdminColors.adminText,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Department Head Portal',
                        overflow: TextOverflow.ellipsis,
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

          _sidebarItem(
            Icons.dashboard_outlined,
            'Dashboard',
          ),
          _sidebarItem(
            Icons.school_outlined,
            'Instructors',
          ),
          _sidebarItem(
            Icons.groups_outlined,
            'Students',
          ),
          _sidebarItem(
            Icons.rule_folder_outlined,
            'Admission Stanine',
          ),
          _sidebarItem(
            Icons.bar_chart_outlined,
            'Reports',
          ),
          _sidebarItem(
            Icons.settings_outlined,
            'Settings',
          ),

          const Spacer(),

          Padding(
            padding: const EdgeInsets.only(left: 8, right: 16, bottom: 10),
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
                      color: AdminColors.adminText.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_outlined,
                      color: AdminColors.adminText,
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
                          'Department Head',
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

          _logoutItem(),
        ],
      ),
    );
  }

  Widget _logoutItem() {
    return Padding(
      padding:
          const EdgeInsets.only(
        left: 8,
        right: 16,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _confirmLogout,
          borderRadius:
              BorderRadius.circular(
            12,
          ),
          child: Padding(
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 11,
              vertical: 11,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.logout_rounded,
                  size: 19,
                  color: AdminColors.adminText.withValues(alpha: 0.88),
                ),
                const SizedBox(
                  width: 11,
                ),
                Text(
                  'Log Out',
                  style:
                      TextStyle(
                    fontSize: 12.5,
                    color: AdminColors.adminText.withValues(alpha: 0.88),
                    fontWeight:
                        FontWeight
                            .w600,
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
    final loading =
        _isLoadingSubjects ||
        _isLoadingInstructors ||
        _isLoadingStudents ||
        _isLoadingProgramStanines;

    return RefreshIndicator(
      color:
          AppColors.adminPrimary,
      onRefresh:
          _loadDashboardData,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding: PortalHeader.pagePadding,
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _buildConsistentDeptHeader(),

            const SizedBox(
              height: 12,
            ),

            if (loading)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 32,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(
                    color:
                        AppColors
                            .adminPrimary,
                  ),
                ),
              )
            else
              _buildDeptOverviewCards(),

            const SizedBox(
              height: 12,
            ),

            LayoutBuilder(
              builder: (
                context,
                constraints,
              ) {
                final sideBySide =
                    constraints
                            .maxWidth >=
                        980;

                final quickActions =
                    _buildDeptQuickActionsPanel();

                final calendar =
                    _buildDeptCalendarPanel();

                if (!sideBySide) {
                  return Column(
                    children: [
                      quickActions,
                      const SizedBox(
                        height: 12,
                      ),
                      calendar,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child:
                          quickActions,
                    ),
                    const SizedBox(
                      width: 12,
                    ),
                    Expanded(
                      flex: 5,
                      child:
                          calendar,
                    ),
                  ],
                );
              },
            ),

            const SizedBox(
              height: 12,
            ),

            LayoutBuilder(
              builder: (
                context,
                constraints,
              ) {
                final sideBySide =
                    constraints
                            .maxWidth >=
                        980;

                final activity =
                    _buildDeptActivityPanel();

                final overviewColumn =
                    Column(
                  children: [
                    _buildDeptDistributionPanel(),
                    const SizedBox(
                      height: 12,
                    ),
                    _buildDeptQuoteCard(),
                  ],
                );

                if (!sideBySide) {
                  return Column(
                    children: [
                      activity,
                      const SizedBox(
                        height: 12,
                      ),
                      overviewColumn,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: activity,
                    ),
                    const SizedBox(
                      width: 12,
                    ),
                    Expanded(
                      flex: 5,
                      child:
                          overviewColumn,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsistentDeptHeader() {
    final today = DateTime.now();

    return AdminPageHeading(
      title: 'Dashboard',
      subtitle:
          'Welcome, ${widget.username}. Monitor your department subjects, instructors, students, and admission settings.',
      actions: [
        Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: AdminColors.adminSurface,
          border: Border.all(color: AdminColors.adminBorder),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AdminColors.adminPrimarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: AdminColors.adminPrimary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _weekdayName(today),
                  style: const TextStyle(
                    color: AdminColors.adminText,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _longDate(today),
                  style: TextStyle(
                    color: AdminColors.adminTextMuted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
      ],
    );
  }

  Widget _buildDeptHeroHeader() {
    return Container(
      width:
          double.infinity,
      height: PortalHeader.height,
      clipBehavior:
          Clip.antiAlias,
      decoration:
          BoxDecoration(
        gradient:
            const LinearGradient(
          begin:
              Alignment.topLeft,
          end:
              Alignment.bottomRight,
          colors: [
            AdminColors.adminPrimary,
            AdminColors.adminPrimaryDark,
          ],
        ),
        borderRadius:
            BorderRadius.circular(
          20,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -36,
            top: -70,
            child: Container(
              width: 210,
              height: 210,
              decoration:
                  BoxDecoration(
                shape:
                    BoxShape.circle,
                color: Colors.white
                    .withValues(
                  alpha: 0.055,
                ),
              ),
            ),
          ),
          Positioned(
            right: 140,
            bottom: -86,
            child: Container(
              width: 180,
              height: 180,
              decoration:
                  BoxDecoration(
                shape:
                    BoxShape.circle,
                color: Colors.white
                    .withValues(
                  alpha: 0.035,
                ),
              ),
            ),
          ),

          Padding(
            padding:
                const EdgeInsets
                    .fromLTRB(
              24,
              20,
              24,
              20,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment
                            .center,
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        'DEPARTMENT HEAD',
                        style:
                            TextStyle(
                          color:
                              Colors.white
                                  .withValues(
                            alpha:
                                0.72,
                          ),
                          fontSize:
                              11,
                          fontWeight:
                              FontWeight
                                  .w700,
                          letterSpacing:
                              0.8,
                        ),
                      ),
                      const SizedBox(
                        height: 6,
                      ),
                      Text(
                        'Welcome back, ${widget.username}!',
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            const TextStyle(
                          color:
                              Colors.white,
                          fontSize: 30,
                          height: 1.05,
                          fontWeight:
                              FontWeight
                                  .w900,
                        ),
                      ),
                      const SizedBox(
                        height: 8,
                      ),
                      Text(
                        'Monitor your department subjects, instructors, students, and admission settings.',
                        maxLines: 2,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            TextStyle(
                          color:
                              Colors.white
                                  .withValues(
                            alpha:
                                0.82,
                          ),
                          fontSize:
                              12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  width: 24,
                ),

                Container(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 15,
                    vertical: 12,
                  ),
                  decoration:
                      BoxDecoration(
                    color:
                        Colors.white
                            .withValues(
                      alpha: 0.12,
                    ),
                    border: Border.all(
                      color:
                          Colors.white
                              .withValues(
                        alpha: 0.16,
                      ),
                    ),
                    borderRadius:
                        BorderRadius.circular(
                      13,
                    ),
                  ),
                  child: Row(
                    mainAxisSize:
                        MainAxisSize.min,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration:
                            BoxDecoration(
                          color:
                              Colors.white,
                          borderRadius:
                              BorderRadius.circular(
                            10,
                          ),
                        ),
                        child:
                            const Icon(
                          Icons
                              .calendar_month_rounded,
                          color:
                              AppColors
                                  .adminPrimary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            _weekdayName(
                              DateTime.now(),
                            ),
                            style:
                                const TextStyle(
                              color:
                                  Colors.white,
                              fontSize:
                                  11,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                          const SizedBox(
                            height: 2,
                          ),
                          Text(
                            _longDate(
                              DateTime.now(),
                            ),
                            style:
                                TextStyle(
                              color:
                                  Colors.white
                                      .withValues(
                                alpha:
                                    0.80,
                              ),
                              fontSize:
                                  10.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeptOverviewCards() {
    final cards = [
      _DeptDashStat(
        icon:
            Icons.menu_book_rounded,
        value:
            _subjects.length.toString(),
        label: 'Subjects',
        subtitle:
            'Under your department',
        background:
            AdminColors.adminSurface,
        iconBackground:
            AdminColors.adminPrimarySoft,
        iconColor:
            AdminColors.adminPrimary,
      ),
      _DeptDashStat(
        icon:
            Icons.school_rounded,
        value:
            _instructors.length.toString(),
        label:
            'Instructors',
        subtitle:
            'Active instructors',
        background:
            AdminColors.adminSurface,
        iconBackground:
            AdminColors.adminPrimarySoft,
        iconColor:
            AdminColors.adminPrimary,
      ),
      _DeptDashStat(
        icon:
            Icons.groups_rounded,
        value:
            _students.length.toString(),
        label: 'Students',
        subtitle:
            'Enrolled in your department',
        background:
            AdminColors.adminSurface,
        iconBackground:
            AdminColors.adminPrimarySoft,
        iconColor:
            AdminColors.adminPrimary,
      ),
      _DeptDashStat(
        icon:
            Icons.bar_chart_rounded,
        value:
            _programStanines.length
                .toString(),
        label:
            'Programs',
        subtitle:
            'With stanine settings',
        background:
            AdminColors.adminSurface,
        iconBackground:
            AdminColors.adminPrimarySoft,
        iconColor:
            AdminColors.adminPrimary,
      ),
    ];

    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        const gap =
            12.0;

        final columns =
            constraints.maxWidth >=
                    1050
                ? 4
                : constraints
                            .maxWidth >=
                        650
                    ? 2
                    : 1;

        final width =
            (constraints.maxWidth -
                    ((columns - 1) *
                        gap)) /
                columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map(
                (card) =>
                    SizedBox(
                  width: width,
                  child:
                      _deptStatCard(
                    card,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _deptStatCard(
    _DeptDashStat stat,
  ) {
    return Container(
      constraints:
          const BoxConstraints(
        minHeight: 118,
      ),
      padding:
          const EdgeInsets.all(
        16,
      ),
      decoration: BoxDecoration(
        color:
            stat.background,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color:
              AppColors.adminBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration:
                BoxDecoration(
              color:
                  stat.iconBackground,
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
            ),
            child: Icon(
              stat.icon,
              color:
                  stat.iconColor,
              size: 24,
            ),
          ),
          const SizedBox(
            width: 15,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment
                      .center,
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  stat.value,
                  style:
                      const TextStyle(
                    color:
                        AppColors
                            .adminText,
                    fontSize: 25,
                    height: 1,
                    fontWeight:
                        FontWeight
                            .w900,
                  ),
                ),
                const SizedBox(
                  height: 5,
                ),
                Text(
                  stat.label,
                  style:
                      const TextStyle(
                    color:
                        AppColors
                            .adminText,
                    fontSize: 12,
                    fontWeight:
                        FontWeight
                            .w700,
                  ),
                ),
                const SizedBox(
                  height: 3,
                ),
                Text(
                  stat.subtitle,
                  maxLines: 1,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    color:
                        AppColors
                            .adminTextMuted,
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeptQuickActionsPanel() {
    return _deptPanel(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _deptPanelHeader(
            icon:
                Icons.bolt_rounded,
            title:
                'Quick Actions',
            subtitle:
                'Manage your department',
          ),
          const SizedBox(
            height: 14,
          ),
          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              const gap = 10.0;
              final cardWidth =
                  (constraints
                              .maxWidth -
                          gap) /
                      2;

              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width:
                        cardWidth,
                    child:
                        _deptQuickTile(
                      icon: Icons
                          .school_outlined,
                      title:
                          'View Instructors',
                      subtitle:
                          'Manage department instructors',
                      menu:
                          'Instructors',
                      background:
                          AdminColors.adminSurface,
                      iconColor:
                          AdminColors.adminPrimary,
                    ),
                  ),
                  SizedBox(
                    width:
                        cardWidth,
                    child:
                        _deptQuickTile(
                      icon: Icons
                          .groups_outlined,
                      title:
                          'View Students',
                      subtitle:
                          'Manage department students',
                      menu:
                          'Students',
                      background:
                          AdminColors.adminSurface,
                      iconColor:
                          AdminColors.adminPrimary,
                    ),
                  ),
                  SizedBox(
                    width:
                        cardWidth,
                    child:
                        _deptQuickTile(
                      icon: Icons
                          .bar_chart_rounded,
                      title:
                          'Admission Stanine',
                      subtitle:
                          'Set program stanine requirements',
                      menu:
                          'Admission Stanine',
                      background:
                          AdminColors.adminSurface,
                      iconColor:
                          AdminColors.adminPrimary,
                    ),
                  ),
                  SizedBox(
                    width:
                        cardWidth,
                    child:
                        _deptQuickTile(
                      icon: Icons
                          .description_outlined,
                      title:
                          'View Reports',
                      subtitle:
                          'Department examination reports',
                      menu:
                          'Reports',
                      background:
                          AdminColors.adminSurface,
                      iconColor:
                          AdminColors.adminPrimary,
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

  Widget _deptQuickTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String menu,
    required Color background,
    required Color iconColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          setState(() {
            _selectedMenu =
                menu;
          });

          if (menu ==
              'Instructors') {
            await _loadInstructors();
          }

          if (menu ==
              'Students') {
            await _loadStudents();
          }

          if (menu ==
              'Admission Stanine') {
            await this
                ._loadProgramStanines();
          }
        },
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        child: Ink(
          height: 112,
          padding:
              const EdgeInsets.all(
            14,
          ),
          decoration:
              BoxDecoration(
            color: background,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: AppColors
                  .adminBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration:
                    BoxDecoration(
                  color:
                      Colors.white
                          .withValues(
                    alpha: 0.72,
                  ),
                  borderRadius:
                      BorderRadius
                          .circular(12),
                ),
                child: Icon(
                  icon,
                  color:
                      iconColor,
                  size: 22,
                ),
              ),
              const SizedBox(
                width: 12,
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment:
                      MainAxisAlignment
                          .center,
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color:
                            AppColors
                                .adminText,
                        fontSize:
                            11.5,
                        fontWeight:
                            FontWeight
                                .w800,
                      ),
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color:
                            AppColors
                                .adminTextMuted,
                        fontSize: 9.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration:
                    const BoxDecoration(
                  color:
                      Colors.white,
                  shape:
                      BoxShape.circle,
                ),
                child: Icon(
                  Icons
                      .chevron_right_rounded,
                  color: iconColor,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeptCalendarPanel() {
    final month =
        _dashboardCalendarMonth;

    final firstDay =
        DateTime(
      month.year,
      month.month,
      1,
    );

    final days =
        DateTime(
      month.year,
      month.month + 1,
      0,
    ).day;

    final leading =
        firstDay.weekday % 7;

    final cells =
        <DateTime?>[];

    for (int i = 0;
        i < leading;
        i++) {
      cells.add(null);
    }

    for (int day = 1;
        day <= days;
        day++) {
      cells.add(
        DateTime(
          month.year,
          month.month,
          day,
        ),
      );
    }

    while (cells.length %
            7 !=
        0) {
      cells.add(null);
    }

    return _deptPanel(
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
                  color:
                      AdminColors.adminPrimarySoft,
                  borderRadius:
                      BorderRadius
                          .circular(10),
                ),
                child:
                    const Icon(
                  Icons
                      .calendar_month_rounded,
                  color:
                      AppColors
                          .adminPrimary,
                  size: 19,
                ),
              ),
              const SizedBox(
                width: 10,
              ),
              const Text(
                'Calendar',
                style:
                    TextStyle(
                  color:
                      AppColors
                          .adminText,
                  fontSize: 15,
                  fontWeight:
                      FontWeight.w800,
                ),
              ),
              const Spacer(),
              _calendarNavButton(
                icon:
                    Icons
                        .chevron_left_rounded,
                onTap: () {
                  setState(() {
                    _dashboardCalendarMonth =
                        DateTime(
                      month.year,
                      month.month -
                          1,
                    );
                  });
                },
              ),
              const SizedBox(
                width: 6,
              ),
              Text(
                _monthYearLabel(
                  month,
                ),
                style:
                    const TextStyle(
                  color:
                      AppColors
                          .adminText,
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w700,
                ),
              ),
              const SizedBox(
                width: 6,
              ),
              _calendarNavButton(
                icon:
                    Icons
                        .chevron_right_rounded,
                onTap: () {
                  setState(() {
                    _dashboardCalendarMonth =
                        DateTime(
                      month.year,
                      month.month +
                          1,
                    );
                  });
                },
              ),
              const SizedBox(
                width: 8,
              ),
              OutlinedButton(
                onPressed: () {
                  final now =
                      DateTime.now();

                  setState(() {
                    _dashboardCalendarMonth =
                        DateTime(
                      now.year,
                      now.month,
                    );
                  });
                },
                style:
                    OutlinedButton
                        .styleFrom(
                  foregroundColor:
                      AppColors
                          .adminText,
                  side:
                      const BorderSide(
                    color:
                        AppColors
                            .adminBorder,
                  ),
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius
                            .circular(10),
                  ),
                ),
                child:
                    const Text(
                  'Today',
                  style:
                      TextStyle(
                    fontSize: 10,
                    fontWeight:
                        FontWeight
                            .w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 15,
          ),

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final cellWidth =
                  constraints
                          .maxWidth /
                      7;

              const labels = [
                'Sun',
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
              ];

              return Column(
                children: [
                  Row(
                    children:
                        labels
                            .map(
                              (
                                label,
                              ) =>
                                  SizedBox(
                                width:
                                    cellWidth,
                                child:
                                    Center(
                                  child:
                                      Text(
                                    label,
                                    style:
                                        const TextStyle(
                                      color:
                                          AppColors
                                              .adminTextMuted,
                                      fontSize:
                                          9.5,
                                      fontWeight:
                                          FontWeight
                                              .w700,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  Wrap(
                    children:
                        cells.map(
                      (
                        date,
                      ) {
                        final isToday =
                            date !=
                                    null &&
                                _isSameDate(
                                  date,
                                  DateTime
                                      .now(),
                                );

                        return SizedBox(
                          width:
                              cellWidth,
                          height: 38,
                          child:
                              Center(
                            child:
                                date ==
                                        null
                                    ? const SizedBox
                                        .shrink()
                                    : Container(
                                        width:
                                            32,
                                        height:
                                            32,
                                        alignment:
                                            Alignment.center,
                                        decoration:
                                            BoxDecoration(
                                          color: isToday
                                              ? AppColors.adminPrimary
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(9),
                                        ),
                                        child:
                                            Text(
                                          '${date.day}',
                                          style:
                                              TextStyle(
                                            color: isToday
                                                ? Colors.white
                                                : AppColors.adminText,
                                            fontSize:
                                                10.5,
                                            fontWeight: isToday
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                          ),
                                        ),
                                      ),
                          ),
                        );
                      },
                    ).toList(),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _calendarNavButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color:
          AdminColors.adminSurfaceMuted,
      borderRadius:
          BorderRadius.circular(
        10,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(
          10,
        ),
        child: Container(
          width: 34,
          height: 34,
          decoration:
              BoxDecoration(
            border: Border.all(
              color:
                  AppColors
                      .adminBorder,
            ),
            borderRadius:
                BorderRadius.circular(
              10,
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color:
                AppColors.adminText,
          ),
        ),
      ),
    );
  }

  Widget _buildDeptActivityPanel() {
    final rows =
        <_DeptActivityRow>[
      _DeptActivityRow(
        icon:
            Icons.menu_book_outlined,
        title:
            'Subject records available',
        subtitle:
            '${_subjects.length} subject${_subjects.length == 1 ? '' : 's'} in your department',
        background:
            AdminColors.adminSurface,
        iconColor:
            AdminColors.adminPrimary,
      ),
      _DeptActivityRow(
        icon:
            Icons.school_outlined,
        title:
            'Instructor roster loaded',
        subtitle:
            '${_instructors.length} instructor${_instructors.length == 1 ? '' : 's'} available',
        background:
            AdminColors.adminSurface,
        iconColor:
            AdminColors.adminPrimary,
      ),
      _DeptActivityRow(
        icon:
            Icons.groups_outlined,
        title:
            'Student roster loaded',
        subtitle:
            '${_students.length} student${_students.length == 1 ? '' : 's'} in your department',
        background:
            AdminColors.adminSurface,
        iconColor:
            AdminColors.adminPrimary,
      ),
      _DeptActivityRow(
        icon:
            Icons.bar_chart_rounded,
        title:
            'Stanine settings loaded',
        subtitle:
            '${_programStanines.length} program setting${_programStanines.length == 1 ? '' : 's'} available',
        background:
            AdminColors.adminSurface,
        iconColor:
            AdminColors.adminPrimary,
      ),
    ];

    return _deptPanel(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _deptPanelHeader(
            icon:
                Icons.history_rounded,
            title:
                'Recent Department Activity',
            subtitle:
                'Current department data in EvalSmart',
          ),
          const SizedBox(
            height: 8,
          ),
          ...rows
              .asMap()
              .entries
              .map(
                (
                  entry,
                ) =>
                    _activityRow(
                  entry.value,
                  showDivider:
                      entry.key !=
                          rows.length -
                              1,
                ),
              ),
        ],
      ),
    );
  }

  Widget _activityRow(
    _DeptActivityRow row, {
    required bool showDivider,
  }) {
    return Column(
      children: [
        Padding(
          padding:
              const EdgeInsets
                  .symmetric(
            vertical: 9,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color:
                      row.background,
                  borderRadius:
                      BorderRadius
                          .circular(11),
                ),
                child: Icon(
                  row.icon,
                  color:
                      row.iconColor,
                  size: 19,
                ),
              ),
              const SizedBox(
                width: 11,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      row.title,
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color:
                            AppColors
                                .adminText,
                        fontSize:
                            11.5,
                        fontWeight:
                            FontWeight
                                .w700,
                      ),
                    ),
                    const SizedBox(
                      height: 3,
                    ),
                    Text(
                      row.subtitle,
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color:
                            AppColors
                                .adminTextMuted,
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: 10,
              ),
              const Text(
                'Current',
                style:
                    TextStyle(
                  color:
                      AppColors
                          .adminTextMuted,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            color:
                AppColors.adminBorder,
          ),
      ],
    );
  }

  Widget _buildDeptDistributionPanel() {
    final values = [
      _subjects.length,
      _instructors.length,
      _students.length,
    ];

    final total =
        values.fold<int>(
      0,
      (
        sum,
        value,
      ) =>
          sum + value,
    );

    return _deptPanel(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _deptPanelHeader(
            icon:
                Icons.pie_chart_outline_rounded,
            title:
                'Department Overview',
            subtitle:
                'Current department distribution',
          ),
          const SizedBox(
            height: 16,
          ),
          Row(
            children: [
              SizedBox(
                width: 126,
                height: 126,
                child: Stack(
                  alignment:
                      Alignment.center,
                  children: [
                    CustomPaint(
                      size:
                          const Size(
                        126,
                        126,
                      ),
                      painter:
                          _DeptOverviewDonutPainter(
                        values:
                            values,
                        colors: [
                          AdminColors.adminPrimary,
                          AdminColors.adminPrimaryDark,
                          AdminColors.adminPrimary.withValues(alpha: 0.55),
                        ],
                        backgroundColor:
                            AdminColors.adminSurfaceMuted,
                      ),
                    ),
                    Column(
                      mainAxisSize:
                          MainAxisSize.min,
                      children: [
                        Text(
                          '$total',
                          style:
                              const TextStyle(
                            color:
                                AppColors
                                    .adminText,
                            fontSize: 21,
                            fontWeight:
                                FontWeight
                                    .w900,
                          ),
                        ),
                        const Text(
                          'Total',
                          style:
                              TextStyle(
                            color:
                                AppColors
                                    .adminTextMuted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: 20,
              ),
              Expanded(
                child: Column(
                  children: [
                    _overviewLegend(
                      color:
                          AppColors
                              .adminPrimary,
                      label:
                          'Subjects',
                      value:
                          _subjects.length,
                    ),
                    const SizedBox(
                      height: 11,
                    ),
                    _overviewLegend(
                      color:
                          AdminColors.adminPrimaryDark,
                      label:
                          'Instructors',
                      value:
                          _instructors
                              .length,
                    ),
                    const SizedBox(
                      height: 11,
                    ),
                    _overviewLegend(
                      color:
                          AdminColors.adminPrimary.withValues(alpha: 0.55),
                      label:
                          'Students',
                      value:
                          _students.length,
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

  Widget _overviewLegend({
    required Color color,
    required String label,
    required int value,
  }) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration:
              BoxDecoration(
            color: color,
            shape:
                BoxShape.circle,
          ),
        ),
        const SizedBox(
          width: 8,
        ),
        Expanded(
          child: Text(
            label,
            style:
                const TextStyle(
              color:
                  AppColors
                      .adminTextMuted,
              fontSize: 10.5,
            ),
          ),
        ),
        Text(
          '$value',
          style:
              const TextStyle(
            color:
                AppColors.adminText,
            fontSize: 11,
            fontWeight:
                FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildDeptQuoteCard() {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets
              .fromLTRB(
        18,
        16,
        18,
        16,
      ),
      decoration:
          BoxDecoration(
        color:
            AdminColors.adminSurface,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color:
              AppColors.adminBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons
                .format_quote_rounded,
            color:
                AppColors
                    .adminPrimary,
            size: 25,
          ),
          const SizedBox(
            width: 10,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  '“Empowering education through guidance, standards, and service.”',
                  style:
                      TextStyle(
                    color:
                        AppColors
                            .adminPrimary,
                    fontSize: 11,
                    height: 1.5,
                    fontStyle:
                        FontStyle.italic,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                const SizedBox(
                  height: 5,
                ),
                Text(
                  '— Department Head Portal',
                  style:
                      TextStyle(
                    color:
                        AppColors
                            .adminPrimary
                            .withValues(
                      alpha: 0.78,
                    ),
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _deptPanel({
    required Widget child,
  }) {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color:
              AppColors.adminBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withValues(
              alpha: 0.025,
            ),
            blurRadius: 16,
            offset:
                const Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _deptPanelHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration:
              BoxDecoration(
            color:
                AdminColors.adminPrimarySoft,
            borderRadius:
                BorderRadius.circular(
              10,
            ),
          ),
          child: Icon(
            icon,
            color:
                AppColors.adminPrimary,
            size: 19,
          ),
        ),
        const SizedBox(
          width: 10,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style:
                    const TextStyle(
                  color:
                      AppColors
                          .adminText,
                  fontSize: 15,
                  fontWeight:
                      FontWeight.w800,
                ),
              ),
              const SizedBox(
                height: 2,
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow:
                    TextOverflow.ellipsis,
                style:
                    const TextStyle(
                  color:
                      AppColors
                          .adminTextMuted,
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _weekdayName(
    DateTime date,
  ) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return names[
        date.weekday - 1];
  }

  String _longDate(
    DateTime date,
  ) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _monthYearLabel(
    DateTime date,
  ) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[date.month - 1]} ${date.year}';
  }

  bool _isSameDate(
    DateTime a,
    DateTime b,
  ) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

}


class _DeptDashStat {
  final IconData icon;
  final String value;
  final String label;
  final String subtitle;
  final Color background;
  final Color iconBackground;
  final Color iconColor;

  const _DeptDashStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.subtitle,
    required this.background,
    required this.iconBackground,
    required this.iconColor,
  });
}

class _DeptActivityRow {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color background;
  final Color iconColor;

  const _DeptActivityRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.background,
    required this.iconColor,
  });
}

class _DeptOverviewDonutPainter
    extends CustomPainter {
  final List<int> values;
  final List<Color> colors;
  final Color backgroundColor;

  const _DeptOverviewDonutPainter({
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
        size.shortestSide / 2 -
            10;

    final rect =
        Rect.fromCircle(
      center: center,
      radius: radius,
    );

    const strokeWidth =
        15.0;

    final backgroundPaint =
        Paint()
          ..color =
              backgroundColor
          ..style =
              PaintingStyle.stroke
          ..strokeWidth =
              strokeWidth;

    canvas.drawCircle(
      center,
      radius,
      backgroundPaint,
    );

    final total =
        values.fold<int>(
      0,
      (
        sum,
        value,
      ) =>
          sum + value,
    );

    if (total <= 0) {
      return;
    }

    double startAngle =
        -3.141592653589793 /
            2;

    for (int i = 0;
        i < values.length;
        i++) {
      final value =
          values[i];

      if (value <= 0) {
        continue;
      }

      final sweep =
          (value / total) *
              3.141592653589793 *
              2;

      final paint =
          Paint()
            ..color =
                colors[i]
            ..style =
                PaintingStyle.stroke
            ..strokeWidth =
                strokeWidth
            ..strokeCap =
                StrokeCap.butt;

      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        paint,
      );

      startAngle +=
          sweep;
    }
  }

  @override
  bool shouldRepaint(
    covariant
        _DeptOverviewDonutPainter
            oldDelegate,
  ) {
    return oldDelegate.values !=
            values ||
        oldDelegate.colors !=
            colors ||
        oldDelegate
                .backgroundColor !=
            backgroundColor;
  }
}
