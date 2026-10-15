part of '../dept_dashboard.dart';

class _DeptDashboardState
    extends State<DeptDashboard> {
  String _selectedMenu =
      'Dashboard';

  List<dynamic> _instructors = [];
  List<dynamic> _students = [];
  List<dynamic> _subjects = [];
  List<dynamic> _programStanines = [];

  bool _isLoadingProgramStanines = false;

  bool _isLoadingInstructors =
      false;

  bool _isLoadingStudents =
      false;

  bool _isLoadingSubjects =
      false;

  final TextEditingController _departmentUsernameController =
      TextEditingController();
  final TextEditingController _departmentEmailController =
      TextEditingController();
  final TextEditingController _departmentCurrentPasswordController =
      TextEditingController();
  final TextEditingController _departmentNewPasswordController =
      TextEditingController();
  final TextEditingController _departmentConfirmPasswordController =
      TextEditingController();

  Map<String, dynamic>? _departmentProfile;
  bool _isLoadingDepartmentProfile = true;
  bool _isEditingDepartmentProfile = false;
  bool _isSavingDepartmentProfile = false;
  bool _isSavingDepartmentPassword = false;
  bool _showDepartmentPasswords = false;

  DateTime _dashboardCalendarMonth =
      DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  
  @override
  void initState() {
    super.initState();

    _loadDashboardData();
    _loadDepartmentProfile();
  }

  @override
  void dispose() {
    _departmentUsernameController.dispose();
    _departmentEmailController.dispose();
    _departmentCurrentPasswordController.dispose();
    _departmentNewPasswordController.dispose();
    _departmentConfirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadDepartmentProfile() async {
    try {
      final profile = await AuthService.getProfile(widget.token);

      if (!mounted) return;

      setState(() {
        _departmentProfile = profile;
        _departmentUsernameController.text =
            profile['username']?.toString() ?? widget.username;
        _departmentEmailController.text =
            profile['email']?.toString() ?? '';
      });
    } catch (_) {
      if (!mounted) return;

      _departmentUsernameController.text = widget.username;
      _departmentEmailController.text = '';
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingDepartmentProfile = false;
        });
      }
    }
  }

  Future<void> _saveDepartmentProfile() async {
    final username = _departmentUsernameController.text.trim();
    final email = _departmentEmailController.text.trim();

    if (username.isEmpty) {
      _showDepartmentMessage('Username is required.', true);
      return;
    }

    if (email.isEmpty) {
      _showDepartmentMessage('Email is required.', true);
      return;
    }

    setState(() {
      _isSavingDepartmentProfile = true;
    });

    try {
      final updatedProfile = await AuthService.updateProfile(
        widget.token,
        username,
        email,
      );

      if (!mounted) return;

      setState(() {
        _departmentProfile = updatedProfile;
        _departmentUsernameController.text =
            updatedProfile['username']?.toString() ?? username;
        _departmentEmailController.text =
            updatedProfile['email']?.toString() ?? email;
        _isEditingDepartmentProfile = false;
      });

      _showDepartmentMessage('Profile updated successfully.', false);
    } catch (e) {
      _showDepartmentMessage(
        e.toString().replaceFirst('Exception: ', ''),
        true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingDepartmentProfile = false;
        });
      }
    }
  }

  void _cancelDepartmentProfileEdit() {
    setState(() {
      _departmentUsernameController.text =
          _departmentProfile?['username']?.toString() ?? widget.username;
      _departmentEmailController.text =
          _departmentProfile?['email']?.toString() ?? '';
      _isEditingDepartmentProfile = false;
    });
  }

  Future<void> _changeDepartmentPassword() async {
    final currentPassword =
        _departmentCurrentPasswordController.text.trim();
    final newPassword = _departmentNewPasswordController.text.trim();
    final confirmPassword =
        _departmentConfirmPasswordController.text.trim();

    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      _showDepartmentMessage('Please complete all password fields.', true);
      return;
    }

    if (newPassword.length < 8) {
      _showDepartmentMessage(
        'New password must be at least 8 characters.',
        true,
      );
      return;
    }

    if (newPassword != confirmPassword) {
      _showDepartmentMessage('New passwords do not match.', true);
      return;
    }

    setState(() {
      _isSavingDepartmentPassword = true;
    });

    try {
      await AuthService.changePassword(
        widget.token,
        currentPassword,
        newPassword,
      );

      if (!mounted) return;

      _departmentCurrentPasswordController.clear();
      _departmentNewPasswordController.clear();
      _departmentConfirmPasswordController.clear();

      _showDepartmentMessage(
        'Password changed. Please sign in again.',
        false,
      );

      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      _showDepartmentMessage(
        e.toString().replaceFirst('Exception: ', ''),
        true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingDepartmentPassword = false;
        });
      }
    }
  }

  void _showDepartmentMessage(String message, bool isError) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? AdminColors.adminDanger
            : AdminColors.adminSuccess,
      ),
    );
  }

  Future<void>
      _loadDashboardData() async {
    await Future.wait([
      _loadSubjects(),
      _loadInstructors(),
      _loadStudents(),
      this._loadProgramStanines(),
    ]);
  }

  

  Future<void>
      _loadSubjects() async {
    if (mounted) {
      setState(() {
        _isLoadingSubjects =
            true;
      });
    }

    try {
      final data =
          await AuthService
              .getSubjects(
        widget.token,
      );

      if (!mounted) return;

      setState(() {
        _subjects = data;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to load subjects.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingSubjects =
              false;
        });
      }
    }
  }

  

  Future<void>
      _loadInstructors() async {
    if (mounted) {
      setState(() {
        _isLoadingInstructors =
            true;
      });
    }

    try {
      final data =
          await AuthService
              .getInstructors(
        widget.token,
      );

      if (!mounted) return;

      setState(() {
        _instructors = data;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to load instructors.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingInstructors =
              false;
        });
      }
    }
  }

  

  Future<void>
      _loadStudents() async {
    if (mounted) {
      setState(() {
        _isLoadingStudents =
            true;
      });
    }

    try {
      final data =
          await AuthService
              .getStudents(
        widget.token,
      );

      if (!mounted) return;

      setState(() {
        _students = data;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to load students.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStudents =
              false;
        });
      }
    }
  }

  

  @override
  Widget build(
    BuildContext context,
  ) {
    final isMobile =
        MediaQuery.sizeOf(context).width < 700;

    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor:
          AppColors.adminBackground,
      body: Row(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,
        children: [
          _buildSidebar(),

          Expanded(
            child: AnimatedSwitcher(
              duration:
                  const Duration(
                milliseconds: 220,
              ),
              layoutBuilder: (
                currentChild,
                previousChildren,
              ) {
                return Stack(
                  fit: StackFit.expand,
                  alignment:
                      Alignment.topLeft,
                  children: [
                    ...previousChildren,
                    if (currentChild !=
                        null)
                      currentChild,
                  ],
                );
              },
              transitionBuilder: (
                child,
                animation,
              ) {
                return FadeTransition(
                  opacity:
                      animation,
                  child: child,
                );
              },
              child: KeyedSubtree(
                key: ValueKey(
                  _selectedMenu,
                ),
                child:
                    _buildContent(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileComingSoon({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return SingleChildScrollView(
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
            title: title,
            subtitle: subtitle,
            icon: icon,
          ),
          const SizedBox(
            height: 22,
          ),
          _mobileDeptEmptyCard(
            icon: icon,
            title:
                'Coming Soon',
            subtitle:
                'This module will be available later.',
          ),
        ],
      ),
    );
  }







  Widget _mobileDeptPageHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return MobilePortalHeader(title: title, subtitle: subtitle, eyebrow: 'EVALSMART');
  }

  Widget _mobileDeptStatCard({
    required String title,
    required String value,
    required IconData icon,
    bool horizontal = false,
  }) {
    return MobileMetricCard(title: title, value: value, icon: icon);
  }

  Widget _mobileDeptAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    return MobileActionCard(icon: icon, title: title, subtitle: subtitle, onTap: onTap, destructive: destructive);
  }

  Widget _mobileDeptPersonCard(
    dynamic person,
    String roleLabel,
    IconData icon,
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
                ?.toString() ??
            '';

    final email =
        person['email']
                ?.toString() ??
            '';

    final fullName =
        '$firstName $lastName'
            .trim();

    final displayName =
        fullName.isNotEmpty
            ? fullName
            : username;

    return Container(
      width:
          double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(
        16,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color: AdminColors.adminBorder,
        ),
      ),
      child: Row(
        children: [
          UserProfileAvatar(
  token: widget.token,
  userId: person['id'],
  refreshKey: person,
  size: 44,
  
  fallback: CircleAvatar(
            radius: 22,
            backgroundColor:
                AppColors
                    .primaryStart
                    .withValues(
              alpha: 0.10,
            ),
            child: Icon(
              icon,
              color: AppColors
                  .primaryStart,
              size: 21,
            ),
          ),
),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 14,
                    fontWeight:
                        FontWeight.w700,
                    color: AppColors
                        .textDark,
                  ),
                ),
                if (email
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    email,
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style:
                        const TextStyle(
                      fontSize: 11,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],
                if (username
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 3,
                  ),
                  Text(
                    '@$username',
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style:
                        const TextStyle(
                      fontSize: 10,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],
              ],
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
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius.circular(
                20,
              ),
            ),
            child: Text(
              roleLabel,
              style:
                  const TextStyle(
                fontSize: 10,
                fontWeight:
                    FontWeight.w600,
                color: AppColors
                    .primaryStart,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileDeptSubjectCard(
    dynamic subject,
  ) {
    final code =
        subject['code']
                ?.toString() ??
            '-';

    final name =
        subject['name']
                ?.toString() ??
            '-';

    final instructor =
        subject[
                        'instructor_name']
                    ?.toString()
                    .trim()
                    .isNotEmpty ==
                true
            ? subject[
                    'instructor_name']
                .toString()
            : subject[
                        'instructor_username']
                    ?.toString() ??
                'Not assigned';

    final schedule =
        subject['schedule']
                ?.toString()
                .trim() ??
            '';

    final invitationCode =
        subject[
                    'invitation_code']
                ?.toString() ??
            '';

    return Container(
      width:
          double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(
        16,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          16,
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
            width: 44,
            height: 44,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius.circular(
                12,
              ),
            ),
            child:
                const Icon(
              Icons
                  .menu_book_outlined,
              color: AppColors
                  .primaryStart,
              size: 21,
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  code,
                  style:
                      const TextStyle(
                    fontSize: 11,
                    fontWeight:
                        FontWeight.w700,
                    color: AppColors
                        .primaryStart,
                  ),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  name,
                  maxLines: 2,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight.w700,
                    color: AppColors
                        .textDark,
                  ),
                ),
                const SizedBox(
                  height: 9,
                ),
                _mobileDeptMeta(
                  Icons
                      .school_outlined,
                  'Instructor: $instructor',
                ),
                if (schedule
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 5,
                  ),
                  _mobileDeptMeta(
                    Icons
                        .schedule_outlined,
                    schedule,
                  ),
                ],
                if (invitationCode
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 5,
                  ),
                  _mobileDeptMeta(
                    Icons.key_outlined,
                    'Code: $invitationCode',
                    emphasize: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileDeptMeta(
    IconData icon,
    String text, {
    bool emphasize = false,
  }) {
    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: emphasize
              ? AdminColors.adminPrimary
              : AppColors.textGray,
        ),
        const SizedBox(
          width: 5,
        ),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow:
                TextOverflow.ellipsis,
            style: TextStyle(
              color: emphasize
                  ? AdminColors.adminPrimary
                  : AppColors.textGray,
              fontSize: 11,
              fontWeight: emphasize
                  ? FontWeight.w600
                  : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _mobileDeptEmptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return MobileEmptyCard(icon: icon, title: title, subtitle: subtitle);
  }

  




  



  Widget _sidebarItem(
    IconData icon,
    String label,
  ) {
    final isSelected =
        _selectedMenu == label;

    return Padding(
      padding:
          const EdgeInsets.only(
        left: 6,
        bottom: 4,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            setState(() {
              _selectedMenu =
                  label;
            });

            if (label ==
                'Dashboard') {
              await _loadDashboardData();
            }

            if (label ==
                'Instructors') {
              await _loadInstructors();
            }

            if (label ==
                'Students') {
              await _loadStudents();
            }

            if (label ==
                'Admission Stanine') {
              await this
                  ._loadProgramStanines();
            }
          },
          borderRadius:
              const BorderRadius.only(
            topLeft:
                Radius.circular(24),
            bottomLeft:
                Radius.circular(24),
          ),
          child: SizedBox(
            height: 44,
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<
                    double>(
                  tween:
                      Tween<double>(
                    end: isSelected
                        ? 1.0
                        : 0.0,
                  ),
                  duration:
                      const Duration(
                    milliseconds: 280,
                  ),
                  curve:
                      Curves.easeOutCubic,
                  builder: (
                    context,
                    value,
                    child,
                  ) {
                    return Align(
                      alignment:
                          Alignment
                              .centerRight,
                      child:
                          FractionallySizedBox(
                        widthFactor:
                            value,
                        heightFactor: 1,
                        alignment:
                            Alignment
                                .centerRight,
                        child: child,
                      ),
                    );
                  },
                  child:
                      const DecoratedBox(
                    decoration:
                        BoxDecoration(
                      color: AdminColors.adminBackground,
                      borderRadius:
                          BorderRadius.only(
                        topLeft:
                            Radius.circular(
                          24,
                        ),
                        bottomLeft:
                            Radius.circular(
                          24,
                        ),
                      ),
                    ),
                  ),
                ),

                Positioned(
                  right: -1,
                  top: -12,
                  child:
                      IgnorePointer(
                    child:
                        AnimatedOpacity(
                      duration:
                          const Duration(
                        milliseconds: 180,
                      ),
                      opacity:
                          isSelected
                              ? 1
                              : 0,
                      child:
                          const CustomPaint(
                        size: Size(
                          12,
                          12,
                        ),
                        painter:
                            _DeptSidebarConcaveCornerPainter(
                          isTop: true,
                        ),
                      ),
                    ),
                  ),
                ),

                Positioned(
                  right: -1,
                  bottom: -12,
                  child:
                      IgnorePointer(
                    child:
                        AnimatedOpacity(
                      duration:
                          const Duration(
                        milliseconds: 180,
                      ),
                      opacity:
                          isSelected
                              ? 1
                              : 0,
                      child:
                          const CustomPaint(
                        size: Size(
                          12,
                          12,
                        ),
                        painter:
                            _DeptSidebarConcaveCornerPainter(
                          isTop: false,
                        ),
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 15,
                  ),
                  child: Row(
                    children: [
                      TweenAnimationBuilder<
                          Color?>(
                        tween:
                            ColorTween(
                          end: isSelected
                              ? AdminColors.adminPrimary
                              : AdminColors.adminText.withValues(alpha: 0.88),
                        ),
                        duration:
                            const Duration(
                          milliseconds: 220,
                        ),
                        builder: (
                          context,
                          color,
                          _,
                        ) {
                          return Icon(
                            icon,
                            size: 19,
                            color: color,
                          );
                        },
                      ),

                      const SizedBox(
                        width: 11,
                      ),

                      Expanded(
                        child:
                            AnimatedDefaultTextStyle(
                          duration:
                              const Duration(
                            milliseconds: 220,
                          ),
                          curve:
                              Curves.easeOut,
                          style:
                              TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                isSelected
                                    ? FontWeight
                                        .w800
                                    : FontWeight
                                        .w600,
                            color:
                                isSelected
                                    ? AdminColors.adminPrimary
                                    : AdminColors.adminText.withValues(alpha: 0.88),
                          ),
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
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

  Widget _statBox(
    String label,
    String value,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.all(
          18,
        ),
        decoration:
            BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color:
                AdminColors.adminBorder,
          ),
          borderRadius:
              BorderRadius.circular(
            8,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration:
                  BoxDecoration(
                color: AppColors
                    .primaryStart
                    .withValues(
                  alpha: 0.08,
                ),
                borderRadius:
                    BorderRadius
                        .circular(
                  8,
                ),
              ),
              child: Icon(
                icon,
                color: AppColors
                    .primaryStart,
                size: 21,
              ),
            ),

            const SizedBox(
              width: 14,
            ),

            Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  value,
                  style:
                      const TextStyle(
                    fontSize: 22,
                    fontWeight:
                        FontWeight
                            .bold,
                    color: AppColors
                        .textDark,
                  ),
                ),

                Text(
                  label,
                  style:
                      const TextStyle(
                    fontSize: 12,
                    color: AppColors
                        .textGray,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _functionRow(
    IconData icon,
    String title,
    String subtitle,
    String targetMenu,
  ) {
    return InkWell(
      onTap: () async {
        setState(() {
          _selectedMenu =
              targetMenu;
        });

        if (
            targetMenu ==
            'Instructors') {
          await _loadInstructors();
        }

        if (
            targetMenu ==
            'Students') {
          await _loadStudents();
        }

      },
      child: Container(
        margin:
            const EdgeInsets.only(
          bottom: 10,
        ),
        padding:
            const EdgeInsets
                .symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        decoration:
            BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color:
                AdminColors.adminBorder,
          ),
          borderRadius:
              BorderRadius.circular(
            8,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppColors
                  .primaryStart,
              size: 20,
            ),

            const SizedBox(
              width: 14,
            ),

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
                      fontSize: 13,
                      fontWeight:
                          FontWeight
                              .w600,
                      color: AppColors
                          .textDark,
                    ),
                  ),

                  const SizedBox(
                    height: 2,
                  ),

                  Text(
                    subtitle,
                    style:
                        const TextStyle(
                      fontSize: 11,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right,
              color:
                  AppColors.textGray,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  




  




  Widget _personCard(
    dynamic person,
    String roleLabel,
    IconData icon,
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
                ?.toString() ??
            '';

    final email =
        person['email']
                ?.toString() ??
            '';

    final fullName =
        '$firstName $lastName'
            .trim();

    final displayName =
        fullName.isNotEmpty
            ? fullName
            : username;

    return Container(
      width:
          double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(
        18,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color:
              AdminColors.adminBorder,
        ),
        borderRadius:
            BorderRadius.circular(
          8,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor:
                AppColors
                    .primaryStart
                    .withValues(
              alpha: 0.10,
            ),
            child: Icon(
              icon,
              color: AppColors
                  .primaryStart,
            ),
          ),

          const SizedBox(
            width: 14,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  displayName,
                  style:
                      const TextStyle(
                    fontSize: 14,
                    fontWeight:
                        FontWeight
                            .w600,
                    color: AppColors
                        .textDark,
                  ),
                ),

                const SizedBox(
                  height: 3,
                ),

                Text(
                  email,
                  style:
                      const TextStyle(
                    fontSize: 12,
                    color: AppColors
                        .textGray,
                  ),
                ),

                if (username
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 3,
                  ),

                  Text(
                    '@$username',
                    style:
                        const TextStyle(
                      fontSize: 11,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],
              ],
            ),
          ),

          Container(
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius
                      .circular(
                20,
              ),
            ),
            child: Text(
              roleLabel,
              style:
                  const TextStyle(
                fontSize: 11,
                fontWeight:
                    FontWeight.w600,
                color: AppColors
                    .primaryStart,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyList(
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        40,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color:
              AdminColors.adminBorder,
        ),
        borderRadius:
            BorderRadius.circular(
          8,
        ),
      ),
      child: Column(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 48,
            color:
                AppColors.textGray,
          ),

          const SizedBox(
            height: 12,
          ),

          Text(
            title,
            style:
                const TextStyle(
              fontSize: 16,
              fontWeight:
                  FontWeight.w600,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 6,
          ),

          Text(
            subtitle,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              fontSize: 12,
              color:
                  AppColors.textGray,
            ),
          ),
        ],
      ),
    );
  }

  




  

  Future<void>
      _showAddSubjectDialog() async {
    await _loadInstructors();

    if (!mounted) return;

    final codeController =
        TextEditingController();

    final nameController =
        TextEditingController();

    final scheduleController =
        TextEditingController();

    int? selectedInstructorId;

    await showDialog(
      context: context,
      builder: (
        dialogContext,
      ) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              backgroundColor:
                  Colors.white,
              title:
                  const Text(
                'Add Subject',
              ),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    TextField(
                      controller:
                          codeController,
                      decoration:
                          const InputDecoration(
                        labelText:
                            'Subject Code',
                        hintText:
                            'e.g. IT101',
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    TextField(
                      controller:
                          nameController,
                      decoration:
                          const InputDecoration(
                        labelText:
                            'Subject Name',
                        hintText:
                            'e.g. Web Development',
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    DropdownButtonFormField<
                        int>(
                      value:
                          selectedInstructorId,
                      isExpanded:
                          true,
                      decoration:
                          const InputDecoration(
                        labelText:
                            'Instructor',
                      ),
                      hint: Text(
                        _instructors
                                .isEmpty
                            ? 'No instructors in your department'
                            : 'Select instructor',
                        overflow:
                            TextOverflow
                                .ellipsis,
                      ),
                      items:
                          _instructors
                              .map(
                        (
                          instructor,
                        ) {
                          final firstName =
                              instructor[
                                          'first_name']
                                      ?.toString() ??
                                  '';

                          final lastName =
                              instructor[
                                          'last_name']
                                      ?.toString() ??
                                  '';

                          final username =
                              instructor[
                                          'username']
                                      ?.toString() ??
                                  '';

                          final fullName =
                              '$firstName $lastName'
                                  .trim();

                          return DropdownMenuItem<
                              int>(
                            value:
                                instructor[
                                    'id'],
                            child: Text(
                              fullName
                                      .isEmpty
                                  ? username
                                  : fullName,
                              overflow:
                                  TextOverflow
                                      .ellipsis,
                            ),
                          );
                        },
                      ).toList(),
                      onChanged: (
                        value,
                      ) {
                        setDialogState(
                          () {
                            selectedInstructorId =
                                value;
                          },
                        );
                      },
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    TextField(
                      controller:
                          scheduleController,
                      decoration:
                          const InputDecoration(
                        labelText:
                            'Schedule',
                        hintText:
                            'e.g. Mon/Wed 10:00 AM',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child:
                      const Text(
                    'Cancel',
                  ),
                ),

                ElevatedButton(
                  onPressed:
                      () async {
                    final code =
                        codeController
                            .text
                            .trim();

                    final name =
                        nameController
                            .text
                            .trim();

                    final schedule =
                        scheduleController
                            .text
                            .trim();

                    if (
                        code.isEmpty ||
                        name.isEmpty ||
                        selectedInstructorId ==
                            null) {
                      if (!dialogContext.mounted) {
                        return;
                      }

                      ScaffoldMessenger
                              .of(
                        dialogContext,
                      ).showSnackBar(
                        const SnackBar(
                          content:
                              Text(
                            'Please complete all required fields.',
                          ),
                        ),
                      );

                      return;
                    }

                    try {
                      await AuthService
                          .createSubject(
                        widget.token,
                        code: code,
                        name: name,
                        instructorId:
                            selectedInstructorId!,
                        schedule:
                            schedule,
                      );

                      if (!mounted) {
                        return;
                      }

                      
                      await _loadSubjects();

                      if (!mounted ||
                          !dialogContext.mounted) {
                        return;
                      }

                      Navigator.of(
                        dialogContext,
                      ).pop();

                      
                      await Future<void>.delayed(
                        Duration.zero,
                      );

                      if (!mounted) {
                        return;
                      }

                      ScaffoldMessenger
                              .of(
                        this.context,
                      ).showSnackBar(
                        const SnackBar(
                          content:
                              Text(
                            'Subject created successfully.',
                          ),
                          backgroundColor:
                              Colors
                                  .green,
                        ),
                      );
                    } catch (e) {
                      if (!mounted) {
                        return;
                      }

                      ScaffoldMessenger
                              .of(
                        this.context,
                      ).showSnackBar(
                        SnackBar(
                          content:
                              Text(
                            e
                                .toString()
                                .replaceFirst(
                                  'Exception: ',
                                  '',
                                ),
                          ),
                        ),
                      );
                    }
                  },
                  child:
                      const Text(
                    'Create Subject',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    codeController.dispose();
    nameController.dispose();
    scheduleController.dispose();
  }

  
  Widget _subjectCard(
    dynamic subject,
  ) {
    final code =
        subject['code']
                ?.toString() ??
            '-';

    final name =
        subject['name']
                ?.toString() ??
            '-';

    final instructor =
        subject[
                    'instructor_name']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? subject[
                'instructor_name']
            .toString()
        : subject[
                    'instructor_username']
                ?.toString() ??
            'Not assigned';

    final schedule =
        subject['schedule']
                ?.toString()
                .trim() ??
            '';

    final invitationCode =
        subject[
                    'invitation_code']
                ?.toString() ??
            '';

    return Container(
      width:
          double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(
        18,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color:
              AdminColors.adminBorder,
        ),
        borderRadius:
            BorderRadius.circular(
          8,
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(
              color: AppColors
                  .primaryStart
                  .withValues(
                alpha: 0.08,
              ),
              borderRadius:
                  BorderRadius
                      .circular(
                8,
              ),
            ),
            child:
                const Icon(
              Icons
                  .menu_book_outlined,
              color: AppColors
                  .primaryStart,
              size: 21,
            ),
          ),

          const SizedBox(
            width: 16,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  code,
                  style:
                      const TextStyle(
                    fontSize: 12,
                    fontWeight:
                        FontWeight
                            .w600,
                    color: AppColors
                        .primaryStart,
                  ),
                ),

                const SizedBox(
                  height: 4,
                ),

                Text(
                  name,
                  style:
                      const TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight
                            .bold,
                    color: AppColors
                        .textDark,
                  ),
                ),

                const SizedBox(
                  height: 12,
                ),

                Text(
                  'Instructor: '
                  '$instructor',
                  style:
                      const TextStyle(
                    fontSize: 12,
                    color: AppColors
                        .textGray,
                  ),
                ),

                if (
                    schedule
                        .isNotEmpty) ...[
                  const SizedBox(
                    height: 6,
                  ),

                  Text(
                    'Schedule: '
                    '$schedule',
                    style:
                        const TextStyle(
                      fontSize: 12,
                      color: AppColors
                          .textGray,
                    ),
                  ),
                ],

                if (
                    invitationCode
                        .isNotEmpty) ...[
                  const SizedBox(
                    height: 6,
                  ),

                  Text(
                    'Invitation Code: '
                    '$invitationCode',
                    style:
                        const TextStyle(
                      fontSize: 12,
                      fontWeight:
                          FontWeight
                              .w600,
                      color: AppColors
                          .primaryStart,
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

  

  Widget _buildComingSoon(
    String title,
    String subtitle,
    IconData icon,
  ) {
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
          Text(
            title,
            style:
                const TextStyle(
              fontSize: 22,
              fontWeight:
                  FontWeight.bold,
              color:
                  AppColors.textDark,
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          Text(
            subtitle,
            style:
                const TextStyle(
              fontSize: 13,
              color:
                  AppColors.textGray,
            ),
          ),

          const SizedBox(
            height: 30,
          ),

          _emptyList(
            icon,
            'Coming Soon',
            'This module will be available later.',
          ),
        ],
      ),
    );
  }

  
  Future<void>
      _confirmLogout() async {
    final shouldLogout =
        await showDialog<bool>(
      context: context,
      builder: (
        dialogContext,
      ) {
        return AlertDialog(
          backgroundColor:
              Colors.white,
          title:
              const Text(
            'Logout',
          ),
          content:
              const Text(
            'Are you sure you want to log out?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child:
                  const Text(
                'Cancel',
              ),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    AppColors
                        .error,
                foregroundColor:
                    Colors.white,
              ),
              child:
                  const Text(
                'Logout',
              ),
            ),
          ],
        );
      },
    );

    if (
        shouldLogout ==
            true &&
        mounted) {
      Navigator
          .pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const LoginScreen(),
        ),
        (
          route,
        ) =>
            false,
      );
    }
  }
}

class _DeptSidebarConcaveCornerPainter
    extends CustomPainter {
  final bool isTop;

  const _DeptSidebarConcaveCornerPainter({
    required this.isTop,
  });

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final paint = Paint()
      ..color =
          AppColors.adminBackground
      ..style =
          PaintingStyle.fill;

    final path = Path();

    if (isTop) {
      path
        ..moveTo(
          size.width,
          0,
        )
        ..lineTo(
          size.width,
          size.height,
        )
        ..lineTo(
          0,
          size.height,
        )
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          0,
        )
        ..close();
    } else {
      path
        ..moveTo(
          0,
          0,
        )
        ..lineTo(
          size.width,
          0,
        )
        ..lineTo(
          size.width,
          size.height,
        )
        ..quadraticBezierTo(
          size.width,
          0,
          0,
          0,
        )
        ..close();
    }

    canvas.drawPath(
      path,
      paint,
    );
  }

  @override
  bool shouldRepaint(
    covariant
        _DeptSidebarConcaveCornerPainter
            oldDelegate,
  ) {
    return oldDelegate.isTop !=
        isTop;
  }
}
