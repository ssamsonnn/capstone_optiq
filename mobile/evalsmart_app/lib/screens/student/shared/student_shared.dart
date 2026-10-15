part of '../student_dashboard.dart';

extension _StudentSharedActions on _StudentDashboardState {
  Future<void> _loadNotifications() async {
    if (mounted) {
      setState(() {
        _isLoadingNotifications = true;
        _notificationsError = null;
      });
    }

    try {
      final items = await StudentService.getNotifications(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _notifications = items;
        _isLoadingNotifications = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingNotifications = false;
        _notificationsError = _cleanErrorMessage(e);
      });
    }
  }

  Widget _buildMobileScaffold() {
    Widget content;

    switch (_selectedMenu) {
      case 'Enroll Subject':
        content = _buildMobileEnrollSubject();
        break;

      case 'My Subjects':
        content = _buildMobileMySubjects();
        break;

      case 'Calendar':
        content = _buildMobileCalendar();
        break;

      case 'Results':
        content = _buildMobileResults();
        break;

      case 'Notifications':
        content = _buildMobileNotifications();
        break;

      case 'Settings':
        content = _buildMobileSettings();
        break;

      default:
        content = _buildMobileDashboard();
    }

    return MobilePortalScaffold(
      body: content,
      bottomNavigationBar: _buildMobileBottomNavigation(),
    );
  }

  Widget _buildMobileCalendar() {
    return RefreshIndicator(
      onRefresh:
          _loadAcademicCalendar,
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
            _mobilePageHeader(
              title:
                  'Academic Calendar',
              subtitle:
                  'Your scheduled academic tests',
              icon: Icons
                  .calendar_month_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingCalendar)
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
            else if (_calendarError != null)
              _mobileEmptyCard(
                icon:
                    Icons.error_outline,
                title:
                    'Unable to load calendar',
                subtitle:
                    _calendarError!,
              )
            else if (_academicTests.isEmpty)
              _mobileEmptyCard(
                icon: Icons
                    .calendar_month_outlined,
                title:
                    'No tests posted yet',
                subtitle:
                    'Tests posted by your instructors will appear here.',
              )
            else ...[
              const Text(
                'Upcoming & Ongoing',
                style:
                    TextStyle(
                  fontSize: 17,
                  fontWeight:
                      FontWeight.w800,
                  color: AppColors
                      .textDark,
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              if (_upcomingTests.isEmpty)
                _mobileEmptyCard(
                  icon: Icons
                      .event_available_outlined,
                  title:
                      'No upcoming tests',
                  subtitle:
                      'You have no upcoming or ongoing academic tests.',
                )
              else
                ..._upcomingTests.map(
                  (test) =>
                      Padding(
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
              const SizedBox(
                height: 20,
              ),
              const Text(
                'Completed',
                style:
                    TextStyle(
                  fontSize: 17,
                  fontWeight:
                      FontWeight.w800,
                  color: AppColors
                      .textDark,
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              if (_completedTests.isEmpty)
                _mobileEmptyCard(
                  icon: Icons
                      .check_circle_outline,
                  title:
                      'No completed tests',
                  subtitle:
                      'Completed academic tests will appear here.',
                )
              else
                ..._completedTests.map(
                  (test) =>
                      Padding(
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
          ],
        ),
      ),
    );
  }

  Widget _buildMobileNotifications() {
    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title: 'Notifications',
              subtitle: 'Subject invitations from your instructors',
              icon: Icons.notifications_none_rounded,
            ),
            const SizedBox(height: 22),
            if (_isLoadingNotifications)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 50),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_notificationsError != null)
              _mobileEmptyCard(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to load notifications',
                subtitle: _notificationsError!,
              )
            else if (_notifications.isEmpty)
              _mobileEmptyCard(
                icon: Icons.notifications_none_rounded,
                title: 'No pending invitations',
                subtitle:
                    'Invitations sent by your instructors will appear here.',
              )
            else
              ..._notifications.map(
                (invitation) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _mobileInvitationCard(invitation),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotifications() {
    Widget body;

    if (_isLoadingNotifications) {
      body = const Padding(
        padding: EdgeInsets.symmetric(
          vertical: 50,
        ),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    } else if (_notificationsError != null) {
      body = Container(
        width: 760,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: const Color(0xFFE3E7EF),
          ),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: AppColors.error,
              size: 34,
            ),
            const SizedBox(
              height: 10,
            ),
            Text(
              _notificationsError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.error,
              ),
            ),
            const SizedBox(
              height: 14,
            ),
            OutlinedButton.icon(
              onPressed: _loadNotifications,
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
    } else if (_notifications.isEmpty) {
      body = SizedBox(
        width: 760,
        child: _placeholderBox(
          icon:
              Icons.notifications_none_rounded,
          title:
              'No pending invitations',
          subtitle:
              'Invitations sent by your instructors will appear here.',
        ),
      );
    } else {
      body = SizedBox(
        width: 760,
        child: Column(
          children: [
            for (final invitation
                in _notifications) ...[
              _mobileInvitationCard(
                invitation,
              ),
              const SizedBox(
                height: 12,
              ),
            ],
          ],
        ),
      );
    }

    return _simplePage(
      title: 'Notifications',
      subtitle:
          'Subject invitations from your instructors',
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pending Invitations',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        AppColors.textDark,
                  ),
                ),
              ),
              IconButton(
                tooltip:
                    'Refresh notifications',
                onPressed:
                    _isLoadingNotifications
                        ? null
                        : _loadNotifications,
                icon: const Icon(
                  Icons.refresh,
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 14,
          ),
          body,
        ],
      ),
    );
  }


  Widget _buildMobileSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        18, 20, 18, 30,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _mobilePageHeader(
            title: 'Profile',
            subtitle: 'Manage your personal information',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 22),
          AccountProfileSection(
            token: widget.token,
            fallbackUsername: widget.username,
            roleLabel: 'Student',
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: _confirmLogout,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.border,
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Logout',
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.textGray,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomNavigation() {
    int currentIndex;

    switch (_selectedMenu) {
      case 'My Subjects':
        currentIndex = 1;
        break;

      case 'Settings':
        currentIndex = 2;
        break;

      default:
        currentIndex = 0;
    }

    return MobilePortalNavigation(
      selectedIndex: currentIndex,
      onSelected: (index) {
            final label =
                switch (index) {
              1 =>
                'My Subjects',
              2 =>
                'Settings',
              _ =>
                'Dashboard',
            };

            setState(() {
              _selectedMenu =
                  label;
            });

            if (label ==
                    'Dashboard' ||
                label ==
                    'My Subjects') {
              _loadMySubjects();
            }

            if (label ==
                'Dashboard') {
              _loadAcademicCalendar();
            }
          },
      items: const [
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .home_outlined,
              ),
              activeIcon:
                  Icon(
                Icons
                    .home_rounded,
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .menu_book_outlined,
              ),
              activeIcon:
                  Icon(
                Icons
                    .menu_book_rounded,
              ),
              label:
                  'Subjects',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons
                    .settings_outlined,
              ),
              activeIcon:
                  Icon(
                Icons
                    .settings_rounded,
              ),
              label:
                  'Settings',
            ),
          ],
    );
  }

  Future<void> _loadAcademicCalendar() async {
    if (mounted) {
      setState(() {
        _isLoadingCalendar = true;
        _calendarError = null;
      });
    }

    try {
      final tests = await StudentService.getAcademicCalendar(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _academicTests = tests;
        _isLoadingCalendar = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingCalendar = false;
        _calendarError = _cleanErrorMessage(e);
      });
    }
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textGray,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textDark,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _prettyStatus(String value) {
    return value
        .replaceAll('_', ' ')
        .toLowerCase()
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  String _formatDate(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'Schedule to be announced';
    }

    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
  }

  String _formatTime(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'TBA';
    }

    final parts = value.toString().split(':');
    if (parts.length < 2) return value.toString();
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value.toString();

    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  Widget _calendarErrorBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 34),
          const SizedBox(height: 10),
          Text(
            _calendarError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.error),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _loadAcademicCalendar,
            style: OutlinedButton.styleFrom(
              foregroundColor: _studentPrimary,
              side: const BorderSide(color: _studentPrimary),
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _smallInfo(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textGray),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 11, color: AppColors.textGray),
        ),
      ],
    );
  }

  Widget _statusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: _studentPrimary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _prettyStatus(status),
        style: const TextStyle(
          fontSize: 10,
          color: _studentPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildSettings() {
    return _simplePage(
      title: 'Profile',
      subtitle: 'Manage your personal information',
      child: AccountProfileSection(
        token: widget.token,
        fallbackUsername: widget.username,
        roleLabel: 'Student',
      ),
    );
  }

  Widget _studentProfileCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surfaceHighlight,
            AppColors.surfaceTint,
          ],
        ),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _studentProfileAvatar(
                size: 38,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Profile Information',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.adminText,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Your student account details.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(
            height: 1,
            color: AppColors.adminBorder,
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildStudentProfileContent() {
    if (_isLoadingProfile) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_isEditingProfile) {
      return _buildStudentProfileEditor();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _studentProfileInfoRow(
          'Full Name',
          _studentFullName,
        ),
        const SizedBox(height: 24),
        const Text(
          'ACCOUNT INFORMATION',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: AppColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.adminSurface,
            border: Border.all(
              color: AppColors.adminBorder,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _studentProfileInfoRow(
                'Username',
                _studentProfileUsername,
              ),
              if (_studentProfileEmail.isNotEmpty) ...[
                const Divider(height: 26),
                _studentProfileInfoRow(
                  'Personal Email',
                  _studentProfileEmail,
                ),
              ],
              if (_studentProfileNumber.isNotEmpty) ...[
                const Divider(height: 26),
                _studentProfileInfoRow(
                  'Student Number',
                  _studentProfileNumber,
                ),
              ],
              if (_studentSchoolEmail.isNotEmpty) ...[
                const Divider(height: 26),
                _studentProfileInfoRow(
                  'School Email',
                  _studentSchoolEmail,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 14,
              color: AppColors.adminTextMuted,
            ),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Account information is managed by the school and cannot be edited here.',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.4,
                  color: AppColors.adminTextMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: _startEditingStudentProfile,
          icon: const Icon(
            Icons.edit_outlined,
            size: 17,
          ),
          label: const Text('Edit Profile'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.adminPrimary,
            side: const BorderSide(
              color: AppColors.adminBorder,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudentProfileEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PERSONAL DETAILS',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: AppColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final firstNameField = _studentProfileField(
              label: 'First Name',
              controller: _profileFirstNameController,
              hintText: 'Enter first name',
            );
            final lastNameField = _studentProfileField(
              label: 'Last Name',
              controller: _profileLastNameController,
              hintText: 'Enter last name',
            );

            if (constraints.maxWidth < 520) {
              return Column(
                children: [
                  firstNameField,
                  const SizedBox(height: 16),
                  lastNameField,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: firstNameField),
                const SizedBox(width: 16),
                Expanded(child: lastNameField),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'Your username, email, student number, and school email cannot be changed here.',
          style: TextStyle(
            fontSize: 10.5,
            height: 1.4,
            color: AppColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TextButton(
              onPressed: _isSavingProfile ||
                      _isSavingPassword
                  ? null
                  : _cancelEditingStudentProfile,
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: _isSavingProfile ||
                      _isSavingPassword
                  ? null
                  : _saveStudentProfile,
              icon: _isSavingProfile
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.check_rounded,
                      size: 17,
                    ),
              label: Text(
                _isSavingProfile
                    ? 'Saving...'
                    : 'Save Changes',
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        const Divider(
          height: 1,
          color: AppColors.adminBorder,
        ),
        const SizedBox(height: 24),
        const Text(
          'CHANGE PASSWORD',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: AppColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Enter your current password before setting a new one.',
          style: TextStyle(
            fontSize: 10.5,
            height: 1.4,
            color: AppColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 16),
        _studentProfileField(
          label: 'Current Password',
          controller: _currentPasswordController,
          hintText: 'Enter current password',
          obscureText: !_showCurrentPassword,
          onToggleVisibility: () {
            setState(() {
              _showCurrentPassword =
                  !_showCurrentPassword;
            });
          },
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final newPasswordField =
                _studentProfileField(
              label: 'New Password',
              controller: _newPasswordController,
              hintText: 'At least 8 characters',
              obscureText: !_showNewPassword,
              onToggleVisibility: () {
                setState(() {
                  _showNewPassword =
                      !_showNewPassword;
                });
              },
            );
            final confirmPasswordField =
                _studentProfileField(
              label: 'Confirm New Password',
              controller: _confirmPasswordController,
              hintText: 'Re-enter new password',
              obscureText: !_showConfirmPassword,
              onToggleVisibility: () {
                setState(() {
                  _showConfirmPassword =
                      !_showConfirmPassword;
                });
              },
            );

            if (constraints.maxWidth < 520) {
              return Column(
                children: [
                  newPasswordField,
                  const SizedBox(height: 16),
                  confirmPasswordField,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: newPasswordField),
                const SizedBox(width: 16),
                Expanded(child: confirmPasswordField),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        ElevatedButton.icon(
          onPressed: _isSavingPassword ||
                  _isSavingProfile
              ? null
              : _changeStudentPassword,
          icon: _isSavingPassword
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(
                  Icons.lock_reset_rounded,
                  size: 18,
                ),
          label: Text(
            _isSavingPassword
                ? 'Updating...'
                : 'Update Password',
          ),
        ),
      ],
    );
  }

  Widget _studentProfileAvatar({
    double size = 40,
  }) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.adminPrimarySoft,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.adminBorder,
        ),
      ),
      child: Icon(
        Icons.person_outline_rounded,
        size: size * 0.50,
        color: AppColors.adminPrimary,
      ),
    );
  }

  Widget _studentProfileField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    TextInputType? keyboardType,
    bool obscureText = false,
    VoidCallback? onToggleVisibility,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          enabled: !_isSavingProfile &&
              !_isSavingPassword,
          decoration: _studentProfileFieldDecoration(
            hintText: hintText,
          ).copyWith(
            suffixIcon: onToggleVisibility == null
                ? null
                : IconButton(
                    tooltip: obscureText
                        ? 'Show password'
                        : 'Hide password',
                    onPressed: onToggleVisibility,
                    icon: Icon(
                      obscureText
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _studentProfileInfoRow(
    String label,
    String value,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.adminTextMuted,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.adminText,
                ),
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 140,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.adminTextMuted,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.adminText,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  InputDecoration _studentProfileFieldDecoration({
    required String hintText,
    bool disabled = false,
  }) {
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: disabled
          ? AppColors.adminSurfaceMuted
          : AppColors.adminSurface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.adminBorder,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.adminBorder,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.adminPrimary,
          width: 1.5,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.adminBorder,
        ),
      ),
    );
  }

}
