part of '../student_dashboard.dart';

class _StudentDashboardState
    extends State<StudentDashboard> {
  String _selectedMenu = 'Dashboard';

  final TextEditingController
      _invitationCodeController =
      TextEditingController();

  final TextEditingController
      _profileFirstNameController =
      TextEditingController();
  final TextEditingController
      _profileLastNameController =
      TextEditingController();
  final TextEditingController
      _currentPasswordController =
      TextEditingController();
  final TextEditingController
      _newPasswordController =
      TextEditingController();
  final TextEditingController
      _confirmPasswordController =
      TextEditingController();

  Map<String, dynamic>? _studentProfile;
  bool _isLoadingProfile = true;
  bool _isEditingProfile = false;
  bool _isSavingProfile = false;
  bool _isSavingPassword = false;
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;

  bool _isEnrolling = false;
  bool _isLoadingSubjects = true;

  String? _subjectsError;

  List<Map<String, dynamic>>
      _mySubjects = [];

  bool _isLoadingCalendar = true;
  String? _calendarError;
  List<Map<String, dynamic>> _academicTests = [];

  bool _isLoadingNotifications = false;
  String? _notificationsError;
  List<Map<String, dynamic>> _notifications = [];
  final Set<int> _respondingInvitationIds = <int>{};


  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    _loadMySubjects();
    _loadAcademicCalendar();
    _loadNotifications();
    _loadStudentProfile();
  }


  @override
  void dispose() {
    _invitationCodeController.dispose();
    _profileFirstNameController.dispose();
    _profileLastNameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String get _studentProfileUsername {
    final username =
        _studentProfile?['username']
                ?.toString()
                .trim() ??
            '';
    return username.isNotEmpty
        ? username
        : widget.username;
  }

  String get _studentProfileEmail {
    final email =
        _studentProfile?['email']
                ?.toString()
                .trim() ??
            '';
    return email;
  }

  String get _studentFirstName =>
      _studentProfile?['first_name']
              ?.toString()
              .trim() ??
          '';

  String get _studentLastName =>
      _studentProfile?['last_name']
              ?.toString()
              .trim() ??
          '';

  String get _studentFullName {
    final fullName = [
      _studentFirstName,
      _studentLastName,
    ].where((part) => part.isNotEmpty).join(' ');

    return fullName.isNotEmpty ? fullName : '-';
  }

  String get _studentSchoolEmail {
    final schoolEmail =
        _studentProfile?['school_email']
                ?.toString()
                .trim() ??
            '';
    return schoolEmail.isNotEmpty
        ? schoolEmail
        : widget.schoolEmail;
  }

  String get _studentProfileNumber {
    final studentNumber =
        _studentProfile?['student_number']
                ?.toString()
                .trim() ??
            '';
    return studentNumber.isNotEmpty
        ? studentNumber
        : widget.studentNumber;
  }

  Future<void> _loadStudentProfile() async {
    try {
      final profile =
          await AuthService.getProfile(
        widget.token,
      );

      if (!mounted) return;

      setState(() {
        _studentProfile = profile;
        _profileFirstNameController.text =
            profile['first_name']
                    ?.toString() ??
                '';
        _profileLastNameController.text =
            profile['last_name']
                    ?.toString() ??
                '';
      });
    } catch (_) {
      if (!mounted) return;

      _profileFirstNameController.text = '';
      _profileLastNameController.text = '';
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  void _startEditingStudentProfile() {
    setState(() {
      _profileFirstNameController.text =
          _studentFirstName;
      _profileLastNameController.text =
          _studentLastName;
      _clearStudentPasswordFields();
      _isEditingProfile = true;
    });
  }

  void _cancelEditingStudentProfile() {
    setState(() {
      _profileFirstNameController.text =
          _studentFirstName;
      _profileLastNameController.text =
          _studentLastName;
      _clearStudentPasswordFields();
      _isEditingProfile = false;
    });
  }

  void _clearStudentPasswordFields() {
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
    _showCurrentPassword = false;
    _showNewPassword = false;
    _showConfirmPassword = false;
  }

  Future<void> _saveStudentProfile() async {
    final firstName =
        _profileFirstNameController.text
            .trim();
    final lastName =
        _profileLastNameController.text
            .trim();
    setState(() {
      _isSavingProfile = true;
    });

    try {
      final updatedProfile =
          await AuthService.updateProfile(
        widget.token,
        _studentProfileUsername,
        _studentProfileEmail,
        firstName: firstName,
        lastName: lastName,
      );

      if (!mounted) return;

      setState(() {
        _studentProfile =
            updatedProfile;
        _profileFirstNameController.text =
            updatedProfile['first_name']
                    ?.toString() ??
                firstName;
        _profileLastNameController.text =
            updatedProfile['last_name']
                    ?.toString() ??
                lastName;
        _clearStudentPasswordFields();
        _isEditingProfile = false;
      });

      _showMessage(
        'Profile updated successfully.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanErrorMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingProfile = false;
        });
      }
    }
  }

  Future<void> _changeStudentPassword() async {
    final currentPassword =
        _currentPasswordController.text;
    final newPassword =
        _newPasswordController.text;
    final confirmPassword =
        _confirmPasswordController.text;

    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      _showMessage(
        'Complete all password fields.',
        isError: true,
      );
      return;
    }

    if (newPassword.length < 8) {
      _showMessage(
        'New password must be at least 8 characters.',
        isError: true,
      );
      return;
    }

    if (newPassword != confirmPassword) {
      _showMessage(
        'New passwords do not match.',
        isError: true,
      );
      return;
    }

    if (currentPassword == newPassword) {
      _showMessage(
        'New password must be different from the current password.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSavingPassword = true;
    });

    try {
      await AuthService.changePassword(
        widget.token,
        currentPassword,
        newPassword,
      );

      if (!mounted) return;

      setState(_clearStudentPasswordFields);

      _showMessage('Password changed. Please sign in again.');
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanErrorMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingPassword = false;
        });
      }
    }
  }


  // =========================================================
  // LOAD SUBJECTS
  // =========================================================





  // =========================================================
  // STUDENT NOTIFICATIONS / SUBJECT INVITATIONS
  // =========================================================




  Future<void> _respondToInvitation(
    Map<String, dynamic> invitation, {
    required bool accept,
  }) async {
    final invitationId = _toInt(invitation['id']);

    if (invitationId == null ||
        _respondingInvitationIds.contains(invitationId)) {
      return;
    }

    setState(() {
      _respondingInvitationIds.add(invitationId);
    });

    try {
      final result = accept
          ? await StudentService.acceptInvitation(
              token: widget.token,
              invitationId: invitationId,
            )
          : await StudentService.rejectInvitation(
              token: widget.token,
              invitationId: invitationId,
            );

      if (!mounted) return;

      final message = result['message']?.toString() ??
          (accept ? 'Invitation accepted.' : 'Invitation declined.');

      await _loadNotifications();

      if (accept) {
        await _loadMySubjects();
      }

      if (!mounted) return;

      _showMessage(message);
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanErrorMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _respondingInvitationIds.remove(invitationId);
        });
      }
    }
  }

  // =========================================================
  // ENROLL SUBJECT
  // =========================================================





  // =========================================================
  // UNENROLL
  // =========================================================

  Future<void> _confirmUnenroll(
    Map<String, dynamic> enrollment,
  ) async {
    final subject =
        _getSubject(enrollment);

    final subjectName =
        subject['name']
                ?.toString() ??
            'this subject';

    final subjectId =
        _toInt(
      subject['id'],
    );

    if (subjectId == null) {
      _showMessage(
        'Unable to determine '
        'the subject ID.',
        isError: true,
      );

      return;
    }

    final confirmed =
        await showDialog<bool>(
      context: context,
      builder: (
        dialogContext,
      ) {
        return AlertDialog(
          backgroundColor:
              Colors.white,
          title: const Text(
            'Unenroll Subject',
          ),
          content: Text(
            'Are you sure you want '
            'to unenroll from '
            '$subjectName?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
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
                    AppColors.error,
                foregroundColor:
                    Colors.white,
              ),
              child: const Text(
                'Unenroll',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await StudentService
          .unenrollSubject(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) return;

      _showMessage(
        'Successfully unenrolled '
        'from $subjectName.',
      );

      await _loadMySubjects();
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanErrorMessage(e),
        isError: true,
      );
    }
  }


  // =========================================================
  // HELPERS
  // =========================================================

  Map<String, dynamic> _getSubject(
    Map<String, dynamic> enrollment,
  ) {
    final value =
        enrollment['subject'];

    if (value is Map) {
      return Map<String, dynamic>.from(
        value,
      );
    }

    return {};
  }


  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(
      value?.toString() ?? '',
    );
  }


  String _cleanErrorMessage(
    Object error,
  ) {
    var message =
        error.toString();

    if (message.startsWith(
      'Exception: ',
    )) {
      message = message.substring(
        'Exception: '.length,
      );
    }

    return message;
  }


  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(
          message,
        ),
        backgroundColor:
            isError
                ? AppColors.error
                : AppColors
                    .primaryStart,
      ),
    );
  }


  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    return Theme(
      data: AdminDesign.theme,
      child: isMobile
          ? _buildMobileScaffold()
          : Scaffold(
              backgroundColor: AdminColors.adminBackground,
              body: AdminWorkspace(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSidebar(),
                    Expanded(
                      child: _buildContent(),
                    ),
                  ],
                ),
              ),
            ),
    );
  }


  // =========================================================
  // MOBILE LAYOUT
  // =========================================================
































  Widget _mobileInvitationCard(
    Map<String, dynamic> invitation,
  ) {
    final invitationId = _toInt(invitation['id']);
    final subjectRaw = invitation['subject'];
    final invitedByRaw = invitation['invited_by'];

    final subject = subjectRaw is Map
        ? Map<String, dynamic>.from(subjectRaw)
        : <String, dynamic>{};

    final invitedBy = invitedByRaw is Map
        ? Map<String, dynamic>.from(invitedByRaw)
        : <String, dynamic>{};

    final subjectCode = subject['code']?.toString() ?? 'SUBJECT';
    final subjectName = subject['name']?.toString() ?? 'Unnamed Subject';
    final instructorName = subject['instructor_name']?.toString().trim() ?? '';
    final inviterName = invitedBy['name']?.toString().trim() ?? '';
    final inviterUsername = invitedBy['username']?.toString().trim() ?? '';

    final sender = inviterName.isNotEmpty
        ? inviterName
        : instructorName.isNotEmpty
            ? instructorName
            : inviterUsername.isNotEmpty
                ? inviterUsername
                : 'Your instructor';

    final responding = invitationId != null &&
        _respondingInvitationIds.contains(invitationId);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE3E7EF),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _studentPrimary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_add_alt_1_outlined,
                  color: _studentPrimary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$sender invited you to join',
                      style: const TextStyle(
                        color: AppColors.textGray,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$subjectCode • $subjectName',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: responding
                      ? null
                      : () {
                          _respondToInvitation(
                            invitation,
                            accept: false,
                          );
                        },
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: responding
                      ? null
                      : () {
                          _respondToInvitation(
                            invitation,
                            accept: true,
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _studentPrimary,
                    foregroundColor: Colors.white,
                  ),
                  child: responding
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Accept'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }









  Widget _mobilePageHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return MobilePortalHeader(title: title, subtitle: subtitle, eyebrow: 'EVALSMART');
  }


  Widget _mobileStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return MobileMetricCard(title: title, value: value, icon: icon);
  }


  Widget _mobileQuickAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return MobileActionCard(icon: icon, title: title, subtitle: subtitle, onTap: onTap);
  }


  Widget _mobileMiniAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return MobileActionTile(icon: icon, title: label, onTap: onTap);
  }


  Widget _mobileStudentSubjectCard(
    Map<String, dynamic> enrollment, {
    bool showUnenroll = true,
  }) {
    final subject =
        _getSubject(enrollment);

    final code =
        subject['code']
                ?.toString() ??
            'SUBJECT';

    final name =
        subject['name']
                ?.toString() ??
            'Unnamed Subject';

    final instructor =
        subject['instructor_name']
                ?.toString() ??
            '';

    final schedule =
        subject['schedule']
                ?.toString() ??
            '';

    final departmentCode =
        subject['department_code']
                ?.toString() ??
            '';

    return Container(
      width:
          double.infinity,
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
          color: const Color(
            0xFFE3E7EF,
          ),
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
                  BorderRadius
                      .circular(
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
                Wrap(
                  spacing: 8,
                  runSpacing: 5,
                  crossAxisAlignment:
                      WrapCrossAlignment
                          .center,
                  children: [
                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 8,
                        vertical: 4,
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
                          6,
                        ),
                      ),
                      child: Text(
                        code,
                        style:
                            const TextStyle(
                          fontSize: 10,
                          fontWeight:
                              FontWeight
                                  .w700,
                          color: AppColors
                              .primaryStart,
                        ),
                      ),
                    ),
                    if (departmentCode
                        .isNotEmpty)
                      Text(
                        departmentCode,
                        style:
                            const TextStyle(
                          fontSize: 10,
                          color: AppColors
                              .textGray,
                        ),
                      ),
                  ],
                ),
                const SizedBox(
                  height: 7,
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
                if (instructor
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 8,
                  ),
                  _mobileMeta(
                    Icons
                        .person_outline_rounded,
                    instructor,
                    leading: _instructorPhoto(subject),
                  ),
                ],
                if (schedule
                    .isNotEmpty) ...[
                  const SizedBox(
                    height: 5,
                  ),
                  _mobileMeta(
                    Icons
                        .schedule_outlined,
                    schedule,
                  ),
                ],
              ],
            ),
          ),
          if (showUnenroll) ...[
            const SizedBox(
              width: 4,
            ),
            IconButton(
              tooltip:
                  'Unenroll',
              onPressed: () {
                _confirmUnenroll(
                  enrollment,
                );
              },
              icon:
                  const Icon(
                Icons
                    .logout_outlined,
                color:
                    AppColors.error,
                size: 20,
              ),
            ),
          ],
        ],
      ),
    );
  }


  Widget _mobileExamCard(
    Map<String, dynamic> test,
  ) {
    final title =
        test['title']
                ?.toString() ??
            'Academic Test';

    final subjectCode =
        test['subject_code']
                ?.toString() ??
            '';

    final subjectName =
        test['subject_name']
                ?.toString() ??
            '';

    final status =
        (test['status'] ??
                'UPCOMING')
            .toString()
            .toUpperCase();

    final hasBatch =
        test['has_batch'] == true;

    final scoreStatus =
        (test['score_status'] ??
                'NOT_AVAILABLE')
            .toString()
            .toUpperCase();

    String scheduleText;

    if (hasBatch) {
      scheduleText =
          '${_formatDate(test['schedule_date'])} • '
          '${_formatTime(test['start_time'])} - '
          '${_formatTime(test['end_time'])}';
    } else {
      scheduleText =
          'Schedule to be announced';
    }

    String scoreText =
        'Score not available yet';

    if (scoreStatus ==
        'PENDING') {
      scoreText =
          'Score pending';
    } else if (scoreStatus ==
        'AVAILABLE') {
      scoreText =
          '${test['score'] ?? '-'} / '
          '${test['total_items'] ?? '-'}';
    }

    return Material(
      color: Colors.white,
      borderRadius:
          BorderRadius.circular(
        16,
      ),
      child: InkWell(
        onTap: () {
          _showTestInformation(
            test,
          );
        },
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        child: Container(
          width:
              double.infinity,
          padding:
              const EdgeInsets.all(
            16,
          ),
          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              16,
            ),
            border: Border.all(
              color: const Color(
                0xFFE3E7EF,
              ),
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
                      BorderRadius
                          .circular(
                    12,
                  ),
                ),
                child:
                    const Icon(
                  Icons
                      .assignment_outlined,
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
                      CrossAxisAlignment
                          .start,
                  children: [
                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                const TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  FontWeight
                                      .w700,
                              color: AppColors
                                  .textDark,
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 6,
                        ),
                        _mobileStatusChip(
                          status,
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 6,
                    ),
                    if (subjectCode
                            .isNotEmpty ||
                        subjectName
                            .isNotEmpty)
                      Text(
                        [
                          subjectCode,
                          subjectName,
                        ]
                            .where(
                              (value) =>
                                  value
                                      .isNotEmpty,
                            )
                            .join(
                              ' • ',
                            ),
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            const TextStyle(
                          fontSize: 11,
                          color: AppColors
                              .textGray,
                          fontWeight:
                              FontWeight
                                  .w500,
                        ),
                      ),
                    const SizedBox(
                      height: 9,
                    ),
                    _mobileMeta(
                      Icons
                          .schedule_outlined,
                      scheduleText,
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    _mobileMeta(
                      Icons
                          .bar_chart_outlined,
                      scoreText,
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: 4,
              ),
              const Padding(
                padding:
                    EdgeInsets.only(
                  top: 10,
                ),
                child: Icon(
                  Icons
                      .chevron_right_rounded,
                  color: AppColors
                      .textGray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _mobileStatusChip(
    String status,
  ) {
    return Container(
      padding:
          const EdgeInsets
              .symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration:
          BoxDecoration(
        color: AppColors
            .primaryStart
            .withValues(
          alpha: 0.09,
        ),
        borderRadius:
            BorderRadius.circular(
          20,
        ),
      ),
      child: Text(
        _prettyStatus(
          status,
        ),
        style:
            const TextStyle(
          fontSize: 9,
          color: AppColors
              .primaryStart,
          fontWeight:
              FontWeight.w700,
        ),
      ),
    );
  }


  Widget _instructorPhoto(Map<String, dynamic> subject) {
    return UserProfileAvatar(
      token: widget.token,
      userId: subject['instructor'],
      refreshKey: subject,
      size: 16,
      fallback: const Icon(Icons.person_outline_rounded, size: 14, color: _studentTextMuted),
    );
  }

  Widget _mobileMeta(
    IconData icon,
    String text, {
    Widget? leading,
  }) {
    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        leading ?? Icon(
          icon,
          size: 14,
          color:
              AppColors.textGray,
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
            style:
                const TextStyle(
              color:
                  AppColors.textGray,
              fontSize: 11,
            ),
          ),
        ),
      ],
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
  // CONTENT ROUTING
  // =========================================================





  // =========================================================
  // SIDEBAR
  // =========================================================





  Widget _sidebarItem(
    IconData icon,
    String label,
  ) {
    final selected = _selectedMenu == label;
    final isMobile = MediaQuery.sizeOf(context).width < 700;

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

            if (label == 'Dashboard' ||
                label == 'My Subjects' ||
                label == 'Enroll Subject') {
              _loadMySubjects();
            }

            if (label == 'Dashboard' ||
                label == 'Calendar' ||
                label == 'Results') {
              _loadAcademicCalendar();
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
                    end: selected ? 1.0 : 0.0,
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
                        opacity: selected ? 1 : 0,
                        child: const CustomPaint(
                          size: Size(12, 12),
                          painter: _StudentSidebarConcaveCornerPainter(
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
                        opacity: selected ? 1 : 0,
                        child: const CustomPaint(
                          size: Size(12, 12),
                          painter: _StudentSidebarConcaveCornerPainter(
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
                          end: selected
                              ? AdminColors.adminPrimary
                              : AdminColors.adminText.withValues(alpha: 0.88),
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
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: selected
                                ? AdminColors.adminPrimary
                                : AdminColors.adminText.withValues(alpha: 0.88),
                          ),
                          child: Text(
                            label,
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


  // =========================================================
  // DASHBOARD
  // =========================================================





  // =========================================================
  // LOAD ACADEMIC CALENDAR
  // =========================================================




  List<Map<String, dynamic>> get _upcomingTests =>
      _academicTests.where((test) {
        final value = (test['status'] ?? '').toString().toUpperCase();
        return value == 'UPCOMING' || value == 'ONGOING';
      }).toList();

  List<Map<String, dynamic>> get _completedTests =>
      _academicTests.where((test) {
        return (test['status'] ?? '').toString().toUpperCase() ==
            'COMPLETED';
      }).toList();

  List<Map<String, dynamic>> get _availableResults =>
      _academicTests.where((test) {
        return (test['score_status'] ?? '').toString().toUpperCase() ==
            'AVAILABLE';
      }).toList();

  Future<void> _showTestInformation(
    Map<String, dynamic> calendarItem,
  ) async {
    final testId = _toInt(calendarItem['test_id']);
    if (testId == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final detail = await StudentService.getAcademicTestDetail(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      _openTestInformationDialog(detail);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      _showMessage(_cleanErrorMessage(e), isError: true);
    }
  }

  void _openTestInformationDialog(
    Map<String, dynamic> test,
  ) {
    final title = test['title']?.toString() ?? 'Academic Test';
    final subjectCode = test['subject_code']?.toString() ?? '';
    final subjectName = test['subject_name']?.toString() ?? '';
    final description = test['description']?.toString() ?? '';
    final instructor = test['instructor_name']?.toString() ?? '';
    final status = (test['status'] ?? 'UPCOMING').toString().toUpperCase();
    final hasBatch = test['has_batch'] == true;
    final scoreStatus = (test['score_status'] ?? 'NOT_AVAILABLE')
        .toString()
        .toUpperCase();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          titlePadding: EdgeInsets.zero,
          contentPadding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
          actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _studentPrimary,
                  _studentPrimaryDark,
                ],
              ),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(14),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.event_note_outlined,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (subjectCode.isNotEmpty || subjectName.isNotEmpty)
                        Text(
                          [subjectCode, subjectName]
                              .where((value) => value.isNotEmpty)
                              .join(' • '),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detailRow('Status', _prettyStatus(status)),
                  if (instructor.isNotEmpty)
                    _detailRow('Instructor', instructor),
                  _detailRow(
                    'Date',
                    hasBatch
                        ? _formatDate(test['schedule_date'])
                        : _formatDate(test['test_start_date']),
                  ),
                  _detailRow(
                    'Time',
                    hasBatch
                        ? '${_formatTime(test['start_time'])} - ${_formatTime(test['end_time'])}'
                        : 'Schedule to be announced',
                  ),
                  _detailRow(
                    'Batch',
                    hasBatch ? 'Assigned' : 'Not assigned yet',
                  ),
                  const Divider(height: 28),
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description.trim().isEmpty
                        ? 'No description provided.'
                        : description,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                      height: 1.45,
                    ),
                  ),
                  const Divider(height: 28),
                  _buildScoreInformation(test, scoreStatus),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _studentBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 18,
                          color: AppColors.textGray,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'The questionnaire and answer key are not available in the student portal.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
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
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: ElevatedButton.styleFrom(
                backgroundColor: _studentPrimary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }




  Widget _buildScoreInformation(
    Map<String, dynamic> test,
    String scoreStatus,
  ) {
    String text;
    IconData icon;

    if (scoreStatus == 'AVAILABLE') {
      final score = test['score']?.toString() ?? '0';
      final total = test['total_items']?.toString() ?? '-';
      final resultStatus = test['result_status']?.toString() ?? '';
      text = '$score / $total';
      if (resultStatus.isNotEmpty) {
        text += ' • ${_prettyStatus(resultStatus)}';
      }
      icon = Icons.check_circle_outline;
    } else if (scoreStatus == 'PENDING') {
      text = 'Pending result processing';
      icon = Icons.hourglass_empty;
    } else {
      text = 'Not available yet';
      icon = Icons.lock_clock_outlined;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _studentPrimary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: _studentPrimary.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: _studentPrimary, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Score',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textGray,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }










  // =========================================================
  // ENROLL SUBJECT
  // =========================================================





  // =========================================================
  // MY SUBJECTS
  // =========================================================





  Widget _buildSubjectsContent({
    bool compact = false,
  }) {
    if (_isLoadingSubjects) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(
          32,
        ),
        alignment: Alignment.center,
        child:
            const CircularProgressIndicator(),
      );
    }

    if (_subjectsError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(
          24,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(
            12,
          ),
          border: Border.all(
            color: const Color(
              0xFFE3E7EF,
            ),
          ),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.error,
              size: 34,
            ),
            const SizedBox(
              height: 10,
            ),
            Text(
              _subjectsError!,
              textAlign:
                  TextAlign.center,
              style:
                  const TextStyle(
                color:
                    AppColors.error,
              ),
            ),
            const SizedBox(
              height: 14,
            ),
            OutlinedButton.icon(
              onPressed:
                  _loadMySubjects,
              icon: const Icon(
                Icons.refresh,
              ),
              label: const Text(
                'Try Again',
              ),
            ),
          ],
        ),
      );
    }

    if (_mySubjects.isEmpty) {
      return _placeholderBox(
        icon:
            Icons.menu_book_outlined,
        title:
            'No enrolled subjects yet',
        subtitle:
            'Enter the invitation code '
            'provided by your '
            'instructor to enroll.',
      );
    }

    final items = compact
        ? _mySubjects.take(3).toList()
        : _mySubjects;

    if (compact) {
      return Column(
        children: [
          for (final enrollment
              in items) ...[
            _subjectCard(
              enrollment,
              showUnenroll: false,
              compact: true,
            ),
            const SizedBox(
              height: 12,
            ),
          ],
          if (_mySubjects.length > 3)
            Align(
              alignment:
                  Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _selectedMenu =
                        'My Subjects';
                  });
                },
                child: const Text(
                  'View all subjects',
                ),
              ),
            ),
        ],
      );
    }

    return LayoutBuilder(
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

        const gap = 16.0;

        final cardWidth =
            (width -
                    (gap *
                        (columns - 1))) /
                columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final enrollment
                in items)
              SizedBox(
                width: cardWidth,
                child:
                    _subjectCard(
                  enrollment,
                  showUnenroll:
                      true,
                ),
              ),
          ],
        );
      },
    );
  }


  Widget _subjectCard(
    Map<String, dynamic> enrollment, {
    bool showUnenroll = true,
    bool compact = false,
  }) {
    final subject =
        _getSubject(enrollment);

    final code =
        subject['code']
                ?.toString() ??
            'SUBJECT';

    final name =
        subject['name']
                ?.toString() ??
            'Unnamed Subject';

    final instructor =
        subject['instructor_name']
                ?.toString() ??
            '';

    final schedule =
        subject['schedule']
                ?.toString() ??
            '';

    final departmentCode =
        subject['department_code']
                ?.toString() ??
            '';

    if (compact) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(
          16,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: _studentBorder,
          ),
          borderRadius:
              BorderRadius.circular(
            12,
          ),
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration:
                  BoxDecoration(
                color: _studentSoft,
                borderRadius:
                    BorderRadius.circular(
                  11,
                ),
              ),
              child: const Icon(
                Icons
                    .menu_book_outlined,
                color:
                    _studentPrimary,
                size: 21,
              ),
            ),
            const SizedBox(
              width: 13,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    crossAxisAlignment:
                        WrapCrossAlignment
                            .center,
                    children: [
                      Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration:
                            BoxDecoration(
                          color:
                              _studentSoft,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            6,
                          ),
                        ),
                        child: Text(
                          code,
                          style:
                              const TextStyle(
                            fontSize:
                                10.5,
                            fontWeight:
                                FontWeight
                                    .w800,
                            color:
                                _studentPrimary,
                          ),
                        ),
                      ),
                      if (departmentCode
                          .isNotEmpty)
                        Text(
                          departmentCode,
                          style:
                              const TextStyle(
                            fontSize:
                                10.5,
                            color:
                                _studentTextMuted,
                            fontWeight:
                                FontWeight
                                    .w600,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(
                    height: 7,
                  ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style:
                        const TextStyle(
                      fontSize: 14,
                      fontWeight:
                          FontWeight.w800,
                      color:
                          _studentTextDark,
                    ),
                  ),
                  if (instructor
                          .isNotEmpty ||
                      schedule
                          .isNotEmpty) ...[
                    const SizedBox(
                      height: 6,
                    ),
                    Wrap(
                      spacing: 12,
                      runSpacing: 5,
                      children: [
                        if (instructor
                            .isNotEmpty)
                          _studentSubjectMeta(
                            Icons
                                .person_outline_rounded,
                            instructor,
                            leading: _instructorPhoto(subject),
                          ),
                        if (schedule
                            .isNotEmpty)
                          _studentSubjectMeta(
                            Icons
                                .schedule_outlined,
                            schedule,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      constraints:
          const BoxConstraints(
        minHeight: 235,
      ),
      padding: const EdgeInsets.all(
        18,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: _studentBorder,
        ),
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withValues(
              alpha: 0.025,
            ),
            blurRadius: 14,
            offset:
                const Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration:
                    BoxDecoration(
                  color:
                      _studentSoft,
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),
                child: const Icon(
                  Icons
                      .menu_book_rounded,
                  color:
                      _studentPrimary,
                  size: 22,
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
                    Wrap(
                      spacing: 7,
                      runSpacing: 5,
                      crossAxisAlignment:
                          WrapCrossAlignment
                              .center,
                      children: [
                        Container(
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration:
                              BoxDecoration(
                            color:
                                _studentSoft,
                            borderRadius:
                                BorderRadius
                                    .circular(
                              20,
                            ),
                          ),
                          child: Text(
                            code,
                            style:
                                const TextStyle(
                              fontSize:
                                  10,
                              fontWeight:
                                  FontWeight
                                      .w800,
                              color:
                                  _studentPrimary,
                            ),
                          ),
                        ),

                        if (departmentCode
                            .isNotEmpty)
                          Container(
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal:
                                  7,
                              vertical:
                                  4,
                            ),
                            decoration:
                                BoxDecoration(
                              color:
                                  const Color(
                                0xFFF2F4F7,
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
                                fontSize:
                                    9,
                                color:
                                    _studentTextMuted,
                                fontWeight:
                                    FontWeight
                                        .w700,
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(
                      height: 6,
                    ),

                    Text(
                      name,
                      maxLines: 2,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        fontSize: 16,
                        height: 1.2,
                        fontWeight:
                            FontWeight
                                .w800,
                        color:
                            _studentTextDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 18,
          ),

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 11,
              vertical: 10,
            ),
            decoration:
                BoxDecoration(
              color:
                  const Color(
                0xFFFAFAFB,
              ),
              borderRadius:
                  BorderRadius.circular(
                9,
              ),
              border: Border.all(
                color:
                    const Color(
                  0xFFEAECF0,
                ),
              ),
            ),
            child: Column(
              children: [
                _studentSubjectCardInfo(
                  icon: Icons
                      .person_outline_rounded,
                  leading: _instructorPhoto(subject),
                  label:
                      'Instructor',
                  value:
                      instructor.isEmpty
                          ? 'Not assigned'
                          : instructor,
                ),

                const SizedBox(
                  height: 9,
                ),

                _studentSubjectCardInfo(
                  icon: Icons
                      .schedule_outlined,
                  label:
                      'Schedule',
                  value:
                      schedule.isEmpty
                          ? 'No schedule set'
                          : schedule,
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          const Divider(
            height: 1,
            color: Color(
              0xFFEAECF0,
            ),
          ),

          const SizedBox(
            height: 12,
          ),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Enrolled Subject',
                  style: TextStyle(
                    color:
                        _studentTextMuted,
                    fontSize: 10,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),

              if (showUnenroll)
                TextButton.icon(
                  onPressed: () {
                    _confirmUnenroll(
                      enrollment,
                    );
                  },
                  icon: const Icon(
                    Icons
                        .logout_outlined,
                    size: 16,
                  ),
                  label:
                      const Text(
                    'Unenroll',
                  ),
                  style:
                      TextButton.styleFrom(
                    foregroundColor:
                        AppColors.error,
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }


  Widget _studentSubjectCardInfo({
    required IconData icon,
    required String label,
    required String value,
    Widget? leading,
  }) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        leading ?? Icon(
          icon,
          size: 15,
          color:
              _studentPrimary,
        ),

        const SizedBox(
          width: 8,
        ),

        SizedBox(
          width: 68,
          child: Text(
            label,
            style:
                const TextStyle(
              color:
                  _studentTextMuted,
              fontSize: 10,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ),

        const SizedBox(
          width: 6,
        ),

        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow:
                TextOverflow.ellipsis,
            style:
                const TextStyle(
              color:
                  _studentTextDark,
              fontSize: 10.5,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }


  Widget _studentSubjectMeta(
    IconData icon,
    String text, {
    Widget? leading,
  }) {
    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        leading ?? Icon(
          icon,
          size: 13,
          color:
              _studentTextMuted,
        ),
        const SizedBox(
          width: 5,
        ),
        Text(
          text,
          style:
              const TextStyle(
            fontSize: 10.5,
            color:
                _studentTextMuted,
          ),
        ),
      ],
    );
  }



  // =========================================================
  // CALENDAR / EXAMS
  // =========================================================




















  // =========================================================
  // RESULTS
  // =========================================================





  // =========================================================
  // SETTINGS
  // =========================================================





  // =========================================================
  // REUSABLE UI
  // =========================================================

  Widget _simplePage({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          AdminPageHeading(
            title: title,
            subtitle: subtitle,
          ),

          const SizedBox(height: 26),

          child,
        ],
      ),
    );
  }


  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return AdminMetricCard(
      title: title,
      value: value,
      icon: icon,
    );
  }


  Widget _sectionCard({
    required String title,
    required Widget child,
  }) {
    return AdminPanel(
      title: title,
      child: child,
    );
  }


  Widget _placeholderBox({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return AdminEmptyState(
      icon: icon,
      title: title,
      message: subtitle,
    );
  }


  // =========================================================
  // LOGOUT
  // =========================================================

  Future<void>
      _confirmLogout() async {
    final result =
        await showDialog<bool>(
      context: context,
      builder: (
        dialogContext,
      ) {
        return AlertDialog(
          backgroundColor:
              Colors.white,
          title: const Text(
            'Logout',
          ),
          content: const Text(
            'Are you sure you '
            'want to logout?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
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
                    AppColors.error,
                foregroundColor:
                    Colors.white,
              ),
              child: const Text(
                'Logout',
              ),
            ),
          ],
        );
      },
    );

    if (result != true ||
        !mounted) {
      return;
    }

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

class _StudentSidebarConcaveCornerPainter extends CustomPainter {
  final bool isTop;

  const _StudentSidebarConcaveCornerPainter({
    required this.isTop,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _studentBackground
      ..style = PaintingStyle.fill;

    final path = Path();

    if (isTop) {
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
  bool shouldRepaint(
    covariant _StudentSidebarConcaveCornerPainter oldDelegate,
  ) {
    return oldDelegate.isTop != isTop;
  }
}
