part of '../student_dashboard.dart';

extension _StudentNavigationActions on _StudentDashboardState {
  Future<void> _refreshMobileDashboard() async {
    await Future.wait([
      _loadMySubjects(),
      _loadAcademicCalendar(),
      _loadNotifications(),
    ]);
  }

  Widget _buildMobileDashboard() {
    final visibleSubjects =
        _mySubjects.take(3).toList();
    final visibleUpcoming =
        _upcomingTests.take(2).toList();

    return RefreshIndicator(
      onRefresh:
          _refreshMobileDashboard,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: MobilePortalHeader(eyebrow: 'STUDENT PORTAL',
                title: 'Welcome, ${_studentProfileUsername}', subtitle: widget.studentNumber.isNotEmpty ? widget.studentNumber : 'Your classes, exams and results',
                actions: [
                IconButton(tooltip: 'Notifications', onPressed: () {
                  setState(() { _selectedMenu = 'Notifications'; });
                  _loadNotifications();
                }, icon: Badge(isLabelVisible: _notifications.isNotEmpty,
                  label: Text(_notifications.length > 9 ? '9+' : '${_notifications.length}'),
                  child: const Icon(Icons.notifications_none_rounded))),
                IconButton(tooltip: 'Refresh', onPressed: () { _refreshMobileDashboard(); },
                  icon: const Icon(Icons.refresh_rounded)),
              ],
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets
                      .fromLTRB(
                18,
                22,
                18,
                28,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  MobileMetricGrid(children: [
_mobileStatCard(
                          title:
                              'Subjects',
                          value:
                              '${_mySubjects.length}',
                          icon: Icons
                              .menu_book_outlined,
                        ),
_mobileStatCard(
                          title:
                              'Upcoming',
                          value:
                              '${_upcomingTests.length}',
                          icon: Icons
                              .event_note_outlined,
                        ),
]),
                  const SizedBox(
                    height: 26,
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
                    'Common student actions',
                    style: TextStyle(
                      color:
                          AppColors.textGray,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  _mobileQuickAction(
                    icon: Icons
                        .add_circle_outline_rounded,
                    title:
                        'Enroll Subject',
                    subtitle:
                        'Use an invitation code to join a subject',
                    onTap: () {
                      setState(() {
                        _selectedMenu =
                            'Enroll Subject';
                      });
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  MobileMetricGrid(children: [
_mobileMiniAction(
                          icon: Icons
                              .calendar_month_outlined,
                          label:
                              'Calendar',
                          onTap: () {
                            setState(() {
                              _selectedMenu =
                                  'Calendar';
                            });
                            _loadAcademicCalendar();
                          },
                        ),
_mobileMiniAction(
                          icon: Icons
                              .bar_chart_outlined,
                          label:
                              'Results',
                          onTap: () {
                            setState(() {
                              _selectedMenu =
                                  'Results';
                            });
                            _loadAcademicCalendar();
                          },
                        ),
]),
                  const SizedBox(
                    height: 28,
                  ),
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
                              style:
                                  TextStyle(
                                fontSize: 19,
                                fontWeight:
                                    FontWeight
                                        .w800,
                                color: AppColors
                                    .textDark,
                              ),
                            ),
                            SizedBox(
                              height: 3,
                            ),
                            Text(
                              'Your enrolled classes',
                              style:
                                  TextStyle(
                                color: AppColors
                                    .textGray,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_mySubjects.length >
                          3)
                        TextButton(
                          onPressed:
                              () {
                            setState(() {
                              _selectedMenu =
                                  'My Subjects';
                            });
                          },
                          child:
                              const Text(
                            'View all',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  if (_isLoadingSubjects)
                    const Padding(
                      padding:
                          EdgeInsets
                              .symmetric(
                        vertical: 36,
                      ),
                      child: Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    )
                  else if (_subjectsError !=
                      null)
                    _mobileEmptyCard(
                      icon: Icons
                          .cloud_off_outlined,
                      title:
                          'Unable to load subjects',
                      subtitle:
                          _subjectsError!,
                    )
                  else if (_mySubjects.isEmpty)
                    _mobileEmptyCard(
                      icon: Icons
                          .menu_book_outlined,
                      title:
                          'No enrolled subjects yet',
                      subtitle:
                          'Enroll using the invitation code provided by your instructor.',
                    )
                  else
                    ...visibleSubjects
                        .map(
                      (enrollment) =>
                          Padding(
                        padding:
                            const EdgeInsets
                                .only(
                          bottom: 12,
                        ),
                        child:
                            _mobileStudentSubjectCard(
                          enrollment,
                          showUnenroll:
                              false,
                        ),
                      ),
                    ),
                  const SizedBox(
                    height: 20,
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'Upcoming Exams',
                              style:
                                  TextStyle(
                                fontSize: 19,
                                fontWeight:
                                    FontWeight
                                        .w800,
                                color: AppColors
                                    .textDark,
                              ),
                            ),
                            SizedBox(
                              height: 3,
                            ),
                            Text(
                              'Tests scheduled for you',
                              style:
                                  TextStyle(
                                color: AppColors
                                    .textGray,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_upcomingTests.length >
                          2)
                        TextButton(
                          onPressed:
                              () {
                            setState(() {
                              _selectedMenu =
                                  'Calendar';
                            });
                          },
                          child:
                              const Text(
                            'View all',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  if (_isLoadingCalendar)
                    const Padding(
                      padding:
                          EdgeInsets
                              .symmetric(
                        vertical: 30,
                      ),
                      child: Center(
                        child:
                            CircularProgressIndicator(),
                      ),
                    )
                  else if (_calendarError !=
                      null)
                    _mobileEmptyCard(
                      icon: Icons
                          .calendar_month_outlined,
                      title:
                          'Unable to load exams',
                      subtitle:
                          _calendarError!,
                    )
                  else if (visibleUpcoming
                      .isEmpty)
                    _mobileEmptyCard(
                      icon: Icons
                          .event_available_outlined,
                      title:
                          'No upcoming exams',
                      subtitle:
                          'Your upcoming and ongoing tests will appear here.',
                    )
                  else
                    ...visibleUpcoming
                        .map(
                      (test) => Padding(
                        padding:
                            const EdgeInsets
                                .only(
                          bottom: 12,
                        ),
                        child:
                            _mobileExamCard(
                          test,
                        ),
                      ),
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
      case 'Enroll Subject':
        return _buildEnrollSubject();

      case 'My Subjects':
        return _buildMySubjects();

      case 'Calendar':
        return _buildExams();

      case 'Results':
        return _buildResults();

      case 'Notifications':
        return _buildNotifications();

      case 'Settings':
        return _buildSettings();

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
      padding: const EdgeInsets.fromLTRB(
        12,
        18,
        0,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(
              left: 10,
              right: 18,
            ),
            child: Row(
              children: [
                _StudentBrandMark(),
                SizedBox(width: 12),
                Expanded(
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
                        'Student Portal',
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
            Icons.add_circle_outline,
            'Enroll Subject',
          ),
          _sidebarItem(
            Icons.menu_book_outlined,
            'My Subjects',
          ),
          _sidebarItem(
            Icons.calendar_month_outlined,
            'Calendar',
          ),
          _sidebarItem(
            Icons.bar_chart_outlined,
            'Results',
          ),
          _sidebarItem(
            Icons.settings_outlined,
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
                      color: AdminColors.adminText.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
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
                          _studentProfileUsername,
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
                          widget.studentNumber.isNotEmpty
                              ? widget.studentNumber
                              : 'Student',
                          style: TextStyle(
                            color: AdminColors.adminText.withValues(alpha: 0.68),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              left: 8,
              right: 16,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _confirmLogout,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.logout_rounded,
                        color: AdminColors.adminText,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Logout',
                        style: TextStyle(
                          color: AdminColors.adminText.withValues(alpha: 0.88),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopNotificationBell() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AdminColors.adminSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AdminColors.adminBorder,
            ),
          ),
          child: IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              setState(() {
                _selectedMenu = 'Notifications';
              });

              _loadNotifications();
            },
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: _studentPrimary,
            ),
          ),
        ),
        if (_notifications.isNotEmpty)
          Positioned(
            right: -6,
            top: -6,
            child: Container(
              constraints: const BoxConstraints(
                minWidth: 20,
                minHeight: 20,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 5,
              ),
              decoration: const BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                _notifications.length > 9
                    ? '9+'
                    : '${_notifications.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }


  Widget _buildDashboardHome() {
    final visibleUpcoming = _upcomingTests.take(3).toList();
    final visibleResults = _availableResults.take(3).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeading(
            title: 'Dashboard',
            subtitle:
                'Welcome back, $_studentProfileUsername. Track your subjects, upcoming exams, and results here.',
            actions: [_buildDesktopNotificationBell()],
          ),
          const SizedBox(height: 26),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 980 ? 4 : 2;
              final spacing = 12.0;
              final width = (constraints.maxWidth -
                      (spacing * (columns - 1))) /
                  columns;

              final cards = [
                (
                  'Enrolled Subjects',
                  '${_mySubjects.length}',
                  Icons.menu_book_outlined,
                ),
                (
                  'Upcoming Exams',
                  '${_upcomingTests.length}',
                  Icons.event_note_outlined,
                ),
                (
                  'Completed Exams',
                  '${_completedTests.length}',
                  Icons.check_circle_outline_rounded,
                ),
                (
                  'Available Results',
                  '${_availableResults.length}',
                  Icons.bar_chart_rounded,
                ),
              ];

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: cards
                    .map(
                      (card) => SizedBox(
                        width: width,
                        child: _statCard(
                          title: card.$1,
                          value: card.$2,
                          icon: card.$3,
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final useColumns = constraints.maxWidth >= 980;

              final subjects = _sectionCard(
                title: 'My Subjects',
                child: _buildDashboardSubjectsGrid(),
              );

              final latestResults = _sectionCard(
                title: 'Latest Results',
                child: _isLoadingCalendar
                    ? const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 24,
                        ),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _studentPrimary,
                          ),
                        ),
                      )
                    : visibleResults.isEmpty
                        ? _placeholderBox(
                            icon: Icons.bar_chart_outlined,
                            title: 'No exam results yet',
                            subtitle:
                                'Your completed exam results will appear here after processing.',
                          )
                        : LayoutBuilder(
                            builder: (context, resultConstraints) {
                              final availableWidth = resultConstraints.hasBoundedWidth
                                  ? resultConstraints.maxWidth
                                  : MediaQuery.sizeOf(context).width;
                              final columns = availableWidth >= 760
                                  ? 3
                                  : availableWidth >= 430
                                      ? 2
                                      : 1;
                              const gap = 10.0;
                              final cardWidth =
                                  (availableWidth - (gap * (columns - 1))) /
                                      columns;

                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: visibleResults
                                    .map(
                                      (test) => SizedBox(
                                        width: cardWidth,
                                        child: _dashboardResultCard(test),
                                      ),
                                    )
                                    .toList(),
                              );
                            },
                          ),
              );

              final upcoming = _sectionCard(
                title: 'Upcoming Exams',
                child: _isLoadingCalendar
                    ? const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 28,
                        ),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _studentPrimary,
                          ),
                        ),
                      )
                    : _calendarError != null
                        ? _placeholderBox(
                            icon: Icons.cloud_off_outlined,
                            title: 'Unable to load exams',
                            subtitle: _calendarError!,
                          )
                        : visibleUpcoming.isEmpty
                            ? _placeholderBox(
                                icon: Icons.event_available_outlined,
                                title: 'No upcoming exams',
                                subtitle:
                                    'Your upcoming and ongoing tests will appear here.',
                              )
                            : Column(
                                children: visibleUpcoming
                                    .map(_examCard)
                                    .toList(),
                              ),
              );

              if (!useColumns) {
                return Column(
                  children: [
                    subjects,
                    const SizedBox(height: 16),
                    latestResults,
                    const SizedBox(height: 16),
                    upcoming,
                  ],
                );
              }

              const gap = 16.0;
              final leftWidth = (constraints.maxWidth - gap) * 0.60;
              final rightWidth = constraints.maxWidth - gap - leftWidth;

              return Row(
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: leftWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        subjects,
                        const SizedBox(height: 16),
                        latestResults,
                      ],
                    ),
                  ),
                  const SizedBox(width: gap),
                  SizedBox(
                    width: rightWidth,
                    child: upcoming,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardSubjectsGrid() {
    if (_isLoadingSubjects) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(
            color: _studentPrimary,
          ),
        ),
      );
    }

    if (_subjectsError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _studentBorder),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.error,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              _subjectsError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loadMySubjects,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (_mySubjects.isEmpty) {
      return _placeholderBox(
        icon: Icons.menu_book_outlined,
        title: 'No enrolled subjects yet',
        subtitle:
            'Enter the invitation code provided by your instructor to enroll.',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final columns = availableWidth >= 760
            ? 3
            : availableWidth >= 430
                ? 2
                : 1;
        const gap = 10.0;
        final cardWidth = (availableWidth - (gap * (columns - 1))) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: _mySubjects
              .map(
                (enrollment) => SizedBox(
                  width: cardWidth,
                  child: _dashboardSubjectCard(enrollment),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _dashboardSubjectCard(
    Map<String, dynamic> enrollment,
  ) {
    final subject = _getSubject(enrollment);
    final code = subject['code']?.toString() ?? 'SUBJECT';
    final name = subject['name']?.toString() ?? 'Unnamed Subject';
    final instructor = subject['instructor_name']?.toString() ?? '';
    final schedule = subject['schedule']?.toString() ?? '';
    final departmentCode = subject['department_code']?.toString() ?? '';

    return Container(
      constraints: const BoxConstraints(minHeight: 136),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _studentBorder),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _studentSoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.menu_book_outlined,
                  color: _studentPrimary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _studentTextDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: _studentSoft,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  code,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _studentPrimary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (departmentCode.isNotEmpty)
                Text(
                  departmentCode,
                  style: const TextStyle(
                    color: _studentTextMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          if (instructor.isNotEmpty)
            _studentSubjectMeta(
              Icons.person_outline_rounded,
              instructor,
            ),
          if (schedule.isNotEmpty) ...[
            const SizedBox(height: 5),
            _studentSubjectMeta(
              Icons.schedule_outlined,
              schedule,
            ),
          ],
        ],
      ),
    );
  }

  Widget _dashboardResultCard(
    Map<String, dynamic> test,
  ) {
    final title = test['title']?.toString() ?? 'Academic Test';
    final subjectCode = test['subject_code']?.toString() ?? '';
    final subjectName = test['subject_name']?.toString() ?? '';
    final status = (test['status'] ?? 'UPCOMING').toString().toUpperCase();
    final hasBatch = test['has_batch'] == true;
    final scoreStatus =
        (test['score_status'] ?? 'NOT_AVAILABLE').toString().toUpperCase();

    final scheduleText = hasBatch
        ? '${_formatDate(test['schedule_date'])} • '
            '${_formatTime(test['start_time'])} - '
            '${_formatTime(test['end_time'])}'
        : 'Schedule to be announced';

    final scoreText = scoreStatus == 'PENDING'
        ? 'Score pending'
        : scoreStatus == 'AVAILABLE'
            ? '${test['score'] ?? '-'} / ${test['total_items'] ?? '-'}'
            : 'Score not available yet';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: () => _showTestInformation(test),
        borderRadius: BorderRadius.circular(11),
        child: Container(
          constraints: const BoxConstraints(minHeight: 136),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: _studentBorder),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _studentSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.assignment_outlined,
                      color: _studentPrimary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _studentTextDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  _statusChip(status),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                [subjectCode, subjectName]
                    .where((value) => value.isNotEmpty)
                    .join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.textGray,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              _smallInfo(Icons.schedule_outlined, scheduleText),
              const SizedBox(height: 5),
              _smallInfo(Icons.bar_chart_outlined, scoreText),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarContent() {
    if (_isLoadingCalendar) {
      return Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(_studentPrimary),
          ),
        ),
      );
    }

    if (_calendarError != null) {
      return _calendarErrorBox();
    }

    if (_academicTests.isEmpty) {
      return _placeholderBox(
        icon: Icons.calendar_month_outlined,
        title: 'No tests posted yet',
        subtitle: 'Tests posted by instructors in your enrolled subjects will appear here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upcoming & Ongoing',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _studentTextDark,
          ),
        ),
        const SizedBox(height: 14),
        if (_upcomingTests.isEmpty)
          _placeholderBox(
            icon: Icons.event_available_outlined,
            title: 'No upcoming tests',
            subtitle: 'You have no upcoming or ongoing academic tests.',
          )
        else
          ..._upcomingTests.map(_examCard),
        const SizedBox(height: 28),
        const Text(
          'Completed',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _studentTextDark,
          ),
        ),
        const SizedBox(height: 14),
        if (_completedTests.isEmpty)
          _placeholderBox(
            icon: Icons.check_circle_outline,
            title: 'No completed tests',
            subtitle: 'Completed academic tests will appear here.',
          )
        else
          ..._completedTests.map(_examCard),
      ],
    );
  }

}


class _StudentBrandMark extends StatelessWidget {
  const _StudentBrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}
