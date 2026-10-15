part of '../instructor_dashboard.dart';

class _InstructorDashboardState extends State<InstructorDashboard> {
  String _selectedMenu = 'Dashboard';
  String _selectedSubjectTab = 'Overview';

  final TextEditingController _instructorFirstNameController =
      TextEditingController();
  final TextEditingController _instructorLastNameController =
      TextEditingController();
  final TextEditingController _instructorCurrentPasswordController =
      TextEditingController();
  final TextEditingController _instructorNewPasswordController =
      TextEditingController();
  final TextEditingController _instructorConfirmPasswordController =
      TextEditingController();

  Map<String, dynamic>? _instructorProfile;
  bool _isLoadingInstructorProfile = true;
  bool _isSavingInstructorProfile = false;
  bool _isSavingInstructorPassword = false;
  bool _showInstructorCurrentPassword = false;
  bool _showInstructorNewPassword = false;
  bool _showInstructorConfirmPassword = false;

  bool _isLoadingSubjects = true;
  bool _isRefreshingSubjects = false;

  bool _isLoadingEnrolledStudents = false;
  bool _isLoadingAvailableStudents = false;

  bool _isGeneratingCode = false;
  bool _isSendingInvitations = false;

  bool _isLoadingTests = false;
  bool _isCreatingTest = false;
  bool _isLoadingQuestionBank = false;
  bool _isLoadingAcademicResults = false;
  String? _academicResultsError;
  List<Map<String, dynamic>> _academicResults = [];


  // Dashboard-only test summary state.
  bool _isLoadingDashboardTests = false;
  String? _dashboardTestsError;

  String? _subjectError;

  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _enrolledStudents = [];
  List<Map<String, dynamic>> _availableStudents = [];
  List<Map<String, dynamic>> _tests = [];
  List<Map<String, dynamic>> _questionBank = [];

  // Tests from all Instructor subjects for the
  // Upcoming Activities panel.
  List<Map<String, dynamic>> _dashboardTests = [];

  final Map<int, List<Map<String, dynamic>>> _questionsByTest = {};
  final Map<int, List<Map<String, dynamic>>> _schedulesByTest = {};
  final Map<int, List<dynamic>> _sectionsByTest = {};
  final Map<int, Map<String, dynamic>> _bloomBlueprintByTest = {};
  final Set<int> _loadingTestDetails = {};

  Map<String, dynamic>? _selectedSubject;

  // Monday of the week currently displayed on the dashboard.
  late DateTime _dashboardWeekStart;

  String get _instructorProfileUsername {
    final username =
        _instructorProfile?['username']?.toString().trim() ?? '';
    return username.isNotEmpty ? username : widget.username;
  }

  String get _instructorProfileEmail =>
      _instructorProfile?['email']?.toString().trim() ?? '';

  String get _instructorFirstName =>
      _instructorProfile?['first_name']?.toString().trim() ?? '';

  String get _instructorLastName =>
      _instructorProfile?['last_name']?.toString().trim() ?? '';

  String get _instructorFullName {
    final fullName = [
      _instructorFirstName,
      _instructorLastName,
    ].where((part) => part.isNotEmpty).join(' ');

    return fullName.isNotEmpty ? fullName : widget.username;
  }

  String get _instructorDepartment {
    final code =
        _instructorProfile?['department_code']?.toString().trim() ?? '';
    final name =
        _instructorProfile?['department_name']?.toString().trim() ?? '';

    if (code.isNotEmpty && name.isNotEmpty) {
      return '$code — $name';
    }

    if (name.isNotEmpty) return name;
    if (code.isNotEmpty) return code;
    return '-';
  }

  Future<void> _loadInstructorProfile() async {
    if (mounted) {
      setState(() {
        _isLoadingInstructorProfile = true;
      });
    }

    try {
      final profile = await AuthService.getProfile(widget.token);

      if (!mounted) return;

      setState(() {
        _instructorProfile = profile;
        _instructorFirstNameController.text =
            profile['first_name']?.toString() ?? '';
        _instructorLastNameController.text =
            profile['last_name']?.toString() ?? '';
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanError(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingInstructorProfile = false;
        });
      }
    }
  }

  Future<void> _saveInstructorProfile() async {
    final firstName = _instructorFirstNameController.text.trim();
    final lastName = _instructorLastNameController.text.trim();

    if (firstName.isEmpty || lastName.isEmpty) {
      _showMessage(
        'First name and last name are required.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSavingInstructorProfile = true;
    });

    try {
      final updatedProfile = await AuthService.updateProfile(
        widget.token,
        _instructorProfileUsername,
        _instructorProfileEmail,
        firstName: firstName,
        lastName: lastName,
      );

      if (!mounted) return;

      setState(() {
        _instructorProfile = updatedProfile;
        _instructorFirstNameController.text =
            updatedProfile['first_name']?.toString() ?? firstName;
        _instructorLastNameController.text =
            updatedProfile['last_name']?.toString() ?? lastName;
      });

      _showMessage('Profile updated successfully.');
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanError(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingInstructorProfile = false;
        });
      }
    }
  }

  void _clearInstructorPasswordFields() {
    _instructorCurrentPasswordController.clear();
    _instructorNewPasswordController.clear();
    _instructorConfirmPasswordController.clear();
    _showInstructorCurrentPassword = false;
    _showInstructorNewPassword = false;
    _showInstructorConfirmPassword = false;
  }

  Future<void> _changeInstructorPassword() async {
    final currentPassword = _instructorCurrentPasswordController.text;
    final newPassword = _instructorNewPasswordController.text;
    final confirmPassword = _instructorConfirmPasswordController.text;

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
      _isSavingInstructorPassword = true;
    });

    try {
      await AuthService.changePassword(
        widget.token,
        currentPassword,
        newPassword,
      );

      if (!mounted) return;

      setState(_clearInstructorPasswordFields);
      _showMessage('Password changed. Please sign in again.');
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanError(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingInstructorPassword = false;
        });
      }
    }
  }

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    _dashboardWeekStart = today.subtract(
      Duration(
        days:
            today.weekday -
            DateTime.monday,
      ),
    );

    _loadInstructorProfile();
    _loadSubjects(showMainLoader: true);
  }

  @override
  void dispose() {
    _instructorFirstNameController.dispose();
    _instructorLastNameController.dispose();
    _instructorCurrentPasswordController.dispose();
    _instructorNewPasswordController.dispose();
    _instructorConfirmPasswordController.dispose();
    super.dispose();
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final isMobile =
        MediaQuery.sizeOf(context).width <
        700;

    // Mobile keeps its own existing layout.
    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor:
          AppColors.background,
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // MOBILE LAYOUT
  // =========================================================
}
