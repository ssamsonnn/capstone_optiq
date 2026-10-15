part of '../user_management.dart';

class _UserManagementState extends State<UserManagement> {
  String? _studentNumberError(String value) {
    final number = value.trim().toUpperCase();
    if (number.isEmpty) {
      return 'Enter the official student number issued by the school.';
    }
    if (number.length > 20 ||
        !RegExp(r'^[ABCT][0-9]{2}-[0-9]+$').hasMatch(number)) {
      return 'Use A/B/C/T + two-digit entry year + hyphen + numeric ID '
          '(example: A23-36156; maximum 20 characters).';
    }
    return null;
  }

  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> filteredUsers = [];
  List<dynamic> departments = [];

  bool isLoading = true;
  String? _usersLoadError;
  bool _isLoadingDepartments = false;
  String searchText = '';

  // These filters are applied locally to the users already returned by the
  // existing API. No endpoint or server-side behavior is changed.
  String selectedDepartmentFilter = 'ALL';
  String selectedRoleFilter = 'ALL';
  String selectedStatusFilter = 'ALL';

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    loadUsers();
    loadDepartments();

    if (widget.openAddUserOnLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        widget.onAddUserAutoOpened?.call();
        showAddUserDialog();
      });
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // =========================================================
  // LOAD USERS
  // =========================================================

  Future<void> loadUsers() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        _usersLoadError = null;
      });
    }

    try {
      final result = await UserService.getUsers(widget.token);

      if (!mounted) return;

      setState(() {
        users = result;
        filteredUsers = _applySearch(result);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        _usersLoadError = users.isEmpty
            ? 'Accounts could not be loaded. Refresh to try again.'
            : 'Refresh failed. The accounts below are from the last successful load.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load users: $e'),
          backgroundColor: AdminColors.adminDanger,
        ),
      );
    }
  }

  // =========================================================
  // SEARCH
  // =========================================================

  void searchUsers(String value) {
    searchText = value.trim().toLowerCase();

    setState(() {
      filteredUsers = _applySearch(users);
    });
  }

  void _applyUserFilters({
    String? department,
    String? role,
    String? status,
  }) {
    setState(() {
      if (department != null) selectedDepartmentFilter = department;
      if (role != null) selectedRoleFilter = role;
      if (status != null) selectedStatusFilter = status;
      filteredUsers = _applySearch(users);
    });
  }

  void _clearUserFilters() {
    searchController.clear();
    setState(() {
      searchText = '';
      selectedDepartmentFilter = 'ALL';
      selectedRoleFilter = 'ALL';
      selectedStatusFilter = 'ALL';
      filteredUsers = _applySearch(users);
    });
  }

  List<Map<String, dynamic>> _applySearch(List<Map<String, dynamic>> source) {
    return source.where((user) {
      final firstName = (user['first_name'] ?? '').toString().toLowerCase();

      final lastName = (user['last_name'] ?? '').toString().toLowerCase();

      final email = (user['email'] ?? '').toString().toLowerCase();

      final role = (user['role'] ?? '').toString().toLowerCase();
      final studentNumber =
          (user['student_number'] ?? '').toString().toLowerCase();
      final schoolEmail =
          (user['school_email'] ?? '').toString().toLowerCase();

      final normalizedRole =
          (user['role'] ?? '').toString().trim().toUpperCase();
      final departmentCode =
          (user['department_code'] ?? '').toString().trim().toUpperCase();
      final departmentName =
          (user['department_name'] ?? '').toString().trim().toUpperCase();
      final isActive = user['is_active'] == true;

      final matchesSearch = searchText.isEmpty ||
          firstName.contains(searchText) ||
          lastName.contains(searchText) ||
          email.contains(searchText) ||
          studentNumber.contains(searchText) ||
          schoolEmail.contains(searchText) ||
          role.contains(searchText) ||
          departmentCode.toLowerCase().contains(searchText) ||
          departmentName.toLowerCase().contains(searchText);

      final matchesDepartment = selectedDepartmentFilter == 'ALL' ||
          departmentCode == selectedDepartmentFilter.toUpperCase() ||
          departmentName == selectedDepartmentFilter.toUpperCase();

      final matchesRole = selectedRoleFilter == 'ALL' ||
          normalizedRole == selectedRoleFilter.toUpperCase();

      final matchesStatus = selectedStatusFilter == 'ALL' ||
          (selectedStatusFilter == 'ACTIVE' && isActive) ||
          (selectedStatusFilter == 'INACTIVE' && !isActive);

      return matchesSearch &&
          matchesDepartment &&
          matchesRole &&
          matchesStatus;
    }).toList();
  }

  // =========================================================
  // ADD USER
  // =========================================================

  void showAddUserDialog() {
    final firstNameController = TextEditingController();

    final lastNameController = TextEditingController();

    final emailController = TextEditingController();

    final passwordController = TextEditingController();

    String selectedRole = 'STUDENT';

    int? selectedDepartmentId;

    bool isActive = true;
    bool obscurePassword = true;
    bool isCreating = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),

              title: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add New User',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.adminText,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Create a new EvalSmart account',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.normal,
                            color: AdminColors.adminTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.close, color: AdminColors.adminTextMuted),
                    onPressed: isCreating
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                          },
                  ),
                ],
              ),

              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _dialogTextField(
                              controller: firstNameController,
                              label: 'First Name',
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: _dialogTextField(
                              controller: lastNameController,
                              label: 'Last Name',
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      _dialogTextField(
                        controller: emailController,
                        label: 'Email',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                      ),

                      const SizedBox(height: 16),

                      TextField(
                        controller: passwordController,
                        obscureText: obscurePassword,
                        decoration: _inputDecoration(
                          label: 'Password',
                          icon: Icons.lock_outline,
                          suffix: IconButton(
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: AdminColors.adminTextMuted,
                            ),
                            onPressed: () {
                              setDialogState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: _inputDecoration(
                          label: 'Role',
                          icon: Icons.badge_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'ADMIN',
                            child: Text('ICTD Administrator'),
                          ),
                          DropdownMenuItem(
                            value: 'OSAS',
                            child: Text('OSAS Admission Officer'),
                          ),
                          DropdownMenuItem(
                            value: 'DEPT_HEAD',
                            child: Text('Department Head'),
                          ),
                          DropdownMenuItem(
                            value: 'INSTRUCTOR',
                            child: Text('Instructor'),
                          ),
                          DropdownMenuItem(
                            value: 'STUDENT',
                            child: Text('Student'),
                          ),
                          DropdownMenuItem(
                            value: 'APPLICANT',
                            child: Text('Applicant'),
                          ),
                        ],
                        onChanged: isCreating
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setDialogState(() {
                                  selectedRole = value;
                                });
                              },
                      ),

                      const SizedBox(height: 16),

                      if (selectedRole == 'DEPT_HEAD' ||
                          selectedRole == 'INSTRUCTOR' ||
                          selectedRole == 'STUDENT') ...[
                        DropdownButtonFormField<int>(
                          value: selectedDepartmentId,
                          isExpanded: true,
                          decoration: _inputDecoration(
                            label: 'Department',
                            icon: Icons.apartment_outlined,
                          ),
                          hint: Text(
                            departments.isEmpty
                                ? 'No departments available'
                                : 'Select department',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          items: departments.map<DropdownMenuItem<int>>((
                            department,
                          ) {
                            return DropdownMenuItem<int>(
                              value: department['id'],
                              child: Text(
                                department['name']?.toString() ??
                                    'Unknown Department',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: isCreating
                              ? null
                              : (value) {
                                  setDialogState(() {
                                    selectedDepartmentId = value;
                                  });
                                },
                        ),

                        const SizedBox(height: 16),
                      ],

                      DropdownButtonFormField<bool>(
                        initialValue: isActive,
                        decoration: _inputDecoration(
                          label: 'Status',
                          icon: Icons.toggle_on_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(value: true, child: Text('Active')),
                          DropdownMenuItem(
                            value: false,
                            child: Text('Inactive'),
                          ),
                        ],
                        onChanged: isCreating
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setDialogState(() {
                                  isActive = value;
                                });
                              },
                      ),
                    ],
                  ),
                ),
              ),

              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),

              actions: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isCreating
                            ? null
                            : () async {
                                final firstName = firstNameController.text
                                    .trim();

                                final lastName = lastNameController.text.trim();

                                final email = emailController.text.trim();

                                final password = passwordController.text;

                                if (firstName.isEmpty ||
                                    lastName.isEmpty ||
                                    email.isEmpty ||
                                    password.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please fill in all required fields.',
                                      ),
                                      backgroundColor: AdminColors.adminDanger,
                                    ),
                                  );
                                  return;
                                }

                                if (password.length < 6) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Password must be at least 6 characters.',
                                      ),
                                      backgroundColor: AdminColors.adminDanger,
                                    ),
                                  );
                                  return;
                                }
                                final needsDepartment =
                                    selectedRole == 'DEPT_HEAD' ||
                                    selectedRole == 'INSTRUCTOR' ||
                                    selectedRole == 'STUDENT';

                                if (needsDepartment &&
                                    selectedDepartmentId == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please select a department.',
                                      ),
                                      backgroundColor: AdminColors.adminDanger,
                                    ),
                                  );

                                  return;
                                }
                                setDialogState(() {
                                  isCreating = true;
                                });

                                try {
                                  await UserService.createUser(
                                     token: widget.token,
                                    firstName: firstName,
                                    lastName: lastName,
                                    email: email,
                                    password: password,
                                    role: selectedRole,
                                    departmentId: selectedDepartmentId,
                                    isActive: isActive,
                                  );

                                  if (!mounted) {
                                    return;
                                  }

                                  Navigator.pop(dialogContext);

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'User successfully created!',
                                      ),
                                      backgroundColor: AdminColors.adminSuccess,
                                    ),
                                  );

                                  await loadUsers();
                                } catch (e) {
                                  setDialogState(() {
                                    isCreating = false;
                                  });

                                  if (!mounted) {
                                    return;
                                  }

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Failed to create user: $e',
                                      ),
                                      backgroundColor: AdminColors.adminDanger,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminColors.adminPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: isCreating
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Create User',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: OutlinedButton(
                        onPressed: isCreating
                            ? null
                            : () {
                                Navigator.pop(dialogContext);
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminColors.adminText,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: AdminColors.adminBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // EDIT USER
  // =========================================================

  void showEditUserDialog(Map<String, dynamic> user) {
    final firstNameController = TextEditingController(
      text: (user['first_name'] ?? '').toString(),
    );

    final lastNameController = TextEditingController(
      text: (user['last_name'] ?? '').toString(),
    );

    final emailController = TextEditingController(
      text: (user['email'] ?? '').toString(),
    );

    String selectedRole = (user['role'] ?? 'STUDENT').toString();

    bool isActive = user['is_active'] == true;

    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),

              title: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Edit User',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.adminText,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Update account information',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.normal,
                            color: AdminColors.adminTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.close, color: AdminColors.adminTextMuted),
                    onPressed: isSaving
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                          },
                  ),
                ],
              ),

              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _dialogTextField(
                              controller: firstNameController,
                              label: 'First Name',
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: _dialogTextField(
                              controller: lastNameController,
                              label: 'Last Name',
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      _dialogTextField(
                        controller: emailController,
                        label: 'Email',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                      ),

                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: _inputDecoration(
                          label: 'Role',
                          icon: Icons.badge_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'ADMIN',
                            child: Text('ICTD Administrator'),
                          ),
                          DropdownMenuItem(
                            value: 'OSAS',
                            child: Text('OSAS Admission Officer'),
                          ),
                          DropdownMenuItem(
                            value: 'DEPT_HEAD',
                            child: Text('Department Head'),
                          ),
                          DropdownMenuItem(
                            value: 'INSTRUCTOR',
                            child: Text('Instructor'),
                          ),
                          DropdownMenuItem(
                            value: 'STUDENT',
                            child: Text('Student'),
                          ),
                          DropdownMenuItem(
                            value: 'APPLICANT',
                            child: Text('Applicant'),
                          ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setDialogState(() {
                                  selectedRole = value;
                                });
                              },
                      ),

                      const SizedBox(height: 16),

                      DropdownButtonFormField<bool>(
                        initialValue: isActive,
                        decoration: _inputDecoration(
                          label: 'Status',
                          icon: Icons.toggle_on_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(value: true, child: Text('Active')),
                          DropdownMenuItem(
                            value: false,
                            child: Text('Inactive'),
                          ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setDialogState(() {
                                  isActive = value;
                                });
                              },
                      ),
                    ],
                  ),
                ),
              ),

              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),

              actions: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final firstName = firstNameController.text
                                    .trim();

                                final lastName = lastNameController.text.trim();

                                final email = emailController.text.trim();

                                if (firstName.isEmpty ||
                                    lastName.isEmpty ||
                                    email.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please fill in all required fields.',
                                      ),
                                      backgroundColor: AdminColors.adminDanger,
                                    ),
                                  );
                                  return;
                                }

                                final rawId = user['id'];

                                final int? userId = rawId is int
                                    ? rawId
                                    : int.tryParse(rawId.toString());

                                if (userId == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Invalid user ID.'),
                                      backgroundColor: AdminColors.adminDanger,
                                    ),
                                  );
                                  return;
                                }

                                setDialogState(() {
                                  isSaving = true;
                                });

                                try {
                                  await UserService.updateUser(
                                     token: widget.token,
                                    id: userId,
                                    firstName: firstName,
                                    lastName: lastName,
                                    email: email,
                                    role: selectedRole,
                                    isActive: isActive,
                                  );

                                  if (!mounted) {
                                    return;
                                  }

                                  Navigator.pop(dialogContext);

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'User successfully updated!',
                                      ),
                                      backgroundColor: AdminColors.adminSuccess,
                                    ),
                                  );

                                  await loadUsers();
                                } catch (e) {
                                  setDialogState(() {
                                    isSaving = false;
                                  });

                                  if (!mounted) {
                                    return;
                                  }

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Failed to update user: $e',
                                      ),
                                      backgroundColor: AdminColors.adminDanger,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminColors.adminPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Save Changes',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: OutlinedButton(
                        onPressed: isSaving
                            ? null
                            : () {
                                Navigator.pop(dialogContext);
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminColors.adminText,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: AdminColors.adminBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // APPLICANT -> STUDENT ACCOUNT
  // =========================================================

  Future<void> showCreateStudentAccountDialog(
    Map<String, dynamic> user,
  ) async {
    final rawId = user['id'];
    final int? userId =
        rawId is int ? rawId : int.tryParse(rawId.toString());

    if (userId == null) {
      return;
    }

    final studentNumberController = TextEditingController();
    int? selectedDepartmentId;
    bool saving = false;
    bool studentNumberSubmitted = false;

    final firstName = (user['first_name'] ?? '').toString().trim();
    final lastName = (user['last_name'] ?? '').toString().trim();
    final applicantName = '$firstName $lastName'.trim();
    final personalEmail = (user['email'] ?? '').toString().trim();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final studentNumber =
                studentNumberController.text.trim().toUpperCase();
            final schoolEmail = studentNumber.isEmpty
                ? 'Student number@student.mseuf.edu.ph'
                : '$studentNumber@student.mseuf.edu.ph';

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons.school_outlined,
                    color: AdminColors.adminPrimary,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Create Student Account',
                      style: TextStyle(
                        color: AdminColors.adminText,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        applicantName.isEmpty ? 'Applicant' : applicantName,
                        style: const TextStyle(
                          color: AdminColors.adminText,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        personalEmail.isEmpty
                            ? 'No registered personal email'
                            : personalEmail,
                        style: const TextStyle(
                          color: AdminColors.adminTextMuted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: studentNumberController,
                        enabled: !saving,
                        textCapitalization: TextCapitalization.characters,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: _inputDecoration(
                          label: 'Official Student Number',
                          icon: Icons.badge_outlined,
                        ).copyWith(
                          hintText: 'Example: A23-36156',
                          helperText: 'Enter the number issued by the school.',
                          errorText: studentNumberSubmitted || studentNumber.isNotEmpty
                              ? _studentNumberError(studentNumber)
                              : null,
                          errorMaxLines: 4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'A = first-semester entry; B = second-semester entry; '
                        'C = summer entry; T = transferee.\n'
                        '23 means entry year 2023. Copy the assigned digits '
                        'after the hyphen exactly, including leading zeros.',
                        style: TextStyle(
                          color: AdminColors.adminTextMuted,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        value: selectedDepartmentId,
                        isExpanded: true,
                        decoration: _inputDecoration(
                          label: 'Department',
                          icon: Icons.apartment_outlined,
                        ),
                        hint: const Text('Select department'),
                        items: departments.map<DropdownMenuItem<int>>((item) {
                          final map = Map<String, dynamic>.from(item as Map);
                          final id = map['id'] is int
                              ? map['id'] as int
                              : int.tryParse(map['id'].toString());
                          if (id == null) {
                            return const DropdownMenuItem<int>(
                              value: -1,
                              enabled: false,
                              child: Text('Invalid department'),
                            );
                          }
                          final code = (map['code'] ?? '').toString();
                          final name = (map['name'] ?? '').toString();
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              code.isEmpty ? name : '$code - $name',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedDepartmentId = value;
                                });
                              },
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AdminColors.adminBorder,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Student Portal Login',
                              style: TextStyle(
                                color: AdminColors.adminTextMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              schoolEmail,
                              style: const TextStyle(
                                color: AdminColors.adminPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'The login credentials will be sent to the applicant\'s registered personal email.',
                              style: TextStyle(
                                color: AdminColors.adminTextMuted,
                                fontSize: 11,
                                height: 1.4,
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
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          final number = studentNumberController.text
                              .trim()
                              .toUpperCase();

                          final numberError = _studentNumberError(number);
                          setDialogState(() => studentNumberSubmitted = true);
                          if (numberError != null || selectedDepartmentId == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  numberError ?? 'Select a department.',
                                ),
                                backgroundColor: AdminColors.adminDanger,
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await UserService.convertApplicantToStudent(
                              token: widget.token,
                              userId: userId,
                              studentNumber: number,
                              departmentId: selectedDepartmentId!,
                            );

                            Map<String, dynamic>? sendResult;
                            Object? sendError;

                            try {
                              sendResult = await UserService.sendStudentAccount(
                                token: widget.token,
                                userId: userId,
                              );
                            } catch (e) {
                              sendError = e;
                            }

                            if (!mounted || !dialogContext.mounted) return;

                            Navigator.pop(dialogContext);
                            await loadUsers();

                            if (!mounted) return;

                            if (sendError != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Student account created, but credentials were not sent: $sendError',
                                  ),
                                  backgroundColor: AdminColors.adminDanger,
                                ),
                              );
                            } else {
                              final mode =
                                  sendResult?['delivery_mode']?.toString() ?? '';
                              final text = mode == 'console'
                                  ? 'Student account created. Email is in console mode; check the Django terminal.'
                                  : 'Student account created and login credentials were sent successfully.';

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(text),
                                  backgroundColor: AdminColors.adminSuccess,
                                ),
                              );
                            }
                          } catch (e) {
                            if (!mounted) return;
                            setDialogState(() {
                              saving = false;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to create student account: $e'),
                                backgroundColor: AdminColors.adminDanger,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminColors.adminPrimary,
                    foregroundColor: Colors.white,
                  ),
                  icon: saving
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_outlined),
                  label: Text(
                    saving ? 'Creating...' : 'Create & Send Login',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    studentNumberController.dispose();
  }

  Future<void> showSendStudentLoginDialog(
    Map<String, dynamic> user,
  ) async {
    final rawId = user['id'];
    final int? userId =
        rawId is int ? rawId : int.tryParse(rawId.toString());

    if (userId == null) return;

    final personalEmail = (user['email'] ?? '').toString().trim();
    final schoolEmail = (user['school_email'] ?? '').toString().trim();
    final studentNumber = (user['student_number'] ?? '').toString().trim();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: const Text(
            'Send Student Login',
            style: TextStyle(
              color: AdminColors.adminText,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'A new temporary password will be created and sent to:\n\n'
            '$personalEmail\n\n'
            'Student No.: $studentNumber\n'
            'Login: $schoolEmail',
            style: const TextStyle(
              color: AdminColors.adminText,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.adminPrimary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.send_outlined),
              label: const Text('Send Login'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final result = await UserService.sendStudentAccount(
        token: widget.token,
        userId: userId,
      );

      if (!mounted) return;

      final mode = result['delivery_mode']?.toString() ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            mode == 'console'
                ? 'Email is in console mode. Check the Django terminal for the credentials.'
                : 'Student login credentials sent successfully.',
          ),
          backgroundColor: AdminColors.adminSuccess,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send student login: $e'),
          backgroundColor: AdminColors.adminDanger,
        ),
      );
    }
  }

  // =========================================================
  // DELETE USER
  // =========================================================

  Future<void> showDeleteUserDialog(Map<String, dynamic> user) async {
    final firstName = (user['first_name'] ?? '').toString();

    final lastName = (user['last_name'] ?? '').toString();

    final email = (user['email'] ?? '').toString();

    final fullName = '$firstName $lastName'.trim();

    final displayName = fullName.isEmpty ? email : fullName;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AdminColors.adminDanger),
              SizedBox(width: 10),
              Text(
                'Delete User',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AdminColors.adminText,
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to delete '
            '$displayName?\n\n'
            'This action cannot be undone.',
            style: const TextStyle(color: AdminColors.adminText),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.adminDanger,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    final rawId = user['id'];

    final int? userId = rawId is int ? rawId : int.tryParse(rawId.toString());

    if (userId == null) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid user ID.'),
          backgroundColor: AdminColors.adminDanger,
        ),
      );

      return;
    }

    try {
      await UserService.deleteUser(
        token: widget.token,
        id: userId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User successfully deleted!'),
          backgroundColor: AdminColors.adminSuccess,
        ),
      );

      await loadUsers();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete user: $e'),
          backgroundColor: AdminColors.adminDanger,
        ),
      );
    }
  }

  // =========================================================
  // DIALOG TEXT FIELD
  // =========================================================

  Widget _dialogTextField({
    required TextEditingController controller,
    required String label,
    IconData? icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: _inputDecoration(label: label, icon: icon),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    IconData? icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AdminColors.adminTextMuted),
      prefixIcon: icon == null ? null : Icon(icon, color: AdminColors.adminTextMuted),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AdminColors.adminBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AdminColors.adminBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AdminColors.adminPrimary, width: 1.4),
      ),
    );
  }

  // =========================================================
  // PAGE
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Theme(data: AdminDesign.theme, child: Scaffold(
      backgroundColor: AdminColors.adminBackground, body: _buildModernUsers()));
  }

  Widget _buildUserSearchField() {
    return TextField(
      controller: searchController,
      onChanged: searchUsers,
      decoration: InputDecoration(
        hintText: 'Search users...',
        hintStyle: const TextStyle(
          color: AdminColors.adminTextMuted,
          fontSize: 12,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: AdminColors.adminTextMuted,
        ),
        suffixIcon: searchText.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () { searchController.clear(); searchUsers(''); },
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
        filled: true,
        fillColor: const Color(0xFFF7F9FC),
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
            width: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterDropdown({
    required String label,
    required String value,
    required List<DropdownMenuItem<String>> items,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    final availableValues = items.map((item) => item.value).toSet();
    final safeValue = availableValues.contains(value) ? value : 'ALL';

    return DropdownButtonFormField<String>(
      value: safeValue,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 19),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: AdminColors.adminTextMuted),
        filled: true,
        fillColor: const Color(0xFFF7F9FC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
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
            width: 1.4,
          ),
        ),
      ),
      style: const TextStyle(
        color: AdminColors.adminText,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      items: items,
      onChanged: onChanged,
    );
  }

  Widget _buildClearFiltersButton() {
    return SizedBox(
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _clearUserFilters,
        icon: const Icon(Icons.filter_alt_off_outlined, size: 17),
        label: const Text('Clear filters'),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AdminColors.adminPrimary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  List<DropdownMenuItem<String>> _departmentFilterItems() {
    final items = <DropdownMenuItem<String>>[
      const DropdownMenuItem(
        value: 'ALL',
        child: Text('All Departments'),
      ),
    ];

    final seen = <String>{};
    for (final department in departments) {
      if (department is! Map) continue;

      final code = (department['code'] ?? '').toString().trim();
      final name = (department['name'] ?? '').toString().trim();
      final value = code.isNotEmpty ? code.toUpperCase() : name.toUpperCase();
      if (value.isEmpty || !seen.add(value)) continue;

      items.add(
        DropdownMenuItem(
          value: value,
          child: Text(
            code.isEmpty ? name : '$code - $name',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    return items;
  }

  List<DropdownMenuItem<String>> _roleFilterItems() {
    const roles = <Map<String, String>>[
      {'value': 'ALL', 'label': 'All Roles'},
      {'value': 'ADMIN', 'label': 'Administrator'},
      {'value': 'OSAS', 'label': 'OSAS Officer'},
      {'value': 'DEPT_HEAD', 'label': 'Department Head'},
      {'value': 'INSTRUCTOR', 'label': 'Faculty / Professor'},
      {'value': 'STUDENT', 'label': 'Student'},
      {'value': 'APPLICANT', 'label': 'Applicant'},
    ];

    return roles
        .map(
          (role) => DropdownMenuItem<String>(
            value: role['value'],
            child: Text(role['label']!),
          ),
        )
        .toList();
  }

  List<DropdownMenuItem<String>> _statusFilterItems() {
    return const [
      DropdownMenuItem(value: 'ALL', child: Text('All Status')),
      DropdownMenuItem(value: 'ACTIVE', child: Text('Active')),
      DropdownMenuItem(value: 'INACTIVE', child: Text('Inactive')),
    ];
  }

  Widget _buildUserManagementHeader({
    required bool isMobile,
  }) {
    return Container(
      width: double.infinity,
      constraints:
          BoxConstraints(
        minHeight:
            isMobile ? 118 : 126,
      ),
      clipBehavior:
          Clip.antiAlias,
      decoration: BoxDecoration(
        color: AdminColors.adminPrimary,
        borderRadius:
            BorderRadius.circular(
          18,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.20,
              child: Image.asset(
                'assets/images/enverga_login_background.png',
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AdminColors.adminPrimary,
                    AdminColors.adminPrimary.withValues(alpha: 0.88),
                    Colors.transparent,
                  ],
                  stops: const [0, 0.48, 1],
                ),
              ),
            ),
          ),
          Positioned(
            right: -24,
            top: -42,
            child: Container(
              width: 150,
              height: 150,
              decoration:
                  BoxDecoration(
                shape:
                    BoxShape.circle,
                color: Colors.white
                    .withValues(
                  alpha: 0.055,
                ),
              ),
            ),
          ),
          Positioned(
            right: 76,
            bottom: -70,
            child: Container(
              width: 132,
              height: 132,
              decoration:
                  BoxDecoration(
                shape:
                    BoxShape.circle,
                color: Colors.white
                    .withValues(
                  alpha: 0.035,
                ),
              ),
            ),
          ),
          Padding(
            padding:
                EdgeInsets.symmetric(
              horizontal:
                  isMobile ? 16 : 20,
              vertical:
                  isMobile ? 15 : 17,
            ),
            child: Row(
              children: [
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
                        'USER MANAGEMENT',
                        style:
                            TextStyle(
                          color:
                              Colors.white
                                  .withValues(
                            alpha: 0.72,
                          ),
                          fontSize:
                              isMobile
                                  ? 9.5
                                  : 10.5,
                          fontWeight:
                              FontWeight
                                  .w700,
                          letterSpacing:
                              0.8,
                        ),
                      ),
                      const SizedBox(
                        height: 5,
                      ),
                      Text(
                        'User Management',
                        style:
                            TextStyle(
                          color:
                              Colors.white,
                          fontSize:
                              isMobile
                                  ? 22
                                  : 28,
                          height: 1.05,
                          fontWeight:
                              FontWeight
                                  .w900,
                        ),
                      ),
                      const SizedBox(
                        height: 6,
                      ),
                      Text(
                        'Manage system users, roles, and department assignments.',
                        maxLines:
                            isMobile
                                ? 2
                                : 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            TextStyle(
                          color:
                              Colors.white
                                  .withValues(
                            alpha: 0.78,
                          ),
                          fontSize:
                              isMobile
                                  ? 10.5
                                  : 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  width: 16,
                ),
                ElevatedButton.icon(
                  onPressed:
                      showAddUserDialog,
                  icon: const Icon(
                    Icons
                        .person_add_alt_1_rounded,
                    size: 18,
                  ),
                  label: Text(
                    isMobile
                        ? 'Add'
                        : 'Add User',
                  ),
                  style:
                      ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor:
                        Colors.white,
                    foregroundColor:
                        AdminColors
                            .adminPrimary,
                    padding:
                        EdgeInsets.symmetric(
                      horizontal:
                          isMobile
                              ? 13
                              : 16,
                      vertical: 13,
                    ),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        11,
                      ),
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

  Widget _userSummaryCard({
    required IconData icon,
    required String label,
    required String value,
    required Color background,
    required Color iconBackground,
    required Color iconColor,
  }) {
    return Container(
      constraints:
          const BoxConstraints(
        minHeight: 86,
      ),
      padding:
          const EdgeInsets.all(
        13,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color:
              AdminColors.adminBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(
              color: iconBackground,
              borderRadius:
                  BorderRadius.circular(
                13,
              ),
            ),
            child: Icon(
              icon,
              size: 21,
              color: iconColor,
            ),
          ),
          const SizedBox(
            width: 14,
          ),
          Column(
            mainAxisAlignment:
                MainAxisAlignment.center,
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style:
                    const TextStyle(
                  color: AdminColors
                      .adminText,
                  fontSize: 22,
                  fontWeight:
                      FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(
                height: 6,
              ),
              Text(
                label,
                style:
                    const TextStyle(
                  color: AdminColors
                      .adminTextMuted,
                  fontSize: 10.5,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  // =========================================================
  // MOBILE USER LIST
  // =========================================================

  Widget _buildMobileUserList() {
    return ListView.separated(
      padding:
          const EdgeInsets.only(
        bottom: 16,
      ),
      itemCount:
          filteredUsers.length,
      separatorBuilder:
          (context, index) =>
              const SizedBox(
        height: 10,
      ),
      itemBuilder:
          (context, index) {
        final user =
            filteredUsers[index];

        final firstName =
            (user['first_name'] ??
                    '')
                .toString();

        final lastName =
            (user['last_name'] ??
                    '')
                .toString();

        final email =
            (user['email'] ?? '')
                .toString();

        final role =
            (user['role'] ??
                    'STUDENT')
                .toString();

        final isActive =
            user['is_active'] ==
            true;

        final fullName =
            '$firstName $lastName'
                .trim();

        return Container(
          width: double.infinity,
          padding:
              const EdgeInsets.all(
            14,
          ),
          decoration:
              BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: AdminColors
                  .adminBorder,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment:
                        Alignment.center,
                    decoration:
                        BoxDecoration(
                      color:
                          AdminColors
                              .adminPrimary
                              .withValues(
                        alpha: 0.10,
                      ),
                      borderRadius:
                          BorderRadius
                              .circular(
                        12,
                      ),
                    ),
                    child: Text(
                      _initials(
                        firstName,
                        lastName,
                        email,
                      ),
                      style:
                          const TextStyle(
                        color: AdminColors
                            .adminPrimary,
                        fontSize: 11,
                        fontWeight:
                            FontWeight
                                .w800,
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
                          fullName
                                  .isEmpty
                              ? 'Unnamed User'
                              : fullName,
                          maxLines: 1,
                          overflow:
                              TextOverflow
                                  .ellipsis,
                          style:
                              const TextStyle(
                            color:
                                AdminColors
                                    .adminText,
                            fontSize: 14,
                            fontWeight:
                                FontWeight
                                    .w800,
                          ),
                        ),
                        const SizedBox(
                          height: 3,
                        ),
                        Text(
                          email,
                          maxLines: 1,
                          overflow:
                              TextOverflow
                                  .ellipsis,
                          style:
                              const TextStyle(
                            color:
                                AdminColors
                                    .adminTextMuted,
                            fontSize: 11,
                          ),
                        ),
                        if ((user['student_number'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            (user['student_number'] ?? '').toString(),
                            style: const TextStyle(
                              color: AdminColors.adminPrimary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<
                      String>(
                    tooltip:
                        'User actions',
                    color:
                        Colors.white,
                    onSelected: (value) {
                      if (value == 'edit') {
                        showEditUserDialog(user);
                      } else if (value == 'create_student') {
                        showCreateStudentAccountDialog(user);
                      } else if (value == 'send_login') {
                        showSendStudentLoginDialog(user);
                      } else if (value == 'delete') {
                        showDeleteUserDialog(user);
                      }
                    },
                    itemBuilder: (context) => [
                      if (role == 'APPLICANT')
                        const PopupMenuItem(
                          value: 'create_student',
                          child: Row(
                            children: [
                              Icon(
                                Icons.school_outlined,
                                size: 18,
                                color: AdminColors.adminPrimary,
                              ),
                              SizedBox(width: 10),
                              Text('Create Student Account'),
                            ],
                          ),
                        ),
                      if (role == 'STUDENT' &&
                          (user['school_email'] ?? '').toString().isNotEmpty)
                        const PopupMenuItem(
                          value: 'send_login',
                          child: Row(
                            children: [
                              Icon(
                                Icons.send_outlined,
                                size: 18,
                                color: AdminColors.adminPrimary,
                              ),
                              SizedBox(width: 10),
                              Text('Send Student Login'),
                            ],
                          ),
                        ),
                      PopupMenuItem(
                        value:
                            'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons
                                  .edit_outlined,
                              size: 18,
                              color: AdminColors
                                  .adminPrimary,
                            ),
                            SizedBox(
                              width: 10,
                            ),
                            Text(
                              'Edit User',
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value:
                            'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons
                                  .delete_outline,
                              size: 18,
                              color: AdminColors
                                  .adminDanger,
                            ),
                            SizedBox(
                              width: 10,
                            ),
                            Text(
                              'Delete User',
                              style:
                                  TextStyle(
                                color:
                                    AdminColors
                                        .adminDanger,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(
                height: 12,
              ),
              Row(
                children: [
                  _roleBadge(
                    role,
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  _statusBadge(
                    isActive,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }


  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AdminColors.adminBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 54, color: AdminColors.adminTextMuted),

            SizedBox(height: 12),

            Text(
              'No users found',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AdminColors.adminText,
              ),
            ),

            SizedBox(height: 5),

            Text(
              'Try adding a new user or changing your search.',
              style: TextStyle(fontSize: 12, color: AdminColors.adminTextMuted),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // USER TABLE
  // =========================================================

  Widget _buildUserTable() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color:
              AdminColors.adminBorder,
        ),
      ),
      clipBehavior:
          Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 50,
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 18,
            ),
            decoration:
                const BoxDecoration(
              color: Color(
                0xFFF7F9FC,
              ),
              border: Border(
                bottom: BorderSide(
                  color: AdminColors
                      .adminBorder,
                ),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'NAME',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight:
                          FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AdminColors
                          .adminTextMuted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'EMAIL',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight:
                          FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AdminColors
                          .adminTextMuted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'ROLE',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight:
                          FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AdminColors
                          .adminTextMuted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'DEPARTMENT',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AdminColors.adminTextMuted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'STATUS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight:
                          FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AdminColors
                          .adminTextMuted,
                    ),
                  ),
                ),
                SizedBox(
                  width: 148,
                  child: Text(
                    'ACTIONS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight:
                          FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AdminColors
                          .adminTextMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child:
                ListView.separated(
              itemCount:
                  filteredUsers.length,
              separatorBuilder:
                  (context, index) =>
                      const Divider(
                height: 1,
                thickness: 1,
                color: AdminColors
                    .adminBorder,
              ),
              itemBuilder:
                  (context, index) {
                final user =
                    filteredUsers[
                        index];

                final firstName =
                    (user['first_name'] ??
                            '')
                        .toString();

                final lastName =
                    (user['last_name'] ??
                            '')
                        .toString();

                final email =
                    (user['email'] ??
                            '')
                        .toString();

                final role =
                    (user['role'] ??
                            'STUDENT')
                        .toString();

                final departmentCode =
                    (user['department_code'] ?? '').toString();
                final departmentName =
                    (user['department_name'] ?? '').toString();
                final departmentLabel = departmentCode.isNotEmpty
                    ? departmentCode
                    : (departmentName.isNotEmpty ? departmentName : '—');

                final isActive =
                    user['is_active'] ==
                    true;

                final fullName =
                    '$firstName $lastName'
                        .trim();

                return Container(
                  constraints:
                      const BoxConstraints(
                    minHeight: 64,
                  ),
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height:
                                  36,
                              alignment:
                                  Alignment
                                      .center,
                              decoration:
                                  BoxDecoration(
                                color: AdminColors
                                    .adminPrimary
                                    .withValues(
                                  alpha:
                                      0.10,
                                ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  10,
                                ),
                              ),
                              child:
                                  Text(
                                _initials(
                                  firstName,
                                  lastName,
                                  email,
                                ),
                                style:
                                    const TextStyle(
                                  color:
                                      AdminColors
                                          .adminPrimary,
                                  fontSize:
                                      10,
                                  fontWeight:
                                      FontWeight
                                          .w800,
                                ),
                              ),
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            Expanded(
                              child:
                                  Text(
                                fullName
                                        .isEmpty
                                    ? 'Unnamed User'
                                    : fullName,
                                overflow:
                                    TextOverflow
                                        .ellipsis,
                                style:
                                    const TextStyle(
                                  color:
                                      AdminColors
                                          .adminText,
                                  fontSize:
                                      12.5,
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
                        flex: 3,
                        child: Text(
                          email,
                          overflow:
                              TextOverflow
                                  .ellipsis,
                          style:
                              const TextStyle(
                            color:
                                AdminColors
                                    .adminTextMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),

                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment:
                              Alignment
                                  .centerLeft,
                          child:
                              _roleBadge(
                            role,
                          ),
                        ),
                      ),

                      Expanded(
                        flex: 2,
                        child: Text(
                          departmentLabel,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AdminColors.adminTextMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment:
                              Alignment
                                  .centerLeft,
                          child:
                              _statusBadge(
                            isActive,
                          ),
                        ),
                      ),

                      SizedBox(
                        width: 148,
                        child: Row(
                          children: [
                            if (role == 'APPLICANT') ...[
                              _userActionButton(
                                tooltip: 'Create student account',
                                icon: Icons.school_outlined,
                                foreground: AdminColors.adminPrimary,
                                background: AdminColors.adminPrimary.withValues(alpha: 0.08),
                                onPressed: () {
                                  showCreateStudentAccountDialog(user);
                                },
                              ),
                              const SizedBox(width: 7),
                            ] else if (role == 'STUDENT' &&
                                (user['school_email'] ?? '').toString().isNotEmpty) ...[
                              _userActionButton(
                                tooltip: 'Send student login',
                                icon: Icons.send_outlined,
                                foreground: AdminColors.adminPrimary,
                                background: AdminColors.adminPrimary.withValues(alpha: 0.08),
                                onPressed: () {
                                  showSendStudentLoginDialog(user);
                                },
                              ),
                              const SizedBox(width: 7),
                            ],
                            _userActionButton(
                              tooltip:
                                  'Edit user',
                              icon: Icons
                                  .edit_outlined,
                              foreground:
                                  AdminColors
                                      .adminPrimary,
                              background:
                                  AdminColors
                                      .adminPrimary
                                      .withValues(
                                alpha:
                                    0.08,
                              ),
                              onPressed:
                                  () {
                                showEditUserDialog(
                                  user,
                                );
                              },
                            ),
                            const SizedBox(
                              width: 7,
                            ),
                            _userActionButton(
                              tooltip:
                                  'Delete user',
                              icon: Icons
                                  .delete_outline,
                              foreground:
                                  AdminColors
                                      .adminDanger,
                              background:
                                  AdminColors
                                      .adminDanger
                                      .withValues(
                                alpha:
                                    0.08,
                              ),
                              onPressed:
                                  () {
                                showDeleteUserDialog(
                                  user,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _userActionButton({
    required String tooltip,
    required IconData icon,
    required Color foreground,
    required Color background,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        borderRadius:
            BorderRadius.circular(
          9,
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius:
              BorderRadius.circular(
            9,
          ),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              icon,
              size: 18,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }


  // =========================================================
  // INITIALS
  // =========================================================

  String _initials(String firstName, String lastName, String email) {
    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '${firstName[0]}${lastName[0]}'.toUpperCase();
    }

    if (firstName.isNotEmpty) {
      return firstName[0].toUpperCase();
    }

    if (email.isNotEmpty) {
      return email[0].toUpperCase();
    }

    return '?';
  }

  // =========================================================
  // ROLE BADGE
  // =========================================================

  Widget _roleBadge(String role) {
    String text;

    switch (role) {
      case 'ADMIN':
        text = 'admin';
        break;

      case 'OSAS':
        text = 'osas';
        break;

      case 'DEPT_HEAD':
        text = 'dept head';
        break;

      case 'INSTRUCTOR':
        text = 'instructor';
        break;

      case 'STUDENT':
        text = 'student';
        break;

      case 'APPLICANT':
        text = 'applicant';
        break;

      default:
        text = role.toLowerCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: AdminColors.adminPrimary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AdminColors.adminPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // =========================================================
  // STATUS BADGE
  // =========================================================

  Widget _statusBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: active
            ? AdminColors.adminSuccess.withValues(alpha: 0.10)
            : AdminColors.adminDanger.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'Active' : 'Inactive',
        style: TextStyle(
          color: active ? AdminColors.adminSuccess : AdminColors.adminDanger,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Future<void> loadDepartments() async {
    setState(() {
      _isLoadingDepartments = true;
    });

    try {
      final data = await UserService.getDepartments(widget.token);

      if (!mounted) return;

      setState(() {
        departments = data;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load departments.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingDepartments = false;
        });
      }
    }
  }
}
