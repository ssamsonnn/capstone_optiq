part of '../instructor_dashboard.dart';

extension _InstructorSharedActions on _InstructorDashboardState {
  String _apiTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }

  int _minutesOfDay(TimeOfDay time) {
    return (time.hour * 60) + time.minute;
  }

  String _friendlyTime(dynamic value) {
    final time = _tryParseTime(value);
    if (time == null) return value?.toString() ?? '';

    final hour = time.hour == 0
        ? 12
        : time.hour > 12
        ? time.hour - 12
        : time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  // =========================================================
  // SETTINGS
  // =========================================================

  Widget _buildSettings({bool compact = false}) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        compact ? 14 : 32,
        compact ? 16 : 28,
        compact ? 14 : 32,
        40,
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (compact) ...[
                const Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AdminColors.adminText,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Manage your instructor profile and account security.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: AdminColors.adminTextMuted,
                  ),
                ),
              ] else
                _buildInstructorPageHeader(
                  title: 'Settings',
                  subtitle:
                      'Manage your instructor profile and account security.',
                ),
              const SizedBox(height: 22),
              AccountProfileSection(
                token: widget.token,
                fallbackUsername: widget.username,
                roleLabel: 'Instructor',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInstructorProfileSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AdminDesign.panel,
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AdminColors.adminPrimarySoft,
              shape: BoxShape.circle,
              border: Border.all(color: AdminColors.adminBorder),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: AdminColors.adminPrimary,
              size: 29,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _instructorFullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AdminColors.adminText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _instructorDepartment == '-'
                      ? 'Instructor account'
                      : _instructorDepartment,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: AdminColors.adminTextMuted,
                  ),
                ),
              ],
            ),
          ),
          if (_isLoadingInstructorProfile)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }

  Widget _buildInstructorPersonalInformation() {
    return _instructorSettingsCard(
      icon: Icons.badge_outlined,
      title: 'Personal Information',
      subtitle: 'Update your name and review your assigned account details.',
      child: _isLoadingInstructorProfile
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          : _instructorProfile == null
              ? Column(
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 30,
                      color: AdminColors.adminTextMuted,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Unable to load your profile information.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AdminColors.adminTextMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: _loadInstructorProfile,
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Try Again'),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final firstName = _instructorSettingsField(
                          label: 'First Name',
                          controller: _instructorFirstNameController,
                          hintText: 'Enter first name',
                        );
                        final lastName = _instructorSettingsField(
                          label: 'Last Name',
                          controller: _instructorLastNameController,
                          hintText: 'Enter last name',
                        );

                        if (constraints.maxWidth < 520) {
                          return Column(
                            children: [
                              firstName,
                              const SizedBox(height: 15),
                              lastName,
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: firstName),
                            const SizedBox(width: 14),
                            Expanded(child: lastName),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'READ-ONLY ACCOUNT DETAILS',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AdminColors.adminTextMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AdminColors.adminSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AdminColors.adminBorder),
                      ),
                      child: Column(
                        children: [
                          _instructorSettingsInfoRow(
                            'Email',
                            _instructorProfileEmail.isEmpty
                                ? '-'
                                : _instructorProfileEmail,
                          ),
                          const Divider(height: 24),
                          _instructorSettingsInfoRow(
                            'Instructor ID',
                            _instructorProfileUsername,
                          ),
                          const Divider(height: 24),
                          _instructorSettingsInfoRow(
                            'Department',
                            _instructorDepartment,
                          ),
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
                          color: AdminColors.adminTextMuted,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Email, instructor ID, department, and access role are managed by the school.',
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.4,
                              color: AdminColors.adminTextMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _isSavingInstructorProfile ||
                              _isSavingInstructorPassword
                          ? null
                          : _saveInstructorProfile,
                      icon: _isSavingInstructorProfile
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 17),
                      label: Text(
                        _isSavingInstructorProfile
                            ? 'Saving...'
                            : 'Save Changes',
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildInstructorPasswordSettings() {
    return _instructorSettingsCard(
      icon: Icons.lock_reset_rounded,
      title: 'Change Password',
      subtitle: 'Use your current password before setting a new one.',
      child: Column(
        children: [
          _instructorSettingsField(
            label: 'Current Password',
            controller: _instructorCurrentPasswordController,
            hintText: 'Enter current password',
            obscureText: !_showInstructorCurrentPassword,
            onToggleVisibility: () {
              setState(() {
                _showInstructorCurrentPassword =
                    !_showInstructorCurrentPassword;
              });
            },
          ),
          const SizedBox(height: 15),
          _instructorSettingsField(
            label: 'New Password',
            controller: _instructorNewPasswordController,
            hintText: 'At least 8 characters',
            obscureText: !_showInstructorNewPassword,
            onToggleVisibility: () {
              setState(() {
                _showInstructorNewPassword = !_showInstructorNewPassword;
              });
            },
          ),
          const SizedBox(height: 15),
          _instructorSettingsField(
            label: 'Confirm New Password',
            controller: _instructorConfirmPasswordController,
            hintText: 'Re-enter new password',
            obscureText: !_showInstructorConfirmPassword,
            onToggleVisibility: () {
              setState(() {
                _showInstructorConfirmPassword =
                    !_showInstructorConfirmPassword;
              });
            },
          ),
          const SizedBox(height: 10),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Your new password must contain at least 8 characters.',
              style: TextStyle(
                fontSize: 10,
                height: 1.4,
                color: AdminColors.adminTextMuted,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: ElevatedButton.icon(
              onPressed: _isSavingInstructorPassword ||
                      _isSavingInstructorProfile
                  ? null
                  : _changeInstructorPassword,
              icon: _isSavingInstructorPassword
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.lock_reset_rounded, size: 18),
              label: Text(
                _isSavingInstructorPassword
                    ? 'Updating...'
                    : 'Update Password',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _instructorSettingsCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: AdminDesign.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AdminColors.adminPrimarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: AdminColors.adminPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AdminColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 10.5,
                        height: 1.4,
                        color: AdminColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: AdminColors.adminBorder),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _instructorSettingsField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    VoidCallback? onToggleVisibility,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AdminColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          obscureText: obscureText,
          enabled: !_isSavingInstructorProfile &&
              !_isSavingInstructorPassword,
          decoration: InputDecoration(
            hintText: hintText,
            filled: true,
            fillColor: AdminColors.adminSurface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AdminColors.adminBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AdminColors.adminBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: AdminColors.adminPrimary,
                width: 1.5,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AdminColors.adminBorder),
            ),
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

  Widget _instructorSettingsInfoRow(String label, String value) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 430) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AdminColors.adminTextMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.adminText,
                ),
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 105,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AdminColors.adminTextMuted,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.adminText,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // =========================================================
  // FORMATTERS
  // =========================================================

  String _formatPickerDate(DateTime date) {
    return '${date.month}/'
        '${date.day}/'
        '${date.year}';
  }

  String _formatDateOnly(String value) {
    try {
      final date = DateTime.parse(value).toLocal();

      return '${date.month}/'
          '${date.day}/'
          '${date.year}';
    } catch (_) {
      return value;
    }
  }

  String _formatDateTime(String value) {
    try {
      final date = DateTime.parse(value).toLocal();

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

      final hour = date.hour == 0
          ? 12
          : date.hour > 12
          ? date.hour - 12
          : date.hour;

      final minute = date.minute.toString().padLeft(2, '0');

      final period = date.hour >= 12 ? 'PM' : 'AM';

      return '${months[date.month - 1]} '
          '${date.day}, '
          '${date.year} at '
          '$hour:$minute $period';
    } catch (_) {
      return value;
    }
  }

  // =========================================================
  // HELPERS
  // =========================================================

  DateTime? _tryParseDate(dynamic value) {
    if (value == null) return null;

    try {
      return DateTime.parse(value.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  TimeOfDay? _tryParseTime(dynamic value) {
    if (value == null) return null;

    final text = value.toString();
    final parts = text.split(':');

    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;

    return TimeOfDay(hour: hour, minute: minute);
  }

  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(value?.toString() ?? '');
  }

  String _formatBloomLevel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'REMEMBER':
        return 'Remember';
      case 'UNDERSTAND':
        return 'Understand';
      case 'APPLY':
        return 'Apply';
      case 'ANALYZE':
        return 'Analyze';
      case 'EVALUATE':
        return 'Evaluate';
      case 'CREATE':
        return 'Create';
      default:
        return value;
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),

        backgroundColor: isError ? AppColors.error : AppColors.primaryStart,
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textGray),

        const SizedBox(width: 7),

        Expanded(
          child: Text(
            text,

            style: const TextStyle(color: AppColors.textGray, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),

      child: Row(
        children: [
          SizedBox(
            width: 150,

            child: Text(
              title,

              style: const TextStyle(color: AppColors.textGray),
            ),
          ),

          Expanded(
            child: Text(
              value,

              style: const TextStyle(
                color: AppColors.textDark,

                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      height: 110,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(10),

        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),

      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              mainAxisAlignment: MainAxisAlignment.center,

              children: [
                Text(title, style: const TextStyle(color: AppColors.textGray)),

                const SizedBox(height: 7),

                Text(
                  value,

                  style: const TextStyle(
                    fontSize: 24,

                    fontWeight: FontWeight.bold,

                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),

          Icon(icon, size: 32, color: AppColors.primaryStart),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(10),

        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            title,

            style: const TextStyle(
              fontSize: 18,

              fontWeight: FontWeight.bold,

              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 16),

          child,
        ],
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(30),

      decoration: BoxDecoration(
        color: AppColors.background,

        borderRadius: BorderRadius.circular(8),
      ),

      child: Column(
        children: [
          Icon(icon, size: 38, color: AppColors.textGray),

          const SizedBox(height: 12),

          Text(
            title,

            style: const TextStyle(
              fontWeight: FontWeight.w600,

              color: AppColors.textDark,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            subtitle,

            textAlign: TextAlign.center,

            style: const TextStyle(color: AppColors.textGray, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // LOGOUT
  // =========================================================

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),

          content: const Text('Are you sure you want to logout?'),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },

              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,

      MaterialPageRoute(builder: (_) => const LoginScreen()),

      (route) => false,
    );
  }
}
