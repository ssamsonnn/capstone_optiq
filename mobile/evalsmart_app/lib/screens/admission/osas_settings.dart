import 'package:evalsmart_app/screens/auth/login.dart';
import 'osas_design.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/widgets/account_profile_section.dart';

class OsasSettingsScreen extends StatefulWidget {
  final String username;
  final String token;

  const OsasSettingsScreen({
    super.key,
    required this.username,
    required this.token,
  });

  @override
  State<OsasSettingsScreen> createState() => _OsasSettingsScreenState();
}

class _OsasSettingsScreenState extends State<OsasSettingsScreen> {
  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  final _usernameController = TextEditingController();

  final _schoolNameController = TextEditingController();
  final _campusNameController = TextEditingController();
  final _academicYearController = TextEditingController();
  final _accentColorController = TextEditingController();
  final _footerTextController = TextEditingController();

  Uint8List? _selectedLogoBytes;
  String? _selectedLogoName;
  String? _currentLogoUrl;
  bool _removeLogo = false;
  bool _isLoadingBranding = true;
  bool _isSavingBranding = false;

  final _emailController = TextEditingController();

  final _currentPasswordController = TextEditingController();

  final _newPasswordController = TextEditingController();

  final _confirmPasswordController = TextEditingController();

  Map<String, dynamic>? _profile;

  bool _isLoading = true;
  bool _isEditingProfile = false;
  bool _isSavingProfile = false;

  bool _isSavingPassword = false;
  bool _showPasswords = false;

  @override
  void initState() {
    super.initState();

    _loadProfile();
    _loadSchoolBranding();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();

    _currentPasswordController.dispose();

    _newPasswordController.dispose();

    _confirmPasswordController.dispose();

    _schoolNameController.dispose();
    _campusNameController.dispose();
    _academicYearController.dispose();
    _accentColorController.dispose();
    _footerTextController.dispose();

    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await AuthService.getProfile(widget.token);

      if (!mounted) return;

      setState(() {
        _profile = profile;

        _usernameController.text =
            profile['username']?.toString() ?? widget.username;

        _emailController.text = profile['email']?.toString() ?? '';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _usernameController.text = widget.username;

        _emailController.text = '';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadSchoolBranding() async {
    try {
      final branding = await AuthService.getSchoolBranding(widget.token);

      if (!mounted) return;

      setState(() {
        _schoolNameController.text =
            branding['school_name']?.toString() ?? '';
        _campusNameController.text =
            branding['campus_name']?.toString() ?? '';
        _academicYearController.text =
            branding['academic_year']?.toString() ?? '';
        _accentColorController.text =
            branding['accent_color']?.toString() ?? '#7A0019';
        _footerTextController.text =
            branding['footer_text']?.toString() ??
            'EvalSmart OMR-Based Examination System';
        _currentLogoUrl = branding['logo_url']?.toString();
        _selectedLogoBytes = null;
        _selectedLogoName = null;
        _removeLogo = false;
      });
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        'Failed to load school branding: '
        '${e.toString().replaceFirst('Exception: ', '')}',
        true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingBranding = false;
        });
      }
    }
  }

  Future<void> _pickSchoolLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.single;
    final bytes = file.bytes;

    if (bytes == null) {
      _showMessage('Unable to read the selected logo.', true);
      return;
    }

    if (bytes.length > 2 * 1024 * 1024) {
      _showMessage('Logo must not exceed 2 MB.', true);
      return;
    }

    if (!mounted) return;

