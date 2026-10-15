import 'package:flutter/material.dart';

import 'package:evalsmart_app/screens/applicant/applicant_dashboard.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/services/ph_location_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
  });

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState
    extends State<RegisterScreen> {
  final _usernameController =
      TextEditingController();

  final _firstNameController =
      TextEditingController();

  final _middleNameController =
      TextEditingController();

  final _lastNameController =
      TextEditingController();

  final _suffixController =
      TextEditingController();

  final _emailController =
      TextEditingController();

  final _passwordController =
      TextEditingController();

  final _confirmPasswordController =
      TextEditingController();

  final _birthDateController =
      TextEditingController();

  final _birthPlaceController =
      TextEditingController();

  final _nationalityController =
      TextEditingController(
    text: 'Filipino',
  );

  final _mobileNumberController =
      TextEditingController();

  final _addressLineController =
      TextEditingController();

  final _barangayController =
      TextEditingController();

  final _cityMunicipalityController =
      TextEditingController();

  final _provinceController =
      TextEditingController();

  final _postalCodeController =
      TextEditingController();

  final _lrnController =
      TextEditingController();

  final _lastSchoolController =
      TextEditingController();

  final _lastSchoolAddressController =
      TextEditingController();

  final _yearGraduatedController =
      TextEditingController();

  final _guardianNameController =
      TextEditingController();

  final _guardianRelationshipController =
      TextEditingController();

  final _guardianContactController =
      TextEditingController();

  final _guardianEmailController =
      TextEditingController();

  int _currentStep = 0;

  DateTime? _birthDate;

  String _sex = 'MALE';
  String _civilStatus = 'SINGLE';
  String _applicantType = 'FRESHMAN';
  String _guardianRelationship = 'Mother';

  List<PhLocationItem> _regions = const [];

  List<PhLocationItem> _addressProvinces = const [];
  List<PhLocationItem> _addressCities = const [];
  List<PhLocationItem> _addressBarangays = const [];
  PhLocationItem? _selectedAddressRegion;
  PhLocationItem? _selectedAddressProvince;
  PhLocationItem? _selectedAddressCity;
  PhLocationItem? _selectedAddressBarangay;

  bool _isLoadingRegions = false;
  bool _isLoadingAddressProvinces = false;
  bool _isLoadingAddressCities = false;
  bool _isLoadingAddressBarangays = false;
  String? _locationError;

  bool _isLoading = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;

  String? _errorMessage;

  static const _primaryMaroon =
      AppColors.adminPrimary;

  static const _primaryDark =
      AppColors.adminPrimaryDark;

  static const _softMaroon =
      AppColors.adminPrimarySoft;

  static const _textDark =
      AppColors.adminText;

  static const _textMuted =
      AppColors.adminTextMuted;

  static const _border =
      AppColors.adminBorder;

  final List<_RegisterStepData> _steps =
      const [
    _RegisterStepData(
      title: 'Account',
      subtitle:
          'Create your applicant login.',
      icon: Icons.lock_outline_rounded,
    ),
    _RegisterStepData(
      title: 'Personal Details',
      subtitle:
          'Tell us about yourself.',
      icon: Icons.person_outline_rounded,
    ),
    _RegisterStepData(
      title: 'Contact & Address',
      subtitle:
          'Add your current contact information.',
      icon: Icons.location_on_outlined,
    ),
    _RegisterStepData(
      title: 'Education & Guardian',
      subtitle:
          'Complete your applicant background.',
      icon: Icons.school_outlined,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _guardianRelationshipController.text = _guardianRelationship;
    _loadRegions();
  }

  Future<void> _loadRegions() async {
    setState(() {
      _isLoadingRegions = true;
      _locationError = null;
    });

    try {
      final regions = await PhLocationService.getRegions();
      if (!mounted) return;
      setState(() {
        _regions = regions;
        _isLoadingRegions = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingRegions = false;
        _locationError = _cleanException(error);
      });
    }
  }

  Future<void> _selectAddressRegion(PhLocationItem? region) async {
    if (region == null) return;

    setState(() {
      _selectedAddressRegion = region;
      _selectedAddressProvince = null;
      _selectedAddressCity = null;
      _selectedAddressBarangay = null;
      _addressProvinces = const [];
      _addressCities = const [];
      _addressBarangays = const [];
      _provinceController.clear();
      _cityMunicipalityController.clear();
      _barangayController.clear();
      _isLoadingAddressProvinces = true;
      _locationError = null;
    });

    try {
      final provinces = await PhLocationService.getProvinces(region.code);
      if (!mounted || _selectedAddressRegion?.code != region.code) return;

      if (provinces.isEmpty) {
        setState(() {
          _addressProvinces = const [];
          _provinceController.text = region.name;
          _isLoadingAddressProvinces = false;
          _isLoadingAddressCities = true;
        });

        final cities =
            await PhLocationService.getCitiesMunicipalitiesByRegion(region.code);
        if (!mounted || _selectedAddressRegion?.code != region.code) return;
        setState(() {
          _addressCities = cities;
          _isLoadingAddressCities = false;
        });
      } else {
        setState(() {
          _addressProvinces = provinces;
          _isLoadingAddressProvinces = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingAddressProvinces = false;
        _isLoadingAddressCities = false;
        _locationError = _cleanException(error);
      });
    }
  }

  Future<void> _selectAddressProvince(PhLocationItem? province) async {
    if (province == null) return;

    setState(() {
      _selectedAddressProvince = province;
      _selectedAddressCity = null;
      _selectedAddressBarangay = null;
      _addressCities = const [];
      _addressBarangays = const [];
      _provinceController.text = province.name;
      _cityMunicipalityController.clear();
      _barangayController.clear();
      _isLoadingAddressCities = true;
      _locationError = null;
    });

    try {
      final cities =
          await PhLocationService.getCitiesMunicipalitiesByProvince(
        province.code,
      );
      if (!mounted || _selectedAddressProvince?.code != province.code) return;
      setState(() {
        _addressCities = cities;
        _isLoadingAddressCities = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingAddressCities = false;
        _locationError = _cleanException(error);
      });
    }
  }

  Future<void> _selectAddressCity(PhLocationItem? city) async {
    if (city == null) return;

    setState(() {
      _selectedAddressCity = city;
      _selectedAddressBarangay = null;
      _addressBarangays = const [];
      _cityMunicipalityController.text = city.name;
      _barangayController.clear();
      _isLoadingAddressBarangays = true;
      _locationError = null;
    });

    try {
      final barangays = await PhLocationService.getBarangays(city.code);
      if (!mounted || _selectedAddressCity?.code != city.code) return;
      setState(() {
        _addressBarangays = barangays;
        _isLoadingAddressBarangays = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingAddressBarangays = false;
        _locationError = _cleanException(error);
      });
    }
  }

  void _selectAddressBarangay(PhLocationItem? barangay) {
    if (barangay == null) return;

    setState(() {
      _selectedAddressBarangay = barangay;
      _barangayController.text = barangay.name;
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    _suffixController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _birthDateController.dispose();
    _birthPlaceController.dispose();
    _nationalityController.dispose();
    _mobileNumberController.dispose();
    _addressLineController.dispose();
    _barangayController.dispose();
    _cityMunicipalityController.dispose();
    _provinceController.dispose();
    _postalCodeController.dispose();
    _lrnController.dispose();
    _lastSchoolController.dispose();
    _lastSchoolAddressController.dispose();
    _yearGraduatedController.dispose();
    _guardianNameController.dispose();
    _guardianRelationshipController.dispose();
    _guardianContactController.dispose();
    _guardianEmailController.dispose();

    super.dispose();
  }

  bool _isValidEmail(
    String value,
  ) {
    final email = value.trim();

    return RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(email);
  }

  bool _isValidPhone(
    String value,
  ) {
    final normalized = value
        .replaceAll(' ', '')
        .replaceAll('-', '')
        .replaceAll('(', '')
        .replaceAll(')', '');

    return RegExp(
      r'^\+?\d{10,15}$',
    ).hasMatch(normalized);
  }

  void _setError(
    String message,
  ) {
    setState(() {
      _errorMessage = message;
    });
  }

  bool _validateCurrentStep() {
    final username =
        _usernameController.text.trim();

    final firstName =
        _firstNameController.text.trim();

    final lastName =
        _lastNameController.text.trim();

    final email =
        _emailController.text.trim();

    final password =
        _passwordController.text;

    final confirmPassword =
        _confirmPasswordController.text;

    switch (_currentStep) {
      case 0:
        if (username.isEmpty ||
            email.isEmpty ||
            password.isEmpty ||
            confirmPassword.isEmpty) {
          _setError(
            'Please complete all account fields.',
          );
          return false;
        }

        if (username.length < 4) {
          _setError(
            'Username must be at least 4 characters.',
          );
          return false;
        }

        if (!_isValidEmail(email)) {
          _setError(
            'Enter a valid personal email address.',
          );
          return false;
        }

        if (password.length < 8) {
          _setError(
            'Password must be at least 8 characters.',
          );
          return false;
        }

        if (password != confirmPassword) {
          _setError(
            'Password and confirm password do not match.',
          );
          return false;
        }

        break;

      case 1:
        if (firstName.isEmpty ||
            lastName.isEmpty ||
            _birthDate == null ||
            _birthPlaceController.text
                .trim()
                .isEmpty ||
            _nationalityController.text
                .trim()
                .isEmpty) {
          _setError(
            'Please complete all required personal details.',
          );
          return false;
        }

        break;

      case 2:
        if (_mobileNumberController.text
                .trim()
                .isEmpty ||
            _addressLineController.text
                .trim()
                .isEmpty ||
            _barangayController.text
                .trim()
                .isEmpty ||
            _cityMunicipalityController.text
                .trim()
                .isEmpty ||
            _provinceController.text
                .trim()
                .isEmpty ||
            _postalCodeController.text
                .trim()
                .isEmpty) {
          _setError(
            'Please complete your contact and address information.',
          );
          return false;
        }

        if (!_isValidPhone(
          _mobileNumberController.text,
        )) {
          _setError(
            'Enter a valid mobile number.',
          );
          return false;
        }

        break;

      case 3:
        if (_lastSchoolController.text
                .trim()
                .isEmpty ||
            _yearGraduatedController.text
                .trim()
                .isEmpty ||
            _guardianNameController.text
                .trim()
                .isEmpty ||
            _guardianRelationshipController
                .text
                .trim()
                .isEmpty ||
            _guardianContactController.text
                .trim()
                .isEmpty) {
          _setError(
            'Please complete your education and guardian details.',
          );
          return false;
        }

        if (!_isValidPhone(
          _guardianContactController.text,
        )) {
          _setError(
            'Enter a valid guardian contact number.',
          );
          return false;
        }

        final guardianEmail =
            _guardianEmailController.text.trim();

        if (guardianEmail.isNotEmpty &&
            !_isValidEmail(
              guardianEmail,
            )) {
          _setError(
            'Enter a valid guardian email address.',
          );
          return false;
        }

        break;
    }

    setState(() {
      _errorMessage = null;
    });

    return true;
  }

  void _nextStep() {
    if (!_validateCurrentStep()) {
      return;
    }

    if (_currentStep <
        _steps.length - 1) {
      setState(() {
        _currentStep++;
        _errorMessage = null;
      });
    }
  }

  void _previousStep() {
    if (_currentStep == 0) {
      Navigator.maybePop(context);
      return;
    }

    setState(() {
      _currentStep--;
      _errorMessage = null;
    });
  }

  String _formatDate(
    DateTime value,
  ) {
    final month =
        value.month.toString().padLeft(
              2,
              '0',
            );

    final day =
        value.day.toString().padLeft(
              2,
              '0',
            );

    return '${value.year}-$month-$day';
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();

    final picked =
        await showDatePicker(
      context: context,
      initialDate:
          _birthDate ??
          DateTime(
            now.year - 18,
            now.month,
            now.day,
          ),
      firstDate: DateTime(1940),
      lastDate: now,
      helpText: 'Select birth date',
    );

    if (picked == null) {
      return;
    }

    setState(() {
      _birthDate = picked;
      _birthDateController.text =
          _formatDate(picked);
    });
  }

  String _cleanException(
    Object error,
  ) {
    var message = error.toString();

    if (message.startsWith(
      'Exception: ',
    )) {
      message = message.substring(
        'Exception: '.length,
      );
    }

    return message
        .replaceAll(
          'non_field_errors:',
          '',
        )
        .trim();
  }

  Future<void> _handleRegister() async {
    if (!_validateCurrentStep()) {
      return;
    }

    if (_birthDate == null) {
      _setError(
        'Birth date is required.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final username =
          _usernameController.text.trim();

      final password =
          _passwordController.text;

      await AuthService.register(
        username: username,
        firstName:
            _firstNameController.text
                .trim(),
        middleName:
            _middleNameController.text
                .trim(),
        lastName:
            _lastNameController.text
                .trim(),
        suffix:
            _suffixController.text.trim(),
        email:
            _emailController.text
                .trim()
                .toLowerCase(),
        password: password,
        birthDate:
            _formatDate(_birthDate!),
        birthPlace:
            _birthPlaceController.text
                .trim(),
        sex: _sex,
        civilStatus: _civilStatus,
        nationality:
            _nationalityController.text
                .trim(),
        mobileNumber:
            _mobileNumberController.text
                .trim(),
        addressLine:
            _addressLineController.text
                .trim(),
        barangay:
            _barangayController.text
                .trim(),
        cityMunicipality:
            _cityMunicipalityController
                .text
                .trim(),
        province:
            _provinceController.text
                .trim(),
        postalCode:
            _postalCodeController.text
                .trim(),
        applicantType:
            _applicantType,
        lrn:
            _lrnController.text.trim(),
        lastSchoolAttended:
            _lastSchoolController.text
                .trim(),
        lastSchoolAddress:
            _lastSchoolAddressController
                .text
                .trim(),
        yearGraduated:
            _yearGraduatedController.text
                .trim(),
        guardianName:
            _guardianNameController.text
                .trim(),
        guardianRelationship:
            _guardianRelationshipController
                .text
                .trim(),
        guardianContactNumber:
            _guardianContactController.text
                .trim(),
        guardianEmail:
            _guardianEmailController.text
                .trim()
                .toLowerCase(),
      );

      final loginResult =
          await AuthService.login(
        username,
        password,
      );

      if (!mounted) {
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (
            context,
          ) =>
              ApplicantDashboard(
            username:
                loginResult[
                  'username'
                ],
            token:
                loginResult[
                  'access'
                ],
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage =
            _cleanException(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor:
          AppColors.adminBackground,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (
            context,
            constraints,
          ) {
            final isMobile =
                constraints.maxWidth <
                    820;

            if (isMobile) {
              return _buildMobileLayout();
            }

            return _buildDesktopLayout();
          },
        ),
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        SizedBox(
          width: 340,
          child: _buildSidePanel(
            compact: false,
          ),
        ),
        Expanded(
          child:
              _buildRegistrationContent(
            horizontalPadding: 48,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildSidePanel(
          compact: true,
        ),
        Expanded(
          child:
              _buildRegistrationContent(
            horizontalPadding: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildSidePanel({
    required bool compact,
  }) {
    if (compact) {
      return Container(
        width: double.infinity,
        padding:
            const EdgeInsets.fromLTRB(
          20,
          16,
          20,
          16,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _primaryDark,
              _primaryMaroon,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            _brandMark(
              size: 40,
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
                  const Text(
                    'EvalSmart Admission',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                  const SizedBox(
                    height: 2,
                  ),
                  Text(
                    'Step ${_currentStep + 1} of ${_steps.length} • ${_steps[_currentStep].title}',
                    style:
                        const TextStyle(
                      color:
                          Color(
                        0xFF9FD9FF,
                      ),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              _steps[_currentStep].icon,
              color: Colors.white,
              size: 22,
            ),
          ],
        ),
      );
    }

    return Container(
      height: double.infinity,
      padding:
          const EdgeInsets.fromLTRB(
        34,
        38,
        34,
        34,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _primaryDark,
            _primaryMaroon,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _brandMark(
                size: 48,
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
                      style:
                          TextStyle(
                        color:
                            Colors.white,
                        fontSize: 22,
                        fontWeight:
                            FontWeight
                                .w800,
                      ),
                    ),
                    SizedBox(
                      height: 2,
                    ),
                    Text(
                      'Admission Portal',
                      style:
                          TextStyle(
                        color:
                            Color(
                          0xFF9FD9FF,
                        ),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 42,
          ),
          const Text(
            'Start your application',
            style: TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight:
                  FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(
            height: 10,
          ),
          const Text(
            'Complete your applicant profile once. Your information will stay connected to your admission record.',
            style: TextStyle(
              color: Color(
                0xFF9FD9FF,
              ),
              fontSize: 12,
              height: 1.6,
            ),
          ),
          const SizedBox(
            height: 36,
          ),
          ...List.generate(
            _steps.length,
            (
              index,
            ) =>
                _sideStepItem(
              index,
            ),
          ),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.all(
              14,
            ),
            decoration:
                BoxDecoration(
              color: Colors.white
                  .withValues(
                alpha: 0.08,
              ),
              borderRadius:
                  BorderRadius.circular(
                12,
              ),
              border: Border.all(
                color: Colors.white
                    .withValues(
                  alpha: 0.12,
                ),
              ),
            ),
            child: const Row(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Icon(
                  Icons
                      .info_outline_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                SizedBox(
                  width: 10,
                ),
                Expanded(
                  child: Text(
                    'Use your personal email. This is where student account credentials can be sent after enrollment.',
                    style:
                        TextStyle(
                      color:
                          Color(
                        0xFF9FD9FF,
                      ),
                      fontSize: 10.5,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _brandMark({
    required double size,
  }) {
    return Container(
      width: size,
      height: size,
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          size * 0.25,
        ),
      ),
      child: Icon(
        Icons
            .fact_check_outlined,
        color: _primaryMaroon,
        size: size * 0.52,
      ),
    );
  }

  Widget _sideStepItem(
    int index,
  ) {
    final active =
        index == _currentStep;

    final completed =
        index < _currentStep;

    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 16,
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration:
                const Duration(
              milliseconds: 160,
            ),
            width: 38,
            height: 38,
            decoration:
                BoxDecoration(
              color: active ||
                      completed
                  ? Colors.white
                  : Colors.white
                      .withValues(
                      alpha: 0.10,
                    ),
              borderRadius:
                  BorderRadius.circular(
                11,
              ),
            ),
            child: Icon(
              completed
                  ? Icons
                      .check_rounded
                  : _steps[index]
                      .icon,
              size: 19,
              color: active ||
                      completed
                  ? _primaryMaroon
                  : const Color(
                      0xFF9FD9FF,
                    ),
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
                Text(
                  _steps[index].title,
                  style:
                      TextStyle(
                    color: active
                        ? Colors.white
                        : const Color(
                            0xFF9FD9FF,
                          ),
                    fontSize: 13,
                    fontWeight:
                        active
                            ? FontWeight
                                .w700
                            : FontWeight
                                .w500,
                  ),
                ),
                const SizedBox(
                  height: 2,
                ),
                Text(
                  _steps[index]
                      .subtitle,
                  style:
                      TextStyle(
                    color: Colors.white
                        .withValues(
                      alpha: 0.58,
                    ),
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

  Widget _buildRegistrationContent({
    required double
        horizontalPadding,
  }) {
    return SingleChildScrollView(
      padding:
          EdgeInsets.fromLTRB(
        horizontalPadding,
        28,
        horizontalPadding,
        36,
      ),
      child: Align(
        alignment:
            Alignment.topCenter,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(
            maxWidth: 760,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment
                    .start,
            children: [
              _buildFormHeader(),
              const SizedBox(
                height: 22,
              ),
              _buildProgressBar(),
              const SizedBox(
                height: 22,
              ),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.all(
                  24,
                ),
                decoration:
                    BoxDecoration(
                  color:
                      Colors.white,
                  borderRadius:
                      BorderRadius
                          .circular(
                    16,
                  ),
                  border:
                      Border.all(
                    color: _border,
                  ),
                ),
                child:
                    AnimatedSwitcher(
                  duration:
                      const Duration(
                    milliseconds:
                        180,
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(
                      _currentStep,
                    ),
                    child:
                        _buildStepBody(),
                  ),
                ),
              ),
              if (_errorMessage !=
                  null) ...[
                const SizedBox(
                  height: 14,
                ),
                Container(
                  width:
                      double.infinity,
                  padding:
                      const EdgeInsets
                          .all(
                    13,
                  ),
                  decoration:
                      BoxDecoration(
                    color:
                        AppColors
                            .adminDangerSoft,
                    borderRadius:
                        BorderRadius
                            .circular(
                      10,
                    ),
                    border:
                        Border.all(
                      color:
                          AppColors
                              .adminDanger
                              .withValues(
                        alpha: 0.22,
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      const Icon(
                        Icons
                            .error_outline_rounded,
                        color:
                            AppColors
                                .adminDanger,
                        size: 18,
                      ),
                      const SizedBox(
                        width: 9,
                      ),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style:
                              const TextStyle(
                            color:
                                AppColors
                                    .adminDanger,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(
                height: 18,
              ),
              _buildNavigationButtons(),
              const SizedBox(
                height: 18,
              ),
              Center(
                child: TextButton(
                  onPressed:
                      _isLoading
                          ? null
                          : () {
                              Navigator
                                  .maybePop(
                                context,
                              );
                            },
                  child:
                      const Text(
                    'Already have an account? Sign in',
                    style:
                        TextStyle(
                      color:
                          _primaryMaroon,
                      fontSize: 12,
                      fontWeight:
                          FontWeight
                              .w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormHeader() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          _steps[_currentStep].title,
          style: const TextStyle(
            color: _textDark,
            fontSize: 27,
            fontWeight:
                FontWeight.w800,
          ),
        ),
        const SizedBox(
          height: 6,
        ),
        Text(
          _steps[_currentStep]
              .subtitle,
          style: const TextStyle(
            color: _textMuted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressBar() {
    return Row(
      children: List.generate(
        _steps.length,
        (
          index,
        ) {
          final completed =
              index <=
                  _currentStep;

          return Expanded(
            child: Container(
              height: 4,
              margin:
                  EdgeInsets.only(
                right:
                    index ==
                            _steps.length -
                                1
                        ? 0
                        : 6,
              ),
              decoration:
                  BoxDecoration(
                color: completed
                    ? _primaryMaroon
                    : const Color(
                        0xFFE9ECF1,
                      ),
                borderRadius:
                    BorderRadius
                        .circular(
                  20,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStepBody() {
    switch (_currentStep) {
      case 0:
        return _buildAccountStep();
      case 1:
        return _buildPersonalStep();
      case 2:
        return _buildAddressStep();
      case 3:
        return _buildEducationStep();
      default:
        return const SizedBox();
    }
  }

  Widget _buildAccountStep() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Applicant login',
          'Use a personal email that you can access.',
        ),
        const SizedBox(
          height: 18,
        ),
        _field(
          controller:
              _usernameController,
          label:
              'Applicant Username',
          hint:
              'e.g. jaydequina23',
          icon:
              Icons.person_outline,
          isRequired: true,
          textInputAction:
              TextInputAction.next,
        ),
        const SizedBox(
          height: 14,
        ),
        _field(
          controller:
              _emailController,
          label:
              'Personal Email',
          hint:
              'name@example.com',
          icon:
              Icons.mail_outline,
          keyboardType:
              TextInputType
                  .emailAddress,
          isRequired: true,
          textInputAction:
              TextInputAction.next,
        ),
        const SizedBox(
          height: 14,
        ),
        _responsiveTwoFields(
          first: _field(
            controller:
                _passwordController,
            label: 'Password',
            hint:
                'At least 8 characters',
            icon:
                Icons.lock_outline,
            obscureText:
                !_showPassword,
            isRequired: true,
            suffixIcon:
                IconButton(
              onPressed: () {
                setState(() {
                  _showPassword =
                      !_showPassword;
                });
              },
              icon: Icon(
                _showPassword
                    ? Icons
                        .visibility_off_outlined
                    : Icons
                        .visibility_outlined,
                size: 19,
              ),
            ),
          ),
          second: _field(
            controller:
                _confirmPasswordController,
            label:
                'Confirm Password',
            hint:
                'Re-enter password',
            icon:
                Icons
                    .verified_user_outlined,
            obscureText:
                !_showConfirmPassword,
            isRequired: true,
            suffixIcon:
                IconButton(
              onPressed: () {
                setState(() {
                  _showConfirmPassword =
                      !_showConfirmPassword;
                });
              },
              icon: Icon(
                _showConfirmPassword
                    ? Icons
                        .visibility_off_outlined
                    : Icons
                        .visibility_outlined,
                size: 19,
              ),
            ),
          ),
        ),
        const SizedBox(
          height: 18,
        ),
        _informationBox(
          icon:
              Icons.mail_outline,
          title:
              'Keep your personal email active',
          message:
              'After enrollment, your student login details can be sent to this registered email address.',
        ),
      ],
    );
  }

  Widget _buildPersonalStep() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Personal information',
          'Use the same information shown on your official records.',
        ),
        const SizedBox(
          height: 18,
        ),
        _responsiveTwoFields(
          first: _field(
            controller:
                _firstNameController,
            label: 'First Name',
            hint: 'First name',
            isRequired: true,
            icon:
                Icons.badge_outlined,
          ),
          second: _field(
            controller:
                _middleNameController,
            label:
                'Middle Name',
            hint:
                'Optional',
            icon:
                Icons.badge_outlined,
          ),
        ),
        const SizedBox(
          height: 14,
        ),
        _responsiveTwoFields(
          first: _field(
            controller:
                _lastNameController,
            label: 'Last Name',
            hint: 'Last name',
            isRequired: true,
            icon:
                Icons.badge_outlined,
          ),
          second: _field(
            controller:
                _suffixController,
            label: 'Suffix',
            hint:
                'Jr., III, etc. (optional)',
            icon:
                Icons.badge_outlined,
          ),
        ),
        const SizedBox(
          height: 14,
        ),
        _responsiveTwoFields(
          first: _field(
            controller: _birthDateController,
            label: 'Birth Date',
            hint: 'YYYY-MM-DD',
            isRequired: true,
            icon: Icons.calendar_month_outlined,
            readOnly: true,
            onTap: _pickBirthDate,
            suffixIcon: IconButton(
              onPressed: _pickBirthDate,
              icon: const Icon(
                Icons.calendar_today_outlined,
                size: 18,
              ),
            ),
          ),
          second: _field(
            controller: _birthPlaceController,
            label: 'Place of Birth',
            hint: 'e.g. Lucena City',
            isRequired: true,
            icon: Icons.location_city_outlined,
          ),
        ),
        const SizedBox(height: 14),
        _responsiveTwoFields(
          first: _dropdown(
            label: 'Sex',
            value: _sex,
            isRequired: true,
            icon:
                Icons.people_outline,
            items: const {
              'MALE': 'Male',
              'FEMALE': 'Female',
              'PREFER_NOT_TO_SAY':
                  'Prefer not to say',
            },
            onChanged: (
              value,
            ) {
              setState(() {
                _sex = value;
              });
            },
          ),
          second: _dropdown(
            label:
                'Civil Status',
            value:
                _civilStatus,
            isRequired: true,
            icon:
                Icons
                    .person_pin_outlined,
            items: const {
              'SINGLE': 'Single',
              'MARRIED': 'Married',
              'WIDOWED': 'Widowed',
              'SEPARATED':
                  'Separated',
              'OTHER': 'Other',
            },
            onChanged: (
              value,
            ) {
              setState(() {
                _civilStatus =
                    value;
              });
            },
          ),
        ),
        const SizedBox(
          height: 14,
        ),
        _field(
          controller:
              _nationalityController,
          label: 'Nationality',
          hint: 'Filipino',
          icon:
              Icons.public_outlined,
          isRequired: true,
        ),
      ],
    );
  }

  Widget _buildAddressStep() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Contact information',
          'Provide your current and reachable contact details.',
        ),
        const SizedBox(
          height: 18,
        ),
        _field(
          controller:
              _mobileNumberController,
          label:
              'Mobile Number',
          hint:
              'e.g. 09171234567',
          icon:
              Icons.phone_outlined,
          keyboardType:
              TextInputType.phone,
          isRequired: true,
        ),
        const SizedBox(
          height: 22,
        ),
        _sectionTitle(
          'Current address',
          'Enter your complete residential address.',
        ),
        const SizedBox(
          height: 18,
        ),
        _field(
          controller:
              _addressLineController,
          label:
              'House No. / Street / Subdivision',
          hint:
              'Complete address line',
          icon:
              Icons.home_outlined,
          isRequired: true,
        ),
        const SizedBox(
          height: 14,
        ),
        _responsiveTwoFields(
          first: _locationDropdown(
            label: 'Region',
            value: _selectedAddressRegion,
            items: _regions,
            hint: 'Select region',
            icon: Icons.public_outlined,
            isRequired: true,
            isLoading: _isLoadingRegions,
            onChanged: _selectAddressRegion,
          ),
          second: _locationDropdown(
            label: 'Province',
            value: _selectedAddressProvince,
            items: _addressProvinces,
            hint: _selectedAddressRegion == null
                ? 'Select region first'
                : _addressProvinces.isEmpty && !_isLoadingAddressProvinces
                    ? 'Not applicable for this region'
                    : 'Select province',
            icon: Icons.map_outlined,
            isRequired: _addressProvinces.isNotEmpty,
            isLoading: _isLoadingAddressProvinces,
            enabled: _selectedAddressRegion != null &&
                (_addressProvinces.isNotEmpty || _isLoadingAddressProvinces),
            onChanged: _selectAddressProvince,
          ),
        ),
        const SizedBox(height: 14),
        _responsiveTwoFields(
          first: _locationDropdown(
            label: 'City / Municipality',
            value: _selectedAddressCity,
            items: _addressCities,
            hint: _selectedAddressRegion == null
                ? 'Select region first'
                : _addressProvinces.isNotEmpty &&
                        _selectedAddressProvince == null
                    ? 'Select province first'
                    : 'Select city / municipality',
            icon: Icons.location_city_outlined,
            isRequired: true,
            isLoading: _isLoadingAddressCities,
            enabled: _addressCities.isNotEmpty || _isLoadingAddressCities,
            onChanged: _selectAddressCity,
          ),
          second: _locationDropdown(
            label: 'Barangay',
            value: _selectedAddressBarangay,
            items: _addressBarangays,
            hint: _selectedAddressCity == null
                ? 'Select city first'
                : 'Select barangay',
            icon: Icons.place_outlined,
            isRequired: true,
            isLoading: _isLoadingAddressBarangays,
            enabled: _addressBarangays.isNotEmpty ||
                _isLoadingAddressBarangays,
            onChanged: _selectAddressBarangay,
          ),
        ),
        const SizedBox(height: 14),
        _field(
          controller: _postalCodeController,
          label: 'Postal Code',
          hint: 'Postal code',
          isRequired: true,
          icon: Icons.pin_outlined,
          keyboardType: TextInputType.number,
        ),
        if (_locationError != null) ...[
          const SizedBox(height: 14),
          _informationBox(
            icon: Icons.cloud_off_outlined,
            title: 'Location list could not be loaded',
            message:
                '${_locationError!} You can retry by going back to this step or reopening registration.',
          ),
        ],
      ],
    );
  }

  Widget _buildEducationStep() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Applicant background',
          'This helps identify your admission category.',
        ),
        const SizedBox(
          height: 18,
        ),
        _responsiveTwoFields(
          first: _dropdown(
            label:
                'Applicant Type',
            value:
                _applicantType,
            isRequired: true,
            icon:
                Icons
                    .person_search_outlined,
            items: const {
              'FRESHMAN':
                  'Freshman',
              'TRANSFEREE':
                  'Transferee',
              'OTHER': 'Other',
            },
            onChanged: (
              value,
            ) {
              setState(() {
                _applicantType =
                    value;
              });
            },
          ),
          second: _field(
            controller:
                _lrnController,
            label: 'LRN',
            hint:
                'Optional if not applicable',
            icon:
                Icons
                    .numbers_outlined,
            keyboardType:
                TextInputType.number,
          ),
        ),
        const SizedBox(
          height: 14,
        ),
        _field(
          controller:
              _lastSchoolController,
          label:
              'Last School Attended',
          hint:
              'Name of school',
          icon:
              Icons.school_outlined,
          isRequired: true,
        ),
        const SizedBox(
          height: 14,
        ),
        _field(
          controller:
              _lastSchoolAddressController,
          label:
              'Last School Address',
          hint:
              'Optional',
          icon:
              Icons.location_on_outlined,
        ),
        const SizedBox(
          height: 14,
        ),
        _field(
          controller:
              _yearGraduatedController,
          label:
              'Year Graduated / Last School Year',
          hint:
              'e.g. 2025-2026',
          icon:
              Icons.event_outlined,
          isRequired: true,
        ),
        const SizedBox(
          height: 24,
        ),
        const Divider(
          color: _border,
          height: 1,
        ),
        const SizedBox(
          height: 22,
        ),
        _sectionTitle(
          'Parent / Guardian',
          'Provide a contact person for your admission record.',
        ),
        const SizedBox(
          height: 18,
        ),
        _responsiveTwoFields(
          first: _field(
            controller:
                _guardianNameController,
            label:
                'Parent / Guardian Name',
            hint:
                'Full name',
            icon:
                Icons
                    .supervisor_account_outlined,
            isRequired: true,
          ),
          second: _dropdown(
            label: 'Relationship',
            value: _guardianRelationship,
            isRequired: true,
            icon: Icons.people_outline,
            items: const {
              'Mother': 'Mother',
              'Father': 'Father',
              'Legal Guardian': 'Legal Guardian',
              'Grandmother': 'Grandmother',
              'Grandfather': 'Grandfather',
              'Aunt': 'Aunt',
              'Uncle': 'Uncle',
              'Sibling': 'Sibling',
              'Spouse': 'Spouse',
              'Other': 'Other',
            },
            onChanged: (value) {
              setState(() {
                _guardianRelationship = value;
                if (value == 'Other') {
                  _guardianRelationshipController.clear();
                } else {
                  _guardianRelationshipController.text = value;
                }
              });
            },
          ),
        ),
        if (_guardianRelationship == 'Other') ...[
          const SizedBox(height: 14),
          _field(
            controller: _guardianRelationshipController,
            label: 'Specify Relationship',
            hint: 'Enter relationship',
            icon: Icons.edit_outlined,
            isRequired: true,
          ),
        ],
        const SizedBox(
          height: 14,
        ),
        _responsiveTwoFields(
          first: _field(
            controller:
                _guardianContactController,
            label:
                'Guardian Contact Number',
            hint:
                'e.g. 09171234567',
            icon:
                Icons.phone_outlined,
            keyboardType:
                TextInputType.phone,
            isRequired: true,
          ),
          second: _field(
            controller:
                _guardianEmailController,
            label:
                'Guardian Email',
            hint:
                'Optional',
            icon:
                Icons.mail_outline,
            keyboardType:
                TextInputType
                    .emailAddress,
          ),
        ),
        const SizedBox(
          height: 20,
        ),
        _informationBox(
          icon:
              Icons
                  .verified_user_outlined,
          title:
              'Review before submitting',
          message:
              'Your name, personal email, address, education background, and guardian information will be saved to your applicant profile.',
        ),
      ],
    );
  }

  Widget _buildNavigationButtons() {
    final isLastStep =
        _currentStep ==
            _steps.length - 1;

    return Row(
      children: [
        Expanded(
          child:
              OutlinedButton.icon(
            onPressed:
                _isLoading
                    ? null
                    : _previousStep,
            icon: const Icon(
              Icons
                  .arrow_back_rounded,
              size: 18,
            ),
            label: Text(
              _currentStep == 0
                  ? 'Back to Login'
                  : 'Previous',
            ),
            style:
                OutlinedButton
                    .styleFrom(
              foregroundColor:
                  _textDark,
              side:
                  const BorderSide(
                color: _border,
              ),
              minimumSize:
                  const Size(
                0,
                48,
              ),
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius
                        .circular(
                  10,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(
          width: 12,
        ),
        Expanded(
          child:
              ElevatedButton.icon(
            onPressed:
                _isLoading
                    ? null
                    : isLastStep
                        ? _handleRegister
                        : _nextStep,
            icon: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child:
                        CircularProgressIndicator(
                      strokeWidth: 2,
                      color:
                          Colors.white,
                    ),
                  )
                : Icon(
                    isLastStep
                        ? Icons
                            .check_circle_outline_rounded
                        : Icons
                            .arrow_forward_rounded,
                    size: 18,
                  ),
            label: Text(
              _isLoading
                  ? 'Creating...'
                  : isLastStep
                      ? 'Create Applicant Account'
                      : 'Continue',
            ),
            style:
                ElevatedButton
                    .styleFrom(
              elevation: 0,
              backgroundColor:
                  _primaryMaroon,
              foregroundColor:
                  Colors.white,
              minimumSize:
                  const Size(
                0,
                48,
              ),
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius
                        .circular(
                  10,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(
    String title,
    String subtitle,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _textDark,
            fontSize: 15,
            fontWeight:
                FontWeight.w800,
          ),
        ),
        const SizedBox(
          height: 3,
        ),
        Text(
          subtitle,
          style: const TextStyle(
            color: _textMuted,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }

  Widget _informationBox({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(
        14,
      ),
      decoration:
          BoxDecoration(
        color: _softMaroon,
        borderRadius:
            BorderRadius.circular(
          10,
        ),
        border: Border.all(
          color: _primaryMaroon
              .withValues(
            alpha: 0.12,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration:
                BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius
                      .circular(
                9,
              ),
            ),
            child: Icon(
              icon,
              color:
                  _primaryMaroon,
              size: 18,
            ),
          ),
          const SizedBox(
            width: 11,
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
                    color:
                        _primaryMaroon,
                    fontSize: 11,
                    fontWeight:
                        FontWeight
                            .w800,
                  ),
                ),
                const SizedBox(
                  height: 3,
                ),
                Text(
                  message,
                  style:
                      const TextStyle(
                    color:
                        _textMuted,
                    fontSize: 10,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _responsiveTwoFields({
    required Widget first,
    required Widget second,
  }) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        if (constraints.maxWidth <
            560) {
          return Column(
            children: [
              first,
              const SizedBox(
                height: 14,
              ),
              second,
            ],
          );
        }

        return Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Expanded(
              child: first,
            ),
            const SizedBox(
              width: 14,
            ),
            Expanded(
              child: second,
            ),
          ],
        );
      },
    );
  }

  Widget _field({
    required TextEditingController
        controller,
    required String label,
    required String hint,
    IconData? icon,
    bool isRequired = false,
    bool obscureText = false,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
    TextInputType?
        keyboardType,
    TextInputAction?
        textInputAction,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        _fieldLabel(
          label,
          isRequired: isRequired,
        ),
        const SizedBox(
          height: 7,
        ),
        TextField(
          controller: controller,
          obscureText:
              obscureText,
          readOnly: readOnly,
          onTap: onTap,
          keyboardType:
              keyboardType,
          textInputAction:
              textInputAction,
          style: const TextStyle(
            color: _textDark,
            fontSize: 12.5,
            fontWeight:
                FontWeight.w500,
          ),
          decoration:
              InputDecoration(
            hintText: hint,
            hintStyle:
                const TextStyle(
              color:
                  Color(
                0xFF98A2B3,
              ),
              fontSize: 11.5,
            ),
            prefixIcon:
                icon == null
                    ? null
                    : Icon(
                        icon,
                        size: 18,
                        color:
                            _textMuted,
                      ),
            suffixIcon:
                suffixIcon,
            filled: true,
            fillColor:
                const Color(
              0xFFFBFCFD,
            ),
            contentPadding:
                const EdgeInsets
                    .symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            enabledBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius
                      .circular(
                10,
              ),
              borderSide:
                  const BorderSide(
                color: _border,
              ),
            ),
            focusedBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius
                      .circular(
                10,
              ),
              borderSide:
                  const BorderSide(
                color:
                    _primaryMaroon,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required Map<String, String>
        items,
    required ValueChanged<String>
        onChanged,
    IconData? icon,
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        _fieldLabel(
          label,
          isRequired: isRequired,
        ),
        const SizedBox(
          height: 7,
        ),
        DropdownButtonFormField<
            String>(
          value: value,
          isExpanded: true,
          icon: const Icon(
            Icons
                .keyboard_arrow_down_rounded,
            size: 20,
          ),
          decoration:
              InputDecoration(
            prefixIcon:
                icon == null
                    ? null
                    : Icon(
                        icon,
                        size: 18,
                        color:
                            _textMuted,
                      ),
            filled: true,
            fillColor:
                const Color(
              0xFFFBFCFD,
            ),
            contentPadding:
                const EdgeInsets
                    .symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            enabledBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius
                      .circular(
                10,
              ),
              borderSide:
                  const BorderSide(
                color: _border,
              ),
            ),
            focusedBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius
                      .circular(
                10,
              ),
              borderSide:
                  const BorderSide(
                color:
                    _primaryMaroon,
                width: 1.4,
              ),
            ),
          ),
          style: const TextStyle(
            color: _textDark,
            fontSize: 12.5,
            fontWeight:
                FontWeight.w500,
          ),
          items: items.entries
              .map(
                (
                  entry,
                ) =>
                    DropdownMenuItem<
                        String>(
                  value:
                      entry.key,
                  child: Text(
                    entry.value,
                  ),
                ),
              )
              .toList(),
          onChanged: (
            value,
          ) {
            if (value != null) {
              onChanged(value);
            }
          },
        ),
      ],
    );
  }

  Widget _locationDropdown({
    required String label,
    required PhLocationItem? value,
    required List<PhLocationItem> items,
    required String hint,
    required ValueChanged<PhLocationItem?> onChanged,
    IconData? icon,
    bool isRequired = false,
    bool isLoading = false,
    bool enabled = true,
  }) {
    final currentValue = value != null &&
            items.any((item) => item.code == value.code)
        ? items.firstWhere((item) => item.code == value.code)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(
          label,
          isRequired: isRequired,
        ),
        const SizedBox(height: 7),
        DropdownButtonFormField<PhLocationItem>(
          value: currentValue,
          isExpanded: true,
          icon: isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _primaryMaroon,
                  ),
                )
              : const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                ),
          hint: Text(
            isLoading ? 'Loading...' : hint,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF98A2B3),
              fontSize: 11.5,
            ),
          ),
          decoration: InputDecoration(
            prefixIcon: icon == null
                ? null
                : Icon(
                    icon,
                    size: 18,
                    color: _textMuted,
                  ),
            filled: true,
            fillColor: const Color(0xFFFBFCFD),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _border),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: _primaryMaroon,
                width: 1.4,
              ),
            ),
          ),
          style: const TextStyle(
            color: _textDark,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<PhLocationItem>(
                  value: item,
                  child: Text(
                    item.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: enabled && !isLoading ? onChanged : null,
        ),
      ],
    );
  }

  Widget _fieldLabel(
    String label, {
    required bool isRequired,
  }) {
    return RichText(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: _textDark,
          fontSize: 10.5,
          fontWeight:
              FontWeight.w700,
        ),
        children: [
          if (isRequired)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color:
                    AppColors
                        .adminDanger,
              ),
            ),
        ],
      ),
    );
  }
}

class _RegisterStepData {
  final String title;
  final String subtitle;
  final IconData icon;

  const _RegisterStepData({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}