part of '../admin_dashboard.dart';

extension _AdminSharedActions
    on _AdminDashboardState {
  Widget _buildMobileScaffold() {
    Widget content;

    switch (selectedIndex) {
      case 1:
        content = UserManagement(
          key: const ValueKey(
            'mobile-user-management',
          ),
          username: widget.username,
          token: widget.token,
          openAddUserOnLoad:
              _openAddUserOnLoad,
          onAddUserAutoOpened: () {
            if (mounted) {
              setState(() {
                _openAddUserOnLoad =
                    false;
              });
            }
          },
        );
        break;

      case 2:
        content =
            _buildMobileReports();
        break;

      case 3:
        content =
            _buildMobileSettings();
        break;

      default:
        content =
            _buildMobileDashboard();
    }

    return MobilePortalScaffold(
      title: switch (selectedIndex) { 1 => 'User Management', 2 => 'Reports', 3 => 'My profile', _ => 'EvalSmart Admin' },
      drawer: _buildAdminMobileDrawer(),
      body: content,
      bottomNavigationBar: _buildMobileBottomNavigation(),
    );
  }

  Widget _buildAdminMobileDrawer() {
    return Container(
      color: AdminColors.navigationPrimary,
      padding:
          const EdgeInsets.fromLTRB(
        16,
        20,
        16,
        16,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 10,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration:
                      BoxDecoration(
                    color: AdminColors.adminText
                        .withValues(
                      alpha: 0.14,
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(12),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: AdminColors.adminText,
                    size: 24,
                  ),
                ),

                const SizedBox(
                  width: 12,
                ),

                const Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        'EvalSmart',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight:
                              FontWeight
                                  .w800,
                          color:
                              AdminColors.adminText,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Admin Portal',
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

          const SizedBox(height: 22),

          _adminMobileDrawerItem(
            icon:
                Icons.dashboard_outlined,
            activeIcon:
                Icons.dashboard_rounded,
            title: 'Dashboard',
            destination: 0,
          ),

          const SizedBox(height: 4),

          _adminMobileDrawerItem(
            icon:
                Icons.people_outline_rounded,
            activeIcon:
                Icons.people_rounded,
            title: 'User Management',
            destination: 1,
          ),

          const SizedBox(height: 4),

          _adminMobileDrawerItem(
            icon: Icons.bar_chart_outlined,
            activeIcon: Icons.bar_chart,
            title: 'Reports',
            destination: 2,
          ),

          const SizedBox(height: 4),

          _adminMobileDrawerItem(
            icon: Icons.person_outline,
            activeIcon: Icons.person,
            title: 'My profile',
            destination: 3,
          ),

          const Spacer(),

          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.of(context)
                    .pop();

                _showLogoutDialog();
              },
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              child: Padding(
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 20,
                      color: AdminColors.adminText
                          .withValues(
                        alpha: 0.92,
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    Text(
                      'Log Out',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            FontWeight
                                .w600,
                        color: AdminColors.adminText
                            .withValues(
                          alpha: 0.92,
                        ),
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

  Widget _adminMobileDrawerItem({
    required IconData icon,
    required IconData activeIcon,
    required String title,
    required int destination,
  }) {
    final selected =
        selectedIndex == destination;

    return Material(
      color: selected
          ? Colors.white
          : Colors.transparent,
      borderRadius:
          BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          Navigator.of(context).pop();

          setState(() {
            selectedIndex =
                destination;
          });

          if (destination == 0) {
            _loadDashboardData();
          }
        },
        borderRadius:
            BorderRadius.circular(14),
        child: Padding(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? activeIcon
                    : icon,
                size: 20,
                color: selected
                    ? AdminColors
                        .adminPrimary
                    : AdminColors.adminText,
              ),

              const SizedBox(
                width: 12,
              ),

              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        selected
                            ? FontWeight
                                .w700
                            : FontWeight
                                .w600,
                    color: selected
                        ? AdminColors
                            .adminPrimary
                        : AdminColors.adminText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileReports() {
    return _buildModernReports();
  }

  Widget _buildMobileSettings() {
    return _buildModernProfile();
  }

  Widget _buildMobileBottomNavigation() {
    return NavigationBar(backgroundColor: AdminColors.adminSurface,
      indicatorColor: AdminColors.adminPrimarySoft,
      selectedIndex: selectedIndex.clamp(0, 3).toInt(),
      onDestinationSelected: (index) {
        setState(() => selectedIndex = index);
        if (index == 0) _loadDashboardData();
      }, destinations: const [
        NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Users'),
        NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Reports'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
      ]);
  }

  Widget _mobileErrorCard(
    String message,
  ) {
    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 14,
      ),
      padding:
          const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius:
            BorderRadius.circular(14),
        border: Border.all(
          color: AdminColors.adminBorder,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons
                .error_outline_rounded,
            color:
                AdminColors.adminDanger,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style:
                  const TextStyle(
                color:
                    AdminColors.adminText,
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed:
                _loadDashboardData,
            child: const Text(
              'Retry',
              style: TextStyle(
                color: AdminColors
                    .adminPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPage() {
    switch (selectedIndex) {
      case 0:
        return _buildDashboardPage(
          key: const ValueKey(
            'dashboard',
          ),
        );

      case 1:
        return UserManagement(
          key: const ValueKey(
            'user-management',
          ),
          username: widget.username,
          token: widget.token,
          openAddUserOnLoad:
              _openAddUserOnLoad,
          onAddUserAutoOpened: () {
            if (mounted) {
              setState(() {
                _openAddUserOnLoad =
                    false;
              });
            }
          },
        );

      case 2:
        return _buildComingSoonPage(
          key: const ValueKey(
            'reports',
          ),
          icon:
              Icons.bar_chart_outlined,
          title: 'Reports',
          subtitle:
              'View examination results and system reports.',
        );

      case 3:
        return _buildModernProfile();

      default:
        return _buildDashboardPage(
          key: const ValueKey(
            'dashboard-default',
          ),
        );
    }
  }

  Widget _buildStatisticsGrid() {
    final statistics = [
      _StatisticData(
        title: 'Total Users',
        value: _totalUsers.toString(),
        icon:
            Icons.people_outline_rounded,
      ),
      _StatisticData(
        title: 'Reports Generated',
        value:
            _reportsGenerated.toString(),
        icon:
            Icons.bar_chart_outlined,
      ),
      _StatisticData(
        title: 'Total Applicants',
        value:
            _totalApplicants.toString(),
        icon:
            Icons.person_search_outlined,
      ),
      _StatisticData(
        title: 'Qualified',
        value: _qualified.toString(),
        icon: Icons
            .check_circle_outline_rounded,
      ),
      _StatisticData(
        title: 'Not Qualified',
        value:
            _notQualified.toString(),
        icon:
            Icons.cancel_outlined,
      ),
      _StatisticData(
        title: 'Pending Results',
        value:
            _pendingResults.toString(),
        icon:
            Icons.access_time_rounded,
      ),
    ];

    return LayoutBuilder(
      builder:
          (context, constraints) {
        int columns = 3;

        if (constraints.maxWidth <
            980) {
          columns = 2;
        }

        if (constraints.maxWidth <
            620) {
          columns = 1;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics:
              const NeverScrollableScrollPhysics(),
          itemCount:
              statistics.length,
          gridDelegate:
              SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount:
                columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            mainAxisExtent:
                columns == 1
                    ? 82
                    : columns == 2
                    ? 96
                    : 108,
          ),
          itemBuilder:
              (context, index) {
            return _buildStatisticCard(
              statistics[index],
            );
          },
        );
      },
    );
  }

  Widget
      _buildRecentActivities() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        border: Border.all(
          color: AdminColors.adminBorder,
        ),
        borderRadius:
            BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(
              alpha: 0.018,
            ),
            blurRadius: 14,
            offset:
                const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 19,
                color: AdminColors
                    .adminPrimary,
              ),

              const SizedBox(
                width: 8,
              ),

              const Expanded(
                child: Text(
                  'Recent Activity',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight.w800,
                    color: AdminColors
                        .adminText,
                  ),
                ),
              ),

              IconButton(
                tooltip:
                    'Refresh activity',
                onPressed:
                    _isLoadingDashboard
                        ? null
                        : _loadDashboardData,
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 18,
                ),
                color: AdminColors
                    .adminTextMuted,
              ),
            ],
          ),

          const SizedBox(
            height: 4,
          ),

          const Text(
            'Latest administrator actions recorded by EvalSmart',
            style: TextStyle(
              fontSize: 10.5,
              color: AdminColors
                  .adminTextMuted,
            ),
          ),

          const SizedBox(
            height: 14,
          ),

          if (_isLoadingActivity)
            const Padding(
              padding:
                  EdgeInsets.symmetric(
                vertical: 28,
              ),
              child: Center(
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                  color:
                      AdminColors.adminPrimary,
                ),
              ),
            )
          else if (_activityLogs.isEmpty)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 28,
              ),
              decoration:
                  BoxDecoration(
                color: AdminColors
                    .adminSurfaceMuted,
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
                border: Border.all(
                  color: AdminColors
                      .adminBorder,
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons
                        .history_toggle_off_rounded,
                    size: 34,
                    color: AdminColors
                        .adminTextMuted,
                  ),
                  SizedBox(height: 9),
                  Text(
                    'No admin activity yet',
                    style: TextStyle(
                      color: AdminColors
                          .adminText,
                      fontSize: 12.5,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Create, edit, change status, or delete an account '
                    'and the action will appear here.',
                    textAlign:
                        TextAlign.center,
                    style: TextStyle(
                      color: AdminColors
                          .adminTextMuted,
                      fontSize: 10.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._activityLogs
                .take(6)
                .map(
                  (activity) =>
                      _activityItem(
                    activity,
                  ),
                ),
        ],
      ),
    );
  }
}
