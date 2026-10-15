part of '../dept_dashboard.dart';

extension _DepartmentSubjectsActions on _DeptDashboardState {
  Widget _buildMobileSubjectManagement() {
    return RefreshIndicator(
      onRefresh:
          _loadSubjects,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _mobileDeptPageHeader(
              title:
                  'Department Subjects',
              subtitle:
                  'View subjects created by instructors in your department',
              icon: Icons
                  .menu_book_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingSubjects)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (_subjects.isEmpty)
              _mobileDeptEmptyCard(
                icon: Icons
                    .menu_book_outlined,
                title:
                    'No subjects yet',
                subtitle:
                    'Subjects created by your instructors will appear here.',
              )
            else
              ..._subjects.map(
                (subject) =>
                    _mobileDeptSubjectCard(
                  subject,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileInstructorsPage() {
    return RefreshIndicator(
      onRefresh:
          _loadInstructors,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _mobileDeptPageHeader(
              title:
                  'Instructors',
              subtitle:
                  'Instructors assigned to your department',
              icon:
                  Icons.school_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingInstructors)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (_instructors.isEmpty)
              _mobileDeptEmptyCard(
                icon:
                    Icons.school_outlined,
                title:
                    'No instructors found',
                subtitle:
                    'No active instructors are assigned to your department.',
              )
            else
              ..._instructors.map(
                (person) =>
                    _mobileDeptPersonCard(
                  person,
                  'Instructor',
                  Icons.school_outlined,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructorsPage() {
    return RefreshIndicator(
      color:
          AppColors.adminPrimary,
      onRefresh:
          _loadInstructors,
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
            _buildInstructorHero(),

            const SizedBox(
              height: 12,
            ),

            _buildInstructorStats(),

            const SizedBox(
              height: 12,
            ),

            _buildInstructorDirectory(),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructorHero() {
    return AdminPageHeading(
      title: 'Instructors',
      subtitle: 'View instructors assigned to your department.',
      actions: [
        IconButton(
          tooltip: 'Refresh instructors',
          onPressed: _isLoadingInstructors ? null : _loadInstructors,
          style: IconButton.styleFrom(
            foregroundColor: AdminColors.adminPrimary,
            disabledForegroundColor: AdminColors.adminTextMuted,
            backgroundColor: AdminColors.adminSurface,
            side: const BorderSide(color: AdminColors.adminBorder),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }

  Widget _buildInstructorStats() {
    final total =
        _instructors.length;

    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final useRow =
            constraints.maxWidth >=
                720;

        final totalCard =
            _instructorSummaryCard(
          icon:
              Icons.groups_2_outlined,
          value:
              total.toString(),
          title:
              'Total Instructors',
          subtitle:
              'Assigned to your department',
          background:
              AdminColors.adminPrimarySoft,
          iconBackground:
              AdminColors.adminPrimarySoft,
          iconColor:
              AppColors
                  .adminPrimary,
        );

        final statusCard =
            _instructorSummaryCard(
          icon:
              Icons.verified_outlined,
          value:
              total.toString(),
          title:
              'Active Faculty',
          subtitle:
              'Current instructor records',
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
              child:
                  totalCard,
            ),
            const SizedBox(
              width: 12,
            ),
            Expanded(
              child:
                  statusCard,
            ),
          ],
        );
      },
    );
  }

  Widget _instructorSummaryCard({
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
      decoration:
          BoxDecoration(
        color: background,
        borderRadius:
            BorderRadius.circular(
          15,
        ),
        border: Border.all(
          color:
              AppColors.adminBorder,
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
                  iconBackground,
              borderRadius:
                  BorderRadius.circular(
                13,
              ),
            ),
            child: Icon(
              icon,
              color:
                  iconColor,
              size: 22,
            ),
          ),
          const SizedBox(
            width: 13,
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
                  value,
                  style:
                      const TextStyle(
                    color:
                        AppColors
                            .adminText,
                    fontSize: 23,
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
                  title,
                  style:
                      const TextStyle(
                    color:
                        AppColors
                            .adminText,
                    fontSize: 11.5,
                    fontWeight:
                        FontWeight
                            .w700,
                  ),
                ),
                const SizedBox(
                  height: 2,
                ),
                Text(
                  subtitle,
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

  Widget _buildInstructorDirectory() {
    return _DeptInstructorDirectory(
      token: widget.token,
      instructors:
          _instructors,
      isLoading:
          _isLoadingInstructors,
      onRefresh:
          _loadInstructors,
    );
  }

  Widget _buildSubjectManagement() {
    return Padding(
      padding:
          const EdgeInsets.all(
        32,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
        children: [
          const Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                'Department Subjects',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      AppColors.textDark,
                ),
              ),
              SizedBox(
                height: 4,
              ),
              Text(
                'View subjects created by instructors in your department.',
                style: TextStyle(
                  fontSize: 13,
                  color:
                      AppColors.textGray,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 24,
          ),

          Expanded(
            child:
                _isLoadingSubjects
                    ? const Center(
                        child:
                            CircularProgressIndicator(
                          color: AppColors
                              .primaryStart,
                        ),
                      )
                    : _subjects
                            .isEmpty
                        ? _emptyList(
                            Icons
                                .menu_book_outlined,
                            'No subjects yet',
                            'Subjects created by your instructors will appear here.',
                          )
                        : ListView
                            .builder(
                            itemCount:
                                _subjects
                                    .length,
                            itemBuilder:
                                (
                              context,
                              index,
                            ) {
                              return _subjectCard(
                                _subjects[
                                    index],
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}


class _DeptInstructorDirectory
    extends StatefulWidget {
  final String token;
  final List<dynamic> instructors;
  final bool isLoading;
  final Future<void> Function()
      onRefresh;

  const _DeptInstructorDirectory({
    required this.token,
    required this.instructors,
    required this.isLoading,
    required this.onRefresh,
  });

  @override
  State<_DeptInstructorDirectory>
      createState() =>
          _DeptInstructorDirectoryState();
}

class _DeptInstructorDirectoryState
    extends State<_DeptInstructorDirectory> {
  final TextEditingController
      _searchController =
      TextEditingController();

  String _query = '';
  int _currentPage = 0;

  static const int _rowsPerPage =
      8;

  @override
  void didUpdateWidget(
    covariant _DeptInstructorDirectory
        oldWidget,
  ) {
    super.didUpdateWidget(
      oldWidget,
    );

    final totalPages =
        _pageCount(
      _filteredInstructors,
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
      get _filteredInstructors {
    final query =
        _query.trim().toLowerCase();

    if (query.isEmpty) {
      return widget.instructors;
    }

    return widget.instructors.where(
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
        _filteredInstructors;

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
      width:
          double.infinity,
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color:
              AppColors.adminBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets
                    .fromLTRB(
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
                                .circular(
                          10,
                        ),
                      ),
                      child:
                          const Icon(
                        Icons
                            .badge_outlined,
                        color:
                            AppColors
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
                            'Instructor Directory',
                            style:
                                TextStyle(
                              color:
                                  AppColors
                                      .adminText,
                              fontSize:
                                  15,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                          SizedBox(
                            height: 2,
                          ),
                          Text(
                            'Faculty members currently assigned to your department',
                            style:
                                TextStyle(
                              color:
                                  AppColors
                                      .adminTextMuted,
                              fontSize:
                                  9.5,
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
                                .circular(
                          20,
                        ),
                      ),
                      child: Text(
                        '${widget.instructors.length} '
                        '${widget.instructors.length == 1 ? 'Instructor' : 'Instructors'}',
                        style:
                            const TextStyle(
                          color:
                              AppColors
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
                      child:
                          TextField(
                        controller:
                            _searchController,
                        onChanged: (
                          value,
                        ) {
                          setState(() {
                            _query =
                                value;
                            _currentPage =
                                0;
                          });
                        },
                        decoration:
                            InputDecoration(
                          hintText:
                              'Search instructor by name, email, or username...',
                          hintStyle:
                              const TextStyle(
                            color:
                                AppColors
                                    .adminTextMuted,
                            fontSize: 10.5,
                          ),
                          prefixIcon:
                              const Icon(
                            Icons
                                .search_rounded,
                            size: 19,
                            color:
                                AppColors
                                    .adminTextMuted,
                          ),
                          suffixIcon:
                              _query
                                      .isNotEmpty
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
                                        size:
                                            18,
                                      ),
                                    )
                                  : null,
                          filled: true,
                          fillColor:
                              AdminColors.adminSurfaceMuted,
                          contentPadding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal:
                                12,
                            vertical:
                                12,
                          ),
                          border:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              11,
                            ),
                            borderSide:
                                const BorderSide(
                              color:
                                  AppColors
                                      .adminBorder,
                            ),
                          ),
                          enabledBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              11,
                            ),
                            borderSide:
                                const BorderSide(
                              color:
                                  AppColors
                                      .adminBorder,
                            ),
                          ),
                          focusedBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              11,
                            ),
                            borderSide:
                                const BorderSide(
                              color:
                                  AppColors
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
                          'Refresh instructors',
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
            color:
                AppColors.adminBorder,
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
                      AppColors
                          .adminPrimary,
                ),
              ),
            )
          else if (filtered.isEmpty)
            Padding(
              padding:
                  const EdgeInsets.all(
                32,
              ),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration:
                          const BoxDecoration(
                        color:
                            AdminColors.adminPrimarySoft,
                        shape:
                            BoxShape.circle,
                      ),
                      child:
                          const Icon(
                        Icons
                            .person_search_outlined,
                        color:
                            AppColors
                                .adminPrimary,
                        size: 23,
                      ),
                    ),
                    const SizedBox(
                      height: 11,
                    ),
                    Text(
                      _query.isEmpty
                          ? 'No instructors found'
                          : 'No matching instructor',
                      style:
                          const TextStyle(
                        color:
                            AppColors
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
                          ? 'No active instructors are assigned to your department.'
                          : 'Try a different name, email, or username.',
                      textAlign:
                          TextAlign.center,
                      style:
                          const TextStyle(
                        color:
                            AppColors
                                .adminTextMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            const _InstructorTableHeader(),

            ...visibleRows
                .asMap()
                .entries
                .map(
              (
                entry,
              ) {
                final person =
                    entry.value;

                return _InstructorTableRow(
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
                  const EdgeInsets
                      .fromLTRB(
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
                          ? 'No instructors'
                          : 'Showing '
                              '${startIndex + 1}–$endIndex '
                              'of ${filtered.length}',
                      style:
                          const TextStyle(
                        color:
                            AppColors
                                .adminTextMuted,
                        fontSize: 9.5,
                      ),
                    ),
                  ),

                  _DirectoryPageButton(
                    icon:
                        Icons
                            .chevron_left_rounded,
                    enabled:
                        safePage > 0,
                    onTap: () {
                      setState(() {
                        _currentPage =
                            safePage -
                                1;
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
                        color:
                            AppColors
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

                  _DirectoryPageButton(
                    icon:
                        Icons
                            .chevron_right_rounded,
                    enabled:
                        totalPages >
                                0 &&
                            safePage <
                                totalPages -
                                    1,
                    onTap: () {
                      setState(() {
                        _currentPage =
                            safePage +
                                1;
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

class _InstructorTableHeader
    extends StatelessWidget {
  const _InstructorTableHeader();

  @override
  Widget build(
    BuildContext context,
  ) {
    return Container(
      padding:
          const EdgeInsets
              .symmetric(
        horizontal: 16,
        vertical: 10,
      ),
      color:
          AdminColors.adminSurfaceMuted,
      child: const Row(
        children: [
          Expanded(
            flex: 28,
            child: Text(
              'Instructor',
              style:
                  _headerStyle,
            ),
          ),
          Expanded(
            flex: 28,
            child: Text(
              'Email',
              style:
                  _headerStyle,
            ),
          ),
          Expanded(
            flex: 20,
            child: Text(
              'Username',
              style:
                  _headerStyle,
            ),
          ),
          Expanded(
            flex: 14,
            child: Text(
              'Status',
              style:
                  _headerStyle,
            ),
          ),
        ],
      ),
    );
  }

  static const TextStyle
      _headerStyle =
      TextStyle(
    color:
        AppColors.adminTextMuted,
    fontSize: 9.5,
    fontWeight:
        FontWeight.w700,
  );
}

class _InstructorTableRow
    extends StatelessWidget {
  final String token;
  final dynamic person;
  final bool showDivider;

  const _InstructorTableRow({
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
                : 'Instructor';

    String initials = '';

    if (firstName.isNotEmpty) {
      initials +=
          firstName[0];
    }

    if (lastName.isNotEmpty) {
      initials +=
          lastName[0];
    }

    if (initials.isEmpty &&
        username.isNotEmpty) {
      initials =
          username[0];
    }

    initials =
        initials.toUpperCase();

    return Column(
      children: [
        Padding(
          padding:
              const EdgeInsets
                  .symmetric(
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
                      child:
                          initials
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
                                      .school_outlined,
                                  color:
                                      AppColors
                                          .adminPrimary,
                                  size:
                                      18,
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
                          color:
                              AppColors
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
                    color:
                        AppColors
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
                    color:
                        AppColors
                            .adminTextMuted,
                    fontSize: 10,
                  ),
                ),
              ),

              Expanded(
                flex: 14,
                child: Align(
                  alignment:
                      Alignment
                          .centerLeft,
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
                          color:
                              AdminColors.adminPrimary,
                        ),
                        SizedBox(
                          width: 5,
                        ),
                        Text(
                          'Active',
                          style:
                              TextStyle(
                            color:
                                AdminColors.adminPrimary,
                            fontSize:
                                9,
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

class _DirectoryPageButton
    extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _DirectoryPageButton({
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
        onTap:
            enabled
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
                ? AppColors
                    .adminPrimary
                : AppColors
                    .adminTextMuted,
          ),
        ),
      ),
    );
  }
}
