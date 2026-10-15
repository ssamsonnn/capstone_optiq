import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

/// Shared account section used by the different EvalSmart portals.
///
/// The section intentionally keeps identity fields read-only. The
/// recovery email and photo use separate save actions. Password changes
/// continue to use the existing authenticated API.
class AccountProfileSection extends StatefulWidget {
  final String token;
  final String fallbackUsername;
  final String roleLabel;
  final bool photoOnly;

  const AccountProfileSection({
    super.key,
    required this.token,
    required this.fallbackUsername,
    required this.roleLabel,
    this.photoOnly = false,
  });

  @override
  State<AccountProfileSection> createState() =>
      _AccountProfileSectionState();
}

class _AccountProfileSectionState extends State<AccountProfileSection> {
  final _emailController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  Map<String, dynamic>? _profile;
  bool _isLoadingProfile = true;
  bool _isEditingEmail = false;
  bool _isSavingEmail = false;
  bool _isSavingPassword = false;
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;
  Uint8List? _photoBytes;
  Uint8List? _pendingPhotoBytes;
  String? _pendingPhotoName;
  bool _isPickingPhoto = false;
  bool _isSavingPhoto = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await AuthService.getProfile(widget.token);

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _emailController.text = profile['recovery_email']?.toString().trim() ?? '';
      });
      await _loadProfilePhoto(profile);
    } catch (error) {
      if (!mounted) return;
      _showMessage(_cleanError(error), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  Future<void> _loadProfilePhoto(Map<String, dynamic> profile) async {
    if (profile['has_profile_photo'] != true) return;
    try {
      final bytes = await AuthService.getProfilePhoto(widget.token);
      if (!mounted) return;
      setState(() => _photoBytes = bytes);
    } catch (error) {
      if (mounted) _showMessage(_cleanError(error), isError: true);
    }
  }

  Future<void> _pickProfilePhoto() async {
    if (_isPickingPhoto || _isSavingPhoto) return;
    setState(() => _isPickingPhoto = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png'],
        allowMultiple: false,
        withData: true,
      );
      if (!mounted || result == null) return;
      final file = result.files.single;
      if (file.size > 2 * 1024 * 1024) {
        _showMessage('Photo must be 2 MB or smaller.', isError: true);
        return;
      }
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        _showMessage('Unable to read this photo. Choose another image.', isError: true);
        return;
      }
      setState(() {
        _pendingPhotoBytes = bytes;
        _pendingPhotoName = file.name;
      });
    } catch (error) {
      if (mounted) _showMessage(_cleanError(error), isError: true);
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  Future<void> _saveProfilePhoto() async {
    final bytes = _pendingPhotoBytes;
    final name = _pendingPhotoName;
    if (_isSavingPhoto || bytes == null || name == null) return;
    setState(() => _isSavingPhoto = true);
    try {
      final result = await AuthService.uploadProfilePhoto(widget.token, bytes, name);
      Uint8List? savedBytes;
      try {
        savedBytes = await AuthService.getProfilePhoto(widget.token);
      } catch (_) {
        // The upload already succeeded; use the selected preview until reload.
      }
      if (!mounted) return;
      setState(() {
        _photoBytes = savedBytes ?? bytes;
        _pendingPhotoBytes = null;
        _pendingPhotoName = null;
        _profile = {...?_profile, 'has_profile_photo': result['has_profile_photo']};
      });
      _showMessage('Profile photo updated successfully.');
    } catch (error) {
      if (mounted) _showMessage(_cleanError(error), isError: true);
    } finally {
      if (mounted) setState(() => _isSavingPhoto = false);
    }
  }

  Future<void> _saveRecoveryEmail() async {
    if (_isSavingEmail) return;
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage('Add your recovery email first.', isError: true);
      return;
    }

    final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailPattern.hasMatch(email)) {
      _showMessage('Enter a valid recovery email address.', isError: true);
      return;
    }

    setState(() {
      _isSavingEmail = true;
    });

    try {
      final result = await AuthService.updateRecoveryEmail(
        widget.token,
        email,
      );
      final updated = Map<String, dynamic>.from(result['user'] as Map);

      if (!mounted) return;

      setState(() {
        _profile = updated;
        _emailController.text = updated['recovery_email']?.toString() ?? email;
        _isEditingEmail = false;
      });

      _showMessage(
        'Recovery email saved successfully.',
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(_cleanError(error), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSavingEmail = false;
        });
      }
    }
  }

  Future<void> _changePassword() async {
    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      _showMessage('Complete all password fields.', isError: true);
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
      _showMessage('New passwords do not match.', isError: true);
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

      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _showMessage('Password changed successfully.');
    } catch (error) {
      if (!mounted) return;
      _showMessage(_cleanError(error), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSavingPassword = false;
        });
      }
    }
  }

  String get _username {
    final value = _profile?['username']?.toString().trim() ?? '';
    return value.isNotEmpty ? value : widget.fallbackUsername;
  }

  String get _fullName {
    final first = _profile?['first_name']?.toString().trim() ?? '';
    final last = _profile?['last_name']?.toString().trim() ?? '';
    final value = [first, last].where((part) => part.isNotEmpty).join(' ');
    return value.isNotEmpty ? value : _username;
  }

  String get _role {
    final raw = _profile?['role']?.toString().trim() ?? '';
    if (raw.isEmpty) return widget.roleLabel;

    const labels = {
      'ADMIN': 'Administrator',
      'OSAS': 'OSAS Admission Officer',
      'DEPT_HEAD': 'Department Head',
      'INSTRUCTOR': 'Instructor',
      'STUDENT': 'Student',
      'APPLICANT': 'Applicant',
    };

    return labels[raw] ?? widget.roleLabel;
  }

  String get _department {
    final code = _profile?['department_code']?.toString().trim() ?? '';
    final name = _profile?['department_name']?.toString().trim() ?? '';
    if (code.isNotEmpty && name.isNotEmpty) return '$code — $name';
    return name.isNotEmpty ? name : code;
  }

  String get _studentNumber =>
      _profile?['student_number']?.toString().trim() ?? '';

  String get _schoolEmail =>
      _profile?['school_email']?.toString().trim() ?? '';

  String get _accountEmail =>
      _profile?['email']?.toString().trim() ?? '';

  bool get _isApplicant => _profile?['role'] == 'APPLICANT';

  @override
  Widget build(BuildContext context) {
    if (_isLoadingProfile) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (widget.photoOnly) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProfileSummary(),
          const SizedBox(height: 18),
          _sectionCard(
            icon: Icons.badge_outlined,
            title: 'Edit Profile',
            subtitle: 'Your registered application details.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _readOnlyRow('Full Name', _fullName),
                const SizedBox(height: 18),
                _readOnlyRow('Registered Email (read-only)', _accountEmail),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProfileSummary(),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final personal = _buildPersonalInformation();
            final security = _buildPasswordSection();

            if (constraints.maxWidth < 820) {
              return Column(
                children: [
                  personal,
                  const SizedBox(height: 18),
                  security,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 11, child: personal),
                const SizedBox(width: 18),
                Expanded(flex: 9, child: security),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildProfileSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
        children: [
          _buildProfileAvatar(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.adminText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _role,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.adminTextMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _isPickingPhoto || _isSavingPhoto ? null : _pickProfilePhoto,
                icon: const Icon(Icons.add_a_photo_outlined, size: 17),
                label: Text(_isPickingPhoto ? 'Choosing...' : 'Change Photo'),
              ),
              if (_pendingPhotoBytes != null) ...[
                TextButton(
                  onPressed: _isSavingPhoto ? null : () {
                    setState(() {
                      _pendingPhotoBytes = null;
                      _pendingPhotoName = null;
                    });
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: _isPickingPhoto || _isSavingPhoto ? null : _saveProfilePhoto,
                  icon: _isSavingPhoto
                      ? const SizedBox(width: 15, height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined, size: 17),
                  label: Text(_isSavingPhoto ? 'Saving...' : 'Save Photo'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _pendingPhotoBytes == null
                ? 'JPG or PNG, up to 2 MB.'
                : 'Preview only. Select Save Photo to update your account.',
            style: const TextStyle(fontSize: 10.5, color: AppColors.adminTextMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileAvatar() {
    final bytes = _pendingPhotoBytes ?? _photoBytes;
    const placeholder = Icon(Icons.person_outline_rounded,
        color: AppColors.adminPrimary, size: 29);
    return Semantics(
      image: true,
      label: 'Profile photo',
      child: Container(
        width: 58,
        height: 58,
        decoration: const BoxDecoration(
            color: AppColors.adminPrimarySoft, shape: BoxShape.circle),
        child: ClipOval(
          child: bytes == null ? placeholder : Image.memory(
            bytes,
            width: 58,
            height: 58,
            fit: BoxFit.cover,
            cacheWidth: 174,
            errorBuilder: (_, __, ___) => placeholder,
          ),
        ),
      ),
    );
  }

  Widget _buildPersonalInformation() {
    return _sectionCard(
      icon: Icons.badge_outlined,
      title: 'Edit Profile',
      subtitle: 'Manage your recovery email and view your account details.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _readOnlyRow('Full Name', _fullName),
          const SizedBox(height: 18),
          _readOnlyRow('Account Email (read-only)', _accountEmail),
          if (!_isApplicant) ...[
            const SizedBox(height: 18),
            const Text(
              'RECOVERY EMAIL',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: AppColors.adminTextMuted,
              ),
            ),
            const SizedBox(height: 9),
            if (!_isEditingEmail) ...[
              _readOnlyRow(
                'Recovery Email',
                _emailController.text.trim().isEmpty
                    ? 'Not added yet'
                    : _emailController.text.trim(),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _isEditingEmail = true;
                  });
                },
                icon: Icon(
                  _emailController.text.trim().isEmpty
                      ? Icons.add_outlined
                      : Icons.edit_outlined,
                  size: 17,
                ),
                label: Text(
                  _emailController.text.trim().isEmpty
                      ? 'Add Your Recovery Email'
                      : 'Edit Recovery Email',
                ),
              ),
            ] else ...[
              TextField(
                controller: _emailController,
                enabled: !_isSavingEmail,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: _inputDecoration(
                  hintText: 'you@example.com',
                  prefixIcon: Icons.email_outlined,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'A reset link will be sent to this email only when you request one through Forgot Password on the login screen.',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.4,
                  color: AppColors.adminTextMuted,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: _isSavingEmail
                        ? null
                        : () {
                            setState(() {
                              _emailController.text =
                                  _profile?['recovery_email']?.toString() ?? '';
                              _isEditingEmail = false;
                            });
                          },
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isSavingEmail ? null : _saveRecoveryEmail,
                    icon: _isSavingEmail
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined, size: 17),
                    label: Text(_isSavingEmail ? 'Saving...' : 'Save Recovery Email'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
          ],
          const Text(
            'READ-ONLY ACCOUNT DETAILS',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppColors.adminTextMuted,
            ),
          ),
          const SizedBox(height: 9),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.adminSurfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.adminBorder),
            ),
            child: Column(
              children: [
                _readOnlyRow('Username', _username),
                _detailDivider(),
                _readOnlyRow('Role', _role),
                if (_department.isNotEmpty) ...[
                  _detailDivider(),
                  _readOnlyRow('Department', _department),
                ],
                if (_studentNumber.isNotEmpty) ...[
                  _detailDivider(),
                  _readOnlyRow('Student Number', _studentNumber),
                ],
                if (_schoolEmail.isNotEmpty) ...[
                  _detailDivider(),
                  _readOnlyRow('School Email', _schoolEmail),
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
                  'Your name, account email, username, role, department, and school records are managed by the school.',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: AppColors.adminTextMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordSection() {
    return _sectionCard(
      icon: Icons.lock_reset_rounded,
      title: 'Change Password',
      subtitle: 'Use your current password before setting a new one.',
      child: Column(
        children: [
          _passwordField(
            label: 'Current Password',
            controller: _currentPasswordController,
            hintText: 'Enter current password',
            visible: _showCurrentPassword,
            onToggle: () => setState(() {
              _showCurrentPassword = !_showCurrentPassword;
            }),
          ),
          const SizedBox(height: 15),
          _passwordField(
            label: 'New Password',
            controller: _newPasswordController,
            hintText: 'At least 8 characters',
            visible: _showNewPassword,
            onToggle: () => setState(() {
              _showNewPassword = !_showNewPassword;
            }),
          ),
          const SizedBox(height: 15),
          _passwordField(
            label: 'Confirm New Password',
            controller: _confirmPasswordController,
            hintText: 'Re-enter new password',
            visible: _showConfirmPassword,
            onToggle: () => setState(() {
              _showConfirmPassword = !_showConfirmPassword;
            }),
          ),
          const SizedBox(height: 10),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Your new password must contain at least 8 characters.',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.4,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSavingPassword ? null : _changePassword,
              icon: _isSavingPassword
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.lock_reset_outlined, size: 17),
              label: Text(
                _isSavingPassword ? 'Updating...' : 'Update Password',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.adminSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.adminPrimarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: AppColors.adminPrimary, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 10.5,
                        height: 1.35,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: AppColors.adminBorder),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _readOnlyRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.adminTextMuted,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.adminText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailDivider() => const Divider(
        height: 22,
        color: AppColors.adminBorder,
      );

  Widget _passwordField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    required bool visible,
    required VoidCallback onToggle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          obscureText: !visible,
          decoration: _inputDecoration(hintText: hintText).copyWith(
            suffixIcon: IconButton(
              onPressed: onToggle,
              icon: Icon(
                visible
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 11.5,
        color: AppColors.adminTextMuted,
      ),
      prefixIcon: prefixIcon == null
          ? null
          : Icon(
              prefixIcon,
              size: 18,
              color: AppColors.adminTextMuted,
            ),
      filled: true,
      fillColor: AppColors.adminSurfaceMuted,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.adminBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.adminBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.adminPrimary,
          width: 1.2,
        ),
      ),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? AppColors.adminDanger : AppColors.adminSuccess,
      ),
    );
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
