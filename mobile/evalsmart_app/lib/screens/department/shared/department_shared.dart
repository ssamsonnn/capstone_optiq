part of '../dept_dashboard.dart';

extension _DepartmentSharedActions
    on _DeptDashboardState {
  Widget _buildMobileScaffold() {
    Widget content;

    switch (_selectedMenu) {
      case 'Instructors':
        content =
            _buildMobileInstructorsPage();
        break;

      case 'Students':
        content =
            _buildMobileStudentsPage();
        break;

      case 'Settings':
        content =
            _buildMobileSettings();
        break;

      default:
        content =
            _buildOsasMobileDashboard();
    }

    return MobilePortalScaffold(
      title: _selectedMenu == 'Dashboard' ? 'EvalSmart Department' : _selectedMenu,
      drawer: _buildDepartmentMobileDrawer(),
      body: content,
      bottomNavigationBar: _buildMobileBottomNavigation(),
    );
  }

  Widget
      _buildDepartmentMobileDrawer() {
    return Container(
      color: AppColors.adminPrimary,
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
                    color: Colors.white
                        .withValues(
                      alpha: 0.14,
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(12),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Colors.white,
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
                              Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Department Head',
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

          _departmentMobileDrawerItem(
            icon:
                Icons.dashboard_outlined,
            activeIcon:
                Icons.dashboard_rounded,
            title: 'Dashboard',
            menu: 'Dashboard',
          ),

          const SizedBox(height: 4),

          _departmentMobileDrawerItem(
            icon:
                Icons.school_outlined,
            activeIcon:
                Icons.school_rounded,
            title: 'Instructors',
            menu: 'Instructors',
          ),

          const SizedBox(height: 4),

          _departmentMobileDrawerItem(
            icon:
                Icons.groups_outlined,
            activeIcon:
                Icons.groups_rounded,
            title: 'Students',
            menu: 'Students',
          ),

          const SizedBox(height: 4),

          _departmentMobileDrawerItem(
            icon:
                Icons.settings_outlined,
            activeIcon:
                Icons.settings_rounded,
            title: 'Settings',
            menu: 'Settings',
          ),

          const Spacer(),

          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.of(context)
                    .pop();

                _confirmLogout();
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
                      color: Colors.white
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
                        color: Colors.white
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

  Widget _departmentMobileDrawerItem({
    required IconData icon,
    required IconData activeIcon,
    required String title,
    required String menu,
  }) {
    final selected =
        _selectedMenu == menu;

    return Material(
      color: selected
          ? Colors.white
          : Colors.transparent,
      borderRadius:
          BorderRadius.circular(14),
      child: InkWell(
        onTap: () async {
          Navigator.of(context).pop();

          setState(() {
            _selectedMenu = menu;
          });

          if (menu == 'Dashboard') {
            await _loadDashboardData();
          } else if (menu ==
              'Instructors') {
            await _loadInstructors();
          } else if (menu ==
              'Students') {
            await _loadStudents();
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
                    ? AppColors
                        .adminPrimary
                    : Colors.white,
              ),
              const SizedBox(width: 12),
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
                        ? AppColors
                            .adminPrimary
                        : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileStudentsPage() {
    return RefreshIndicator(
      color: AppColors.adminPrimary,
      onRefresh: _loadStudents,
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
            _mobileDeptPageHeader(
              title: 'Students',
              subtitle:
                  'Students assigned to your department',
              icon:
                  Icons.groups_outlined,
            ),

            const SizedBox(height: 18),

            if (_isLoadingStudents)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(
                    color: AppColors
                        .adminPrimary,
                  ),
                ),
              )
            else if (_students.isEmpty)
              _mobileDeptEmptyCard(
                icon:
                    Icons.groups_outlined,
                title:
                    'No students found',
                subtitle:
                    'No active students are assigned to your department.',
              )
            else
              ..._students.map(
                (person) =>
                    _mobileDeptPersonCard(
                  person,
                  'Student',
                  Icons.person_outline,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileSettings() {
    return SingleChildScrollView(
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
          _mobileDeptPageHeader(
            title: 'Settings',
            subtitle:
                'Department Head account',
            icon:
                Icons.settings_outlined,
          ),

          const SizedBox(height: 18),
          AccountProfileSection(
            token: widget.token,
            fallbackUsername: widget.username,
            roleLabel: 'Department Head',
          ),

          const SizedBox(height: 14),

          _mobileDeptAction(
            icon:
                Icons.logout_rounded,
            title: 'Logout',
            subtitle:
                'Sign out of your EvalSmart account',
            onTap: _confirmLogout,
            destructive: true,
          ),
        ],
      ),
    );
  }

  Widget
      _buildMobileBottomNavigation() {
    int currentIndex;

    switch (_selectedMenu) {
      case 'Instructors':
        currentIndex = 1;
        break;

      case 'Students':
        currentIndex = 2;
        break;

      case 'Settings':
        currentIndex = 3;
        break;

      default:
        currentIndex = 0;
    }

    return MobilePortalNavigation(
      selectedIndex: currentIndex,
      onSelected: (index) async {
            final label =
                switch (index) {
              1 => 'Instructors',
              2 => 'Students',
              3 => 'Settings',
              _ => 'Dashboard',
            };

            setState(() {
              _selectedMenu = label;
            });

            if (label ==
                'Dashboard') {
              await _loadDashboardData();
            } else if (label ==
                'Instructors') {
              await _loadInstructors();
            } else if (label ==
                'Students') {
              await _loadStudents();
            }
          },
      items: const [
            BottomNavigationBarItem(
              icon: Icon(
                Icons.home_outlined,
              ),
              activeIcon: Icon(
                Icons.home_rounded,
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.school_outlined,
              ),
              activeIcon: Icon(
                Icons.school_rounded,
              ),
              label: 'Instructors',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.groups_outlined,
              ),
              activeIcon: Icon(
                Icons.groups_rounded,
              ),
              label: 'Students',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.settings_outlined,
              ),
              activeIcon: Icon(
                Icons.settings_rounded,
              ),
              label: 'Settings',
            ),
          ],
    );
  }

  Widget _buildStudentsPage() {
    return RefreshIndicator(
      color: AppColors.adminPrimary,
      onRefresh: _loadStudents,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          16,
          12,
          16,
          22,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _buildStudentHero(),

            const SizedBox(height: 12),

            _buildStudentStats(),

            const SizedBox(height: 12),

            _buildStudentDirectory(),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentHero() {
    return const AdminPageHeading(
      title: 'Students',
      subtitle: 'View students assigned to your department.',
    );
  }
    Widget _buildStudentStats() {
    final total =
        _students.length;

    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final useRow =
            constraints.maxWidth >=
                720;

        final totalCard =
            _studentSummaryCard(
          icon:
              Icons.groups_2_outlined,
          value:
              total.toString(),
          title:
              'Total Students',
          subtitle:
              'Assigned to your department',
          background:
              AdminColors.adminPrimarySoft,
          iconBackground:
              AdminColors.adminPrimarySoft,
          iconColor:
              AppColors.adminPrimary,
        );

        final statusCard =
            _studentSummaryCard(
          icon:
              Icons.verified_outlined,
          value:
              total.toString(),
          title:
              'Active Students',
          subtitle:
              'Current student records',
          background:
              AdminColors.adminSurfaceMuted,
          iconBackground:
              AdminColors.adminPrimarySoft,
          iconColor:
              AdminColors.adminPrimary,
        );

        if (!useRow) {
          return Column(
            children: [
              totalCard,
              const SizedBox(
                height: 10,
              ),
              statusCard,
            ],
          );
        }

        return Row(
          children: [
            Expanded(
              child: totalCard,
            ),
            const SizedBox(
              width: 12,
            ),
            Expanded(
              child: statusCard,
            ),
          ],
        );
      },
    );
  }

  Widget _studentSummaryCard({
    required IconData icon,
    required String value,
    required String title,
    required String subtitle,
    required Color background,
    required Color iconBackground,
    required Color iconColor,
  }) {
    return Container(
      constraints:
          const BoxConstraints(
        minHeight: 102,
      ),
      padding:
          const EdgeInsets.all(
        15,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius:
            BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius:
                  BorderRadius.circular(
                13,
              ),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 22,
            ),
          ),

          const SizedBox(
            width: 13,
          ),

          Expanded(
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style:
                      const TextStyle(
                    color: AppColors
                        .adminText,
                    fontSize: 23,
                    height: 1,
                    fontWeight:
                        FontWeight.w900,
                  ),
                ),

                const SizedBox(
                  height: 5,
                ),

                Text(
                  title,
                  style:
                      const TextStyle(
                    color: AppColors
                        .adminText,
                    fontSize: 11.5,
                    fontWeight:
                        FontWeight.w700,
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
                    color: AppColors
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

  Widget _buildStudentDirectory() {
    return _DeptStudentDirectory(
      token: widget.token,
      students: _students,
      isLoading:
          _isLoadingStudents,
      onRefresh:
          _loadStudents,
    );
  }

  Widget _buildDepartmentSettingsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 40),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AdminPageHeading(
                title: 'Settings',
                subtitle: 'Manage your account profile and security.',
              ),
              const SizedBox(height: 22),
              AccountProfileSection(
                token: widget.token,
                fallbackUsername: widget.username,
                roleLabel: 'Department Head',
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _DeptStudentDirectory
    extends StatefulWidget {
  final String token;
  final List<dynamic> students;
  final bool isLoading;

  final Future<void> Function()
      onRefresh;

  const _DeptStudentDirectory({
    required this.token,
    required this.students,
    required this.isLoading,
    required this.onRefresh,
  });

  @override
  State<_DeptStudentDirectory>
      createState() =>
          _DeptStudentDirectoryState();
}

class _DeptStudentDirectoryState
    extends State<_DeptStudentDirectory> {
  final TextEditingController
      _searchController =
      TextEditingController();

  String _query = '';

  int _currentPage = 0;

  static const int _rowsPerPage =
      8;

  @override
  void didUpdateWidget(
    covariant _DeptStudentDirectory
        oldWidget,
  ) {
    super.didUpdateWidget(
      oldWidget,
    );

    final totalPages =
        _pageCount(
      _filteredStudents,
    );

    if (totalPages == 0) {
      _currentPage = 0;
    } else if (_currentPage >=
        totalPages) {
      _currentPage =
          totalPages - 1;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<dynamic>
      get _filteredStudents {
    final query =
        _query.trim().toLowerCase();

    if (query.isEmpty) {
      return widget.students;
    }

    return widget.students.where(
      (person) {
        final firstName =
            person['first_name']
                    ?.toString()
                    .toLowerCase() ??
                '';

        final lastName =
            person['last_name']
                    ?.toString()
                    .toLowerCase() ??
                '';

        final username =
            person['username']
                    ?.toString()
                    .toLowerCase() ??
                '';

        final email =
            person['email']
                    ?.toString()
                    .toLowerCase() ??
                '';

        final fullName =
            '$firstName $lastName';

        return fullName.contains(
              query,
            ) ||
            username.contains(
              query,
            ) ||
            email.contains(
              query,
            );
      },
    ).toList();
  }

  int _pageCount(
    List<dynamic> items,
  ) {
    if (items.isEmpty) {
      return 0;
    }

    return (items.length /
            _rowsPerPage)
        .ceil();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final filtered =
        _filteredStudents;

    final totalPages =
        _pageCount(filtered);

    final safePage =
        totalPages == 0
            ? 0
            : _currentPage.clamp(
                0,
                totalPages - 1,
              );

    final startIndex =
        filtered.isEmpty
            ? 0
            : safePage *
                _rowsPerPage;

    final endIndex =
        filtered.isEmpty
            ? 0
            : (startIndex +
                    _rowsPerPage)
                .clamp(
                0,
                filtered.length,
              );

    final visibleRows =
        filtered.isEmpty
            ? <dynamic>[]
            : filtered.sublist(
                startIndex,
                endIndex,
              );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets.fromLTRB(
              16,
              16,
              16,
              14,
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
                        color:
                            AdminColors.adminPrimarySoft,
                        borderRadius:
                            BorderRadius
                                .circular(10),
                      ),
                      child:
                          const Icon(
                        Icons
                            .groups_outlined,
                        color: AppColors
                            .adminPrimary,
                        size: 19,
                      ),
                    ),

                    const SizedBox(
                      width: 10,
                    ),

                    const Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            'Student Directory',
                            style:
                                TextStyle(
                              color: AppColors
                                  .adminText,
                              fontSize: 15,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                          SizedBox(
                            height: 2,
                          ),
                          Text(
                            'Students currently assigned to your department',
                            style:
                                TextStyle(
                              color: AppColors
                                  .adminTextMuted,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration:
                          BoxDecoration(
                        color:
                            AdminColors.adminPrimarySoft,
                        borderRadius:
                            BorderRadius
                                .circular(20),
                      ),
                      child: Text(
                        '${widget.students.length} '
                        '${widget.students.length == 1 ? 'Student' : 'Students'}',
                        style:
                            const TextStyle(
                          color: AppColors
                              .adminPrimary,
                          fontSize: 9.5,
                          fontWeight:
                              FontWeight
                                  .w800,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 14,
                ),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller:
                            _searchController,
                        onChanged: (
                          value,
                        ) {
                          setState(() {
                            _query = value;
                            _currentPage =
                                0;
                          });
                        },
                        decoration:
                            InputDecoration(
                          hintText:
                              'Search student by name, email, or username...',
                          hintStyle:
                              const TextStyle(
                            color: AppColors
                                .adminTextMuted,
                            fontSize:
                                10.5,
                          ),
                          prefixIcon:
                              const Icon(
                            Icons
                                .search_rounded,
                            size: 19,
                            color: AppColors
                                .adminTextMuted,
                          ),
                          suffixIcon:
                              _query.isNotEmpty
                                  ? IconButton(
                                      tooltip:
                                          'Clear search',
                                      onPressed:
                                          () {
                                        _searchController
                                            .clear();

                                        setState(
                                          () {
                                            _query =
                                                '';
                                            _currentPage =
                                                0;
                                          },
                                        );
                                      },
                                      icon:
                                          const Icon(
                                        Icons
                                            .close_rounded,
                                        size: 18,
                                      ),
                                    )
                                  : null,
                          filled: true,
                          fillColor:
                              AdminColors.adminSurfaceMuted,
                          contentPadding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(11),
                            borderSide:
                                const BorderSide(
                              color: AppColors
                                  .adminBorder,
                            ),
                          ),
                          enabledBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(11),
                            borderSide:
                                const BorderSide(
                              color: AppColors
                                  .adminBorder,
                            ),
                          ),
                          focusedBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(11),
                            borderSide:
                                const BorderSide(
                              color: AppColors
                                  .adminPrimary,
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 10,
                    ),

                    IconButton(
                      tooltip:
                          'Refresh students',
                      onPressed:
                          widget.isLoading
                              ? null
                              : () {
                                  widget
                                      .onRefresh();
                                },
                      style:
                          IconButton
                              .styleFrom(
                        backgroundColor:
                            AdminColors.adminPrimarySoft,
                        foregroundColor:
                            AppColors
                                .adminPrimary,
                        disabledForegroundColor:
                            AppColors
                                .adminTextMuted,
                      ),
                      icon:
                          const Icon(
                        Icons
                            .refresh_rounded,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(
            height: 1,
            color: AppColors.adminBorder,
          ),

          if (widget.isLoading)
            const Padding(
              padding:
                  EdgeInsets.symmetric(
                vertical: 54,
              ),
              child: Center(
                child:
                    CircularProgressIndicator(
                  color:
                      AppColors.adminPrimary,
                ),
              ),
            )
          else if (filtered.isEmpty)
            Padding(
              padding:
                  const EdgeInsets.all(32),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration:
                          const BoxDecoration(
                        color: AdminColors.adminPrimarySoft,
                        shape:
                            BoxShape.circle,
                      ),
                      child:
                          const Icon(
                        Icons
                            .person_search_outlined,
                        color: AppColors
                            .adminPrimary,
                        size: 23,
                      ),
                    ),

                    const SizedBox(
                      height: 11,
                    ),

                    Text(
                      _query.isEmpty
                          ? 'No students found'
                          : 'No matching student',
                      style:
                          const TextStyle(
                        color: AppColors
                            .adminText,
                        fontSize: 13,
                        fontWeight:
                            FontWeight
                                .w700,
                      ),
                    ),

                    const SizedBox(
                      height: 4,
                    ),

                    Text(
                      _query.isEmpty
                          ? 'No active students are assigned to your department.'
                          : 'Try a different name, email, or username.',
                      textAlign:
                          TextAlign.center,
                      style:
                          const TextStyle(
                        color: AppColors
                            .adminTextMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            const _StudentTableHeader(),

            ...visibleRows
                .asMap()
                .entries
                .map(
              (entry) {
                final person =
                    entry.value;

                return _StudentTableRow(
                  token: widget.token,
                  person: person,
                  showDivider:
                      entry.key !=
                          visibleRows
                                  .length -
                              1,
                );
              },
            ),

            const Divider(
              height: 1,
              color:
                  AppColors.adminBorder,
            ),

            Padding(
              padding:
                  const EdgeInsets.fromLTRB(
                16,
                12,
                16,
                12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      filtered.isEmpty
                          ? 'No students'
                          : 'Showing '
                              '${startIndex + 1}–$endIndex '
                              'of ${filtered.length}',
                      style:
                          const TextStyle(
                        color: AppColors
                            .adminTextMuted,
                        fontSize: 9.5,
                      ),
                    ),
                  ),

                  _StudentDirectoryPageButton(
                    icon: Icons
                        .chevron_left_rounded,
                    enabled:
                        safePage > 0,
                    onTap: () {
                      setState(() {
                        _currentPage =
                            safePage - 1;
                      });
                    },
                  ),

                  const SizedBox(
                    width: 8,
                  ),

                  if (totalPages > 0)
                    Text(
                      '${safePage + 1} / $totalPages',
                      style:
                          const TextStyle(
                        color: AppColors
                            .adminText,
                        fontSize: 10,
                        fontWeight:
                            FontWeight
                                .w700,
                      ),
                    ),

                  const SizedBox(
                    width: 8,
                  ),

                  _StudentDirectoryPageButton(
                    icon: Icons
                        .chevron_right_rounded,
                    enabled:
                        totalPages > 0 &&
                            safePage <
                                totalPages -
                                    1,
                    onTap: () {
                      setState(() {
                        _currentPage =
                            safePage + 1;
                      });
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
class _StudentTableHeader
    extends StatelessWidget {
  const _StudentTableHeader();

  @override
  Widget build(
    BuildContext context,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 10,
      ),
      color: AdminColors.adminSurfaceMuted,
      child: const Row(
        children: [
          Expanded(
            flex: 28,
            child: Text(
              'Student',
              style: _headerStyle,
            ),
          ),
          Expanded(
            flex: 28,
            child: Text(
              'Email',
              style: _headerStyle,
            ),
          ),
          Expanded(
            flex: 20,
            child: Text(
              'Username',
              style: _headerStyle,
            ),
          ),
          Expanded(
            flex: 14,
            child: Text(
              'Status',
              style: _headerStyle,
            ),
          ),
        ],
      ),
    );
  }

  static const TextStyle
      _headerStyle =
      TextStyle(
    color: AppColors.adminTextMuted,
    fontSize: 9.5,
    fontWeight: FontWeight.w700,
  );
}

class _StudentTableRow
    extends StatelessWidget {
  final String token;
  final dynamic person;
  final bool showDivider;

  const _StudentTableRow({
    required this.token,
    required this.person,
    required this.showDivider,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    final firstName =
        person['first_name']
                ?.toString()
                .trim() ??
            '';

    final lastName =
        person['last_name']
                ?.toString()
                .trim() ??
            '';

    final username =
        person['username']
                ?.toString()
                .trim() ??
            '';

    final email =
        person['email']
                ?.toString()
                .trim() ??
            '';

    final fullName =
        '$firstName $lastName'
            .trim();

    final displayName =
        fullName.isNotEmpty
            ? fullName
            : username.isNotEmpty
                ? username
                : 'Student';

    String initials = '';

    if (firstName.isNotEmpty) {
      initials += firstName[0];
    }

    if (lastName.isNotEmpty) {
      initials += lastName[0];
    }

    if (initials.isEmpty &&
        username.isNotEmpty) {
      initials = username[0];
    }

    initials =
        initials.toUpperCase();

    return Column(
      children: [
        Padding(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          child: Row(
            children: [
              Expanded(
                flex: 28,
                child: Row(
                  children: [
                    UserProfileAvatar(
  token: token,
  userId: person['id'],
  refreshKey: person,
  size: 36,
  borderRadius: BorderRadius.circular(10),
  fallback: Container(
                      width: 36,
                      height: 36,
                      alignment:
                          Alignment.center,
                      decoration:
                          BoxDecoration(
                        color:
                            AdminColors.adminPrimarySoft,
                        borderRadius:
                            BorderRadius
                                .circular(
                          10,
                        ),
                      ),
                      child: initials
                              .isNotEmpty
                          ? Text(
                              initials,
                              style:
                                  const TextStyle(
                                color:
                                    AppColors
                                        .adminPrimary,
                                fontSize:
                                    10.5,
                                fontWeight:
                                    FontWeight
                                        .w900,
                              ),
                            )
                          : const Icon(
                              Icons
                                  .person_outline,
                              color:
                                  AppColors
                                      .adminPrimary,
                              size: 18,
                            ),
                    ),
),

                    const SizedBox(
                      width: 10,
                    ),

                    Expanded(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            const TextStyle(
                          color: AppColors
                              .adminText,
                          fontSize: 10.5,
                          fontWeight:
                              FontWeight
                                  .w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                flex: 28,
                child: Text(
                  email.isEmpty
                      ? '—'
                      : email,
                  maxLines: 1,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    color: AppColors
                        .adminTextMuted,
                    fontSize: 10,
                  ),
                ),
              ),

              Expanded(
                flex: 20,
                child: Text(
                  username.isEmpty
                      ? '—'
                      : username
                              .startsWith(
                            '@',
                          )
                          ? username
                          : '@$username',
                  maxLines: 1,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    color: AppColors
                        .adminTextMuted,
                    fontSize: 10,
                  ),
                ),
              ),

              Expanded(
                flex: 14,
                child: Align(
                  alignment:
                      Alignment.centerLeft,
                  child: Container(
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration:
                        BoxDecoration(
                      color:
                          AdminColors.adminSurfaceMuted,
                      borderRadius:
                          BorderRadius
                              .circular(
                        20,
                      ),
                    ),
                    child:
                        const Row(
                      mainAxisSize:
                          MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: AdminColors.adminPrimary,
                        ),
                        SizedBox(
                          width: 5,
                        ),
                        Text(
                          'Active',
                          style:
                              TextStyle(
                            color: AdminColors.adminPrimary,
                            fontSize: 9,
                            fontWeight:
                                FontWeight
                                    .w700,
                          ),
                        ),
                      ],
                    ),
                  ),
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
}

class _StudentDirectoryPageButton
    extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StudentDirectoryPageButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Material(
      color: enabled
          ? AdminColors.adminPrimarySoft
          : AdminColors.adminSurfaceMuted,
      borderRadius:
          BorderRadius.circular(
        9,
      ),
      child: InkWell(
        onTap: enabled
            ? onTap
            : null,
        borderRadius:
            BorderRadius.circular(
          9,
        ),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 18,
            color: enabled
                ? AppColors.adminPrimary
                : AppColors
                    .adminTextMuted,
          ),
        ),
      ),
    );
  }

  

}