    setState(() {
      _selectedLogoBytes = bytes;
      _selectedLogoName = file.name;
      _removeLogo = false;
    });
  }

  void _clearSchoolLogo() {
    setState(() {
      _selectedLogoBytes = null;
      _selectedLogoName = null;
      _removeLogo = true;
    });
  }

  String? _normalizeHexColor(String raw) {
    var value = raw.trim().toUpperCase();

    if (value.isEmpty) {
      return null;
    }

    if (!value.startsWith('#')) {
      value = '#$value';
    }

    if (!RegExp(r'^#[0-9A-F]{6}$').hasMatch(value)) {
      return null;
    }

    return value;
  }

  Color _colorFromHex(String raw) {
    final value = _normalizeHexColor(raw) ?? '#7A0019';
    return Color(int.parse('FF${value.substring(1)}', radix: 16));
  }

  Future<void> _saveSchoolBranding() async {
    final schoolName = _schoolNameController.text.trim();
    final campusName = _campusNameController.text.trim();
    final academicYear = _academicYearController.text.trim();
    final footerText = _footerTextController.text.trim();
    final accentColor = _normalizeHexColor(_accentColorController.text);

    if (schoolName.isEmpty) {
      _showMessage('School name is required.', true);
      return;
    }

    if (accentColor == null) {
      _showMessage('Accent color must use #RRGGBB format.', true);
      return;
    }

    setState(() {
      _isSavingBranding = true;
    });

    try {
      final updated = await AuthService.updateSchoolBranding(
        widget.token,
        schoolName: schoolName,
        campusName: campusName,
        academicYear: academicYear,
        accentColor: accentColor,
        footerText: footerText,
        logoBytes: _selectedLogoBytes,
        logoFileName: _selectedLogoName,
        removeLogo: _removeLogo,
      );

      if (!mounted) return;

      setState(() {
        _schoolNameController.text =
            updated['school_name']?.toString() ?? schoolName;
        _campusNameController.text =
            updated['campus_name']?.toString() ?? campusName;
        _academicYearController.text =
            updated['academic_year']?.toString() ?? academicYear;
        _accentColorController.text =
            updated['accent_color']?.toString() ?? accentColor;
        _footerTextController.text =
            updated['footer_text']?.toString() ?? footerText;
        _currentLogoUrl = updated['logo_url']?.toString();
        _selectedLogoBytes = null;
        _selectedLogoName = null;
        _removeLogo = false;
      });

      _showMessage('School branding saved successfully.', false);
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingBranding = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    final username = _usernameController.text.trim();

    final email = _emailController.text.trim();

    if (username.isEmpty) {
      _showMessage('Username is required.', true);

      return;
    }

    if (email.isEmpty) {
      _showMessage('Email is required.', true);

      return;
    }

    setState(() {
      _isSavingProfile = true;
    });

    try {
      final updatedProfile = await AuthService.updateProfile(
        widget.token,
        username,
        email,
      );

      if (!mounted) return;

      setState(() {
        _profile = updatedProfile;

        _usernameController.text =
            updatedProfile['username']?.toString() ?? username;

        _emailController.text = updatedProfile['email']?.toString() ?? email;

        _isEditingProfile = false;
      });

      _showMessage('Profile updated successfully.', false);
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''), true);
    } finally {
      if (mounted) {
        setState(() {
          _isSavingProfile = false;
        });
      }
    }
  }

  void _cancelEdit() {
    setState(() {
      _usernameController.text =
          _profile?['username']?.toString() ?? widget.username;

      _emailController.text = _profile?['email']?.toString() ?? '';

      _isEditingProfile = false;
    });
  }

  Future<void> _changePassword() async {
    final currentPassword = _currentPasswordController.text.trim();

    final newPassword = _newPasswordController.text.trim();

    final confirmPassword = _confirmPasswordController.text.trim();

    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      _showMessage('Please complete all password fields.', true);

      return;
    }

    if (newPassword.length < 8) {
      _showMessage('New password must be at least 8 characters.', true);

      return;
    }

    if (newPassword != confirmPassword) {
      _showMessage('New passwords do not match.', true);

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

      _showMessage('Password changed. Please sign in again.', false);
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''), true);
    } finally {
      if (mounted) {
        setState(() {
          _isSavingPassword = false;
        });
      }
    }
  }

  void _showMessage(String message, bool isError) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.adminDanger : AppColors.adminSuccess,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final username = _profile?['username']?.toString() ?? widget.username;

    final email = _profile?['email']?.toString() ?? '-';

    final isMobile = MediaQuery.of(context).size.width < 700;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 18 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OsasPageHeading(title: 'Account Settings', subtitle: 'Manage your profile, security and school branding.'),

          const SizedBox(height: 24),

          AccountProfileSection(
            token: widget.token,
            fallbackUsername: widget.username,
            roleLabel: 'OSAS Admission Officer',
          ),

          if (!_isMobilePlatform) ...[
            const SizedBox(height: 14),
            _settingsCard(
              title: 'School Branding',
              subtitle:
                  'Used automatically on admission questionnaires and OMR answer sheets.',
              icon: Icons.apartment_outlined,
              child: _isLoadingBranding
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(
                                 child: CircularProgressIndicator(
                                   color: AppColors.adminPrimary,
                                 ),
                               ),
                    )
                  : _buildSchoolBranding(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSchoolBranding() {
    final accentColor = _colorFromHex(_accentColorController.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLogoPreview(accentColor),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Institution Logo',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isSavingBranding ? null : _pickSchoolLogo,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.adminPrimary,
                          side: const BorderSide(
                            color: AppColors.adminBorder,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.upload_file_outlined, size: 17),
                        label: Text(
                          _selectedLogoName == null
                              ? 'Choose Logo'
                              : 'Replace Logo',
                        ),
                      ),
                      if (_selectedLogoBytes != null ||
                          (!_removeLogo &&
                              (_currentLogoUrl?.isNotEmpty ?? false)))
                        TextButton.icon(
                          onPressed:
                              _isSavingBranding ? null : _clearSchoolLogo,
                          icon: const Icon(Icons.delete_outline, size: 17),
                          label: const Text('Remove'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'PNG, JPG, or JPEG. Maximum 2 MB. The logo is shown on generated exam documents.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.adminTextMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),
        const Divider(height: 1, color: Color(0xFFEEF0F4)),
        const SizedBox(height: 20),

        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 720;

            final schoolNameField = _brandingField(
              label: 'School Name',
              controller: _schoolNameController,
              hintText: 'University or school name',
            );

            final campusField = _brandingField(
              label: 'Campus / Location',
              controller: _campusNameController,
              hintText: 'Example: Lucena City',
            );

            if (compact) {
              return Column(
                children: [
                  schoolNameField,
                  const SizedBox(height: 16),
                  campusField,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: schoolNameField),
                const SizedBox(width: 16),
                Expanded(child: campusField),
              ],
            );
          },
        ),

        const SizedBox(height: 16),

        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 720;

            final academicField = _brandingField(
              label: 'Academic Year',
              controller: _academicYearController,
              hintText: 'Example: Academic Year 2026-2027',
            );

            final colorField = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paper Accent Color',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 7),
                TextField(
                  controller: _accentColorController,
                  enabled: !_isSavingBranding,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setState(() {}),
                  decoration: _fieldDecoration(
                    hintText: '#7A0019',
                  ).copyWith(
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: _colorFromHex(_accentColorController.text),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: AppColors.adminBorder,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: const [
                    '#7A0019',
                    '#1B2559',
                    '#0057B8',
                    '#006B54',
                    '#6A1B9A',
                  ].map((hex) {
                    return _BrandColorPreset(
                      hex: hex,
                      selected:
                          _normalizeHexColor(_accentColorController.text) ==
                          hex,
                      onTap: _isSavingBranding
                          ? null
                          : () {
                              setState(() {
                                _accentColorController.text = hex;
                              });
                            },
                    );
                  }).toList(),
                ),
              ],
            );

            if (compact) {
              return Column(
                children: [
                  academicField,
                  const SizedBox(height: 16),
                  colorField,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: academicField),
                const SizedBox(width: 16),
                Expanded(child: colorField),
              ],
            );
          },
        ),

        const SizedBox(height: 16),
        _brandingField(
          label: 'Footer Text',
          controller: _footerTextController,
          hintText: 'Example: EvalSmart OMR-Based Examination System',
        ),

        const SizedBox(height: 20),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.06),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.18),
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 42,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _schoolNameController.text.trim().isEmpty
                          ? 'School Name Preview'
                          : _schoolNameController.text.trim(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'This branding will be applied automatically to newly generated admission papers.',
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
        ),

        const SizedBox(height: 20),

        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: _isSavingBranding ? null : _saveSchoolBranding,
            icon: _isSavingBranding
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
              _isSavingBranding ? 'Saving...' : 'Save School Branding',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _brandingField({
    required String label,
    required TextEditingController controller,
    required String hintText,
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
          enabled: !_isSavingBranding,
          onChanged: (_) => setState(() {}),
          decoration: _fieldDecoration(hintText: hintText),
        ),
      ],
    );
  }

  Widget _buildLogoPreview(Color accentColor) {
    Widget child;

    if (_removeLogo) {
      child = const Icon(
        Icons.apartment_outlined,
        size: 38,
        color: AppColors.adminTextMuted,
      );
    } else if (_selectedLogoBytes != null) {
      child = Image.memory(
        _selectedLogoBytes!,
        fit: BoxFit.contain,
      );
    } else if (_currentLogoUrl != null && _currentLogoUrl!.isNotEmpty) {
      child = Image.network(
        _currentLogoUrl!,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.broken_image_outlined,
          size: 34,
          color: AppColors.adminTextMuted,
        ),
      );
    } else {
      child = const Icon(
        Icons.apartment_outlined,
        size: 38,
        color: AppColors.adminTextMuted,
      );
    }

    return Container(
      width: 96,
      height: 96,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.04),
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }

  Widget _buildProfileInformation(String username, String email) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoRow('Username', username),

        const Divider(height: 32, color: Color(0xFFEEF0F4)),

        _infoRow('Email Address', email),

        const Divider(height: 32, color: Color(0xFFEEF0F4)),

        _infoRow('Role', 'Admission Officer'),

        const SizedBox(height: 24),

        OutlinedButton.icon(
          onPressed: () {
            setState(() {
              _usernameController.text =
                  _profile?['username']?.toString() ?? widget.username;

              _emailController.text = _profile?['email']?.toString() ?? '';

              _isEditingProfile = true;
            });
          },
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Edit Profile'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.adminPrimary,
            side: const BorderSide(
              color: AppColors.adminBorder,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditProfile() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Username',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.adminTextMuted,
          ),
        ),

        const SizedBox(height: 7),

        TextField(
          controller: _usernameController,
          decoration: _fieldDecoration(hintText: 'Enter username'),
        ),

        const SizedBox(height: 16),

        const Text(
          'Email Address',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.adminTextMuted,
          ),
        ),

        const SizedBox(height: 7),

        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: _fieldDecoration(hintText: 'Enter email address'),
        ),

        const SizedBox(height: 16),

        const Text(
          'Role',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.adminTextMuted,
          ),
        ),

        const SizedBox(height: 7),

        TextFormField(
          initialValue: 'Admission Officer',
          enabled: false,
          decoration: _fieldDecoration(
            hintText: 'Admission Officer',
            disabled: true,
          ),
        ),

        const SizedBox(height: 22),

        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            TextButton(
              onPressed: _isSavingProfile ? null : _cancelEdit,
              child: const Text('Cancel'),
            ),

            ElevatedButton.icon(
              onPressed: _isSavingProfile ? null : _saveProfile,
              icon: _isSavingProfile
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check, size: 16),
              label: Text(_isSavingProfile ? 'Saving...' : 'Save Changes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChangePassword() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Current Password',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.adminTextMuted,
          ),
        ),

        const SizedBox(height: 7),

        _passwordField(_currentPasswordController, 'Enter current password'),

        const SizedBox(height: 16),

        const Text(
          'New Password',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.adminTextMuted,
          ),
        ),

        const SizedBox(height: 7),

        _passwordField(_newPasswordController, 'Enter new password'),

        const SizedBox(height: 16),

        const Text(
          'Confirm New Password',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.adminTextMuted,
          ),
        ),

        const SizedBox(height: 7),

        _passwordField(_confirmPasswordController, 'Confirm new password'),

        const SizedBox(height: 12),

        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            setState(() {
              _showPasswords = !_showPasswords;
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _showPasswords,
                    activeColor: AppColors.adminPrimary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (value) {
                      setState(() {
                        _showPasswords = value ?? false;
                      });
                    },
                  ),
                ),

                const SizedBox(width: 8),

                const Text(
                  'Show passwords',
                  style: TextStyle(fontSize: 11, color: AppColors.adminTextMuted),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 22),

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
                : const Icon(Icons.lock_reset_outlined, size: 16),
            label: Text(_isSavingPassword ? 'Updating...' : 'Update Password'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _settingsCard({required String title, required String subtitle,
    required IconData icon, required Widget child}) {
    return OsasPanel(title: title, subtitle: subtitle,
      action: Icon(icon, color: AppColors.adminPrimary, size: 22), child: child);
  }

  Widget _infoRow(String label, String value) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.adminTextMuted),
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
          width: 130,
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.adminTextMuted),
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
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    bool disabled = false,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 12, color: AppColors.adminTextMuted),
      filled: true,
      fillColor:
          disabled ? AppColors.adminSurfaceMuted : AppColors.adminSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE1E4EA)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE1E4EA)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.adminPrimary, width: 1.2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFFE6E9EF)),
      ),
    );
  }

  Widget _passwordField(TextEditingController controller, String hintText) {
    return TextField(
      controller: controller,
      obscureText: !_showPasswords,
      decoration: _fieldDecoration(hintText: hintText).copyWith(
        suffixIcon: IconButton(
          onPressed: () {
            setState(() {
              _showPasswords = !_showPasswords;
            });
          },
          icon: Icon(
            _showPasswords
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 18,
            color: AppColors.adminTextMuted,
          ),
        ),
      ),
    );
  }
}


class _BrandColorPreset extends StatelessWidget {
  final String hex;
  final bool selected;
  final VoidCallback? onTap;

  const _BrandColorPreset({
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  Color get color => Color(
    int.parse('FF${hex.substring(1)}', radix: 16),
  );

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 31,
        height: 31,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.adminPrimary : AppColors.adminBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}
