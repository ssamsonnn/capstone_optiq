part of '../admin_dashboard.dart';

extension _AdminNavigationActions
    on _AdminDashboardState {
  Future<void> _loadDashboardData() async {
    if (mounted) {
      setState(() {
        _isLoadingDashboard = true;
        _isLoadingActivity = true;
        _dashboardError = null;
        _resultsLoadError = null;
        _activityLoadError = null;
      });
    }

    try {
      String? resultsLoadError;
      String? activityLoadError;
      List<Map<String, dynamic>>
          activityLogs = [];

      try {
        activityLogs =
            await UserService.getActivityLogs(
          widget.token,
          limit: 8,
        );
      } catch (_) {
        activityLogs = [];
        activityLoadError = 'Recent activity could not be loaded. Refresh to try again.';
      }

      final users =
          await AuthService.getUsers(
        widget.token,
      );

      int applicants = 0;

      for (final user in users) {
        final role = (user['role'] ?? '')
            .toString()
            .trim()
            .toUpperCase();

        if (role == 'APPLICANT') {
          applicants++;
        }
      }

      int reportsGenerated = 0;
      int qualified = 0;
      int notQualified = 0;
      int pending = 0;

      try {
        final results =
            await AuthService
                .getAdmissionResults(
          widget.token,
        );

        reportsGenerated = results.length;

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
          } else if (
              status == 'NOT QUALIFIED' ||
              status == 'FAILED' ||
              status == 'FAIL') {
            notQualified++;
          } else {
            pending++;
          }
        }

        final applicantsWithoutResults =
            applicants - results.length;

        if (applicantsWithoutResults > 0) {
          pending +=
              applicantsWithoutResults;
        }
      } catch (e) {
        resultsLoadError = 'Admission results could not be loaded. Refresh to try again.';
        reportsGenerated = 0;
        qualified = 0;
        notQualified = 0;
        pending = applicants;
      }

      if (!mounted) return;

      setState(() {
        _totalUsers = users.length;
        _totalApplicants = applicants;
        _reportsGenerated =
            reportsGenerated;
        _qualified = qualified;
        _notQualified = notQualified;
        _pendingResults = pending;
        _activityLogs = activityLogs;
        _resultsLoadError = resultsLoadError;
        _activityLoadError = activityLoadError;
        _isLoadingActivity = false;
        _isLoadingDashboard = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingDashboard = false;
        _isLoadingActivity = false;
        _dashboardError =
            'Failed to load dashboard data.';
      });
    }
  }

  Widget _buildMobileDashboard() {
    return _buildModernDashboard();
  }

  Widget _buildSidebar() {
    return Container(
      width: 250,
      decoration:
          const BoxDecoration(
        color: AdminColors.navigationPrimary,
        borderRadius: BorderRadius.only(
          topRight:
              Radius.circular(32),
          bottomRight:
              Radius.circular(32),
        ),
      ),
      padding:
          const EdgeInsets.fromLTRB(
        12,
        18,
        0,
        16,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets.only(
              left: 10,
              right: 18,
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
                      SizedBox(
                        height: 2,
                      ),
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

          const SizedBox(height: 18),

          ...List.generate(
            menuItems.length,
            (index) {
              final item =
                  menuItems[index];

              return _buildSidebarItem(
                index: index,
                icon: item.icon,
                title: item.title,
              );
            },
          ),

          const Spacer(),

          Padding(
            padding:
                const EdgeInsets.only(
              left: 8,
              right: 16,
              bottom: 10,
            ),
            child: Container(
              padding:
                  const EdgeInsets.all(
                12,
              ),
              decoration: BoxDecoration(
                color: AdminColors.adminText
                    .withValues(
                  alpha: 0.10,
                ),
                border: Border.all(
                  color: AdminColors.adminText
                      .withValues(
                    alpha: 0.12,
                  ),
                ),
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration:
                        BoxDecoration(
                      color: AdminColors.adminText
                          .withValues(
                        alpha: 0.16,
                      ),
                      shape:
                          BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons
                          .admin_panel_settings_outlined,
                      color:
                          AdminColors.adminText,
                      size: 20,
                    ),
                  ),

                  const SizedBox(
                    width: 10,
                  ),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Text(
                          widget.username,
                          maxLines: 1,
                          overflow:
                              TextOverflow
                                  .ellipsis,
                          style:
                              const TextStyle(
                            color:
                                AdminColors.adminText,
                            fontSize: 12.5,
                            fontWeight:
                                FontWeight
                                    .w700,
                          ),
                        ),
                        const SizedBox(
                          height: 2,
                        ),
                        Text(
                          'Administrator',
                          style:
                              TextStyle(
                            color:
                                AdminColors.adminText
                                    .withValues(
                              alpha:
                                  0.68,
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

          _buildLogoutItem(),
        ],
      ),
    );
  }

  Widget _buildLogoutItem() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _showLogoutDialog,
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
                color: AdminColors.adminText
                    .withValues(
                  alpha: 0.88,
                ),
              ),

              const SizedBox(width: 11),

              Text(
                'Log Out',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AdminColors.adminText
                      .withValues(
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
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              16,
            ),
          ),
          title: const Text(
            'Logout',
            style: TextStyle(
              fontWeight:
                  FontWeight.w800,
              color: AdminColors.adminText,
            ),
          ),
          content: const Text(
            'Are you sure you want to logout?',
            style: TextStyle(
              color: AdminColors
                  .adminTextMuted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                );
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: AdminColors
                      .adminTextMuted,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                );

                Navigator.of(context)
                    .pushNamedAndRemoveUntil(
                  '/',
                  (route) => false,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    AdminColors.adminPrimary,
                foregroundColor:
                    Colors.white,
                elevation: 0,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
              ),
              child:
                  const Text('Logout'),
            ),
          ],
        );
      },
    );
  }
}
