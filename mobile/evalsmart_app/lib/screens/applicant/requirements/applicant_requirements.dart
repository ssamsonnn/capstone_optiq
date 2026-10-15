part of '../applicant_dashboard.dart';

extension _ApplicantRequirementsActions on _ApplicantDashboardState {
  Future<void> _loadApplicantAdmissionIntakes() async {
    if (!mounted) return;
    setState(() { _isLoadingRequirements = true; _dashboardRequirementsError = false; });

    try {
      final intakes = await AuthService.getApplicantAdmissionIntakes(
        widget.token,
      );

      if (!mounted) return;

      int? selectedIntakeId;

      if (intakes.isNotEmpty) {
        final appliedIntakes = intakes.where(
          (intake) => intake['has_applied'] == true,
        );

        if (appliedIntakes.isNotEmpty) {
          selectedIntakeId = appliedIntakes.first['id'];
        } else {
          selectedIntakeId = intakes.first['id'];
        }
      }

      setState(() {
        _admissionIntakes = intakes;
        _selectedIntakeId = selectedIntakeId;
      });

      if (selectedIntakeId == null) {
        setState(() {
          _admissionRequirements = [];
          _applicantApplication = null;
          _isLoadingRequirements = false;
        });
        return;
      }

      final selectedIntake = intakes.firstWhere(
        (intake) => intake['id'] == selectedIntakeId,
      );

      final hasApplied = selectedIntake['has_applied'] == true;

      if (hasApplied) {
        await _loadAdmissionRequirements();
      } else {
        if (!mounted) return;

        setState(() {
          _admissionRequirements = [];
          _applicantApplication = null;
          _isLoadingRequirements = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { _isLoadingRequirements = false; _dashboardRequirementsError = true; });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to load admission applications: $e',
          ),
        ),
      );
    }
  }

  Future<void> _selectAdmissionIntake(int intakeId) async {
    setState(() {
      _selectedIntakeId = intakeId;
      _admissionRequirements = [];
      _applicantApplication = null;
      _pendingRequirementFiles.clear();
      _isLoadingRequirements = true;
    });

    final selectedIntake = _admissionIntakes.firstWhere(
      (intake) => intake['id'] == intakeId,
    );

    final hasApplied = selectedIntake['has_applied'] == true;

    if (hasApplied) {
      await _loadAdmissionRequirements();
    } else {
      if (!mounted) return;

      setState(() {
        _isLoadingRequirements = false;
      });
    }
  }

  Future<void> _applyToSelectedAdmissionIntake() async {
    final intakeId = _selectedIntakeId;

    if (intakeId == null || _isApplyingToIntake) {
      return;
    }

    List<dynamic> programs;

    try {
      programs = await AuthService.getAdmissionPrograms(
        widget.token,
        isActive: true,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to load available programs: $e',
          ),
        ),
      );
      return;
    }

    if (!mounted) return;

    if (programs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No active admission programs are available yet.',
          ),
        ),
      );
      return;
    }

    final currentProgramId =
        _applicantApplication?['program'] as int?;

    int? selectedProgramId = currentProgramId;
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            dynamic selectedProgram;

            for (final program in programs) {
              if (program['id'] == selectedProgramId) {
                selectedProgram = program;
                break;
              }
            }

            final departmentName =
                selectedProgram?['department_name']
                    ?.toString()
                    .trim() ??
                '';

            final departmentCode =
                selectedProgram?['department_code']
                    ?.toString()
                    .trim() ??
                '';

            final departmentLabel =
                departmentCode.isNotEmpty &&
                        departmentName.isNotEmpty
                    ? '$departmentCode - $departmentName'
                    : departmentName.isNotEmpty
                        ? departmentName
                        : departmentCode.isNotEmpty
                            ? departmentCode
                            : 'Select a program first';

            Future<void> saveApplication() async {
              if (selectedProgramId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Please select the program you are applying for.',
                    ),
                  ),
                );
                return;
              }

              setDialogState(() {
                isSaving = true;
              });

              setState(() {
                _isApplyingToIntake = true;
              });

              try {
                final response =
                    await AuthService.applyToAdmissionIntake(
                  widget.token,
                  intakeId,
                  selectedProgramId!,
                );

                if (!mounted) return;

                Navigator.of(dialogContext).pop();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      response['message']?.toString() ??
                          'Admission application saved successfully.',
                    ),
                  ),
                );

                await _loadApplicantAdmissionIntakes();
              } catch (e) {
                if (!mounted) return;

                setDialogState(() {
                  isSaving = false;
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Failed to save admission application: $e',
                    ),
                  ),
                );
              } finally {
                if (mounted) {
                  setState(() {
                    _isApplyingToIntake = false;
                  });
                }
              }
            }

            return AlertDialog(
              title: Text(
                currentProgramId == null
                    ? 'Select Program'
                    : 'Change Program',
              ),
              content: SizedBox(
                width: 560,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Choose the course/program you are applying for. This program will also be used for your admission exam qualification criteria.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textGray,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: selectedProgramId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Program / Course',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(
                            Icons.school_outlined,
                          ),
                        ),
                        items: programs
                            .map<DropdownMenuItem<int>>(
                              (program) {
                                final name =
                                    program['name']
                                            ?.toString()
                                            .trim() ??
                                        '';
                                final code =
                                    program['code']
                                            ?.toString()
                                            .trim() ??
                                        '';

                                final label =
                                    name.isNotEmpty && code.isNotEmpty
                                        ? '$name ($code)'
                                        : name.isNotEmpty
                                            ? name
                                            : code;

                                return DropdownMenuItem<int>(
                                  value: program['id'] as int,
                                  child: Text(
                                    label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              },
                            )
                            .toList(),
                        onChanged: isSaving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedProgramId = value;
                                });
                              },
                      ),
                      const SizedBox(height: 14),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Department',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(
                            Icons.apartment_outlined,
                          ),
                        ),
                        child: Text(
                          departmentLabel,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selectedProgram == null
                                ? AppColors.textGray
                                : AppColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.of(dialogContext).pop();
                        },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : saveApplication,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.adminPrimary,
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          currentProgramId == null
                              ? 'Apply for Admission'
                              : 'Save Program',
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _loadAdmissionRequirements() async {
    if (!mounted) return;
    setState(() { _isLoadingRequirements = true; _dashboardRequirementsError = false; });
    final intakeId = _selectedIntakeId;

    if (intakeId == null) {
      if (!mounted) return;

      setState(() {
        _admissionRequirements = [];
        _applicantApplication = null;
        _isLoadingRequirements = false;
      });

      return;
    }

    setState(() {
      _isLoadingRequirements = true;
    });

    try {
      final requirements =
          await AuthService.getAdmissionRequirements(
        widget.token,
        intakeId,
      );

      final application =
          await AuthService.getMyApplicantApplication(
        widget.token,
        intakeId,
      );

      if (!mounted) return;

      setState(() {
        _admissionRequirements = requirements;
        _applicantApplication = application;
        _isLoadingRequirements = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _isLoadingRequirements = false; _dashboardRequirementsError = true; });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to load admission requirements: $e',
          ),
        ),
      );
    }
  }

  bool _requirementsLocked(String status) {
    return status == 'FOR_VERIFICATION' ||
        status == 'VERIFIED';
  }

  String _prettyStatus(String value) {
    return value.replaceAll('_', ' ');
  }

  Future<void> _addPickedRequirementFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'jpg',
        'jpeg',
        'png',
      ],
      withData: true,
    );

    if (result == null) return;

    final incoming = <Map<String, dynamic>>[];

    for (final file in result.files) {
      if (file.bytes == null) {
        continue;
      }

      if (file.size > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${file.name} exceeds the 5 MB limit.',
              ),
            ),
          );
        }

        continue;
      }

      incoming.add({
        'name': file.name,
        'bytes': file.bytes!,
        'size': file.size,
        'requirementId': null,
      });
    }

    if (incoming.isNotEmpty && mounted) {
      setState(() {
        _pendingRequirementFiles.addAll(incoming);
      });
    }
  }

  Future<void> _addDroppedRequirementFiles(
    List<dynamic> files,
  ) async {
    final incoming = <Map<String, dynamic>>[];

    const allowed = {
      'pdf',
      'jpg',
      'jpeg',
      'png',
    };

    for (final file in files) {
      final name = file.name.toString();

      final ext = name.contains('.')
          ? name.split('.').last.toLowerCase()
          : '';

      if (!allowed.contains(ext)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$name is not a supported file type.',
              ),
            ),
          );
        }

        continue;
      }

      final bytes = await file.readAsBytes();

      if (bytes.length > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$name exceeds the 5 MB limit.',
              ),
            ),
          );
        }

        continue;
      }

      incoming.add({
        'name': name,
        'bytes': bytes,
        'size': bytes.length,
        'requirementId': null,
      });
    }

    if (incoming.isNotEmpty && mounted) {
      setState(() {
        _pendingRequirementFiles.addAll(incoming);
      });
    }
  }

  Future<void> _uploadPendingRequirementFiles() async {
    if (_selectedIntakeId == null) return;

    if (_pendingRequirementFiles.isNotEmpty) {
      final missing = _pendingRequirementFiles.any(
        (file) => file['requirementId'] == null,
      );

      if (missing) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Assign a requirement to every selected file first.',
            ),
          ),
        );
        return;
      }
    }

    setState(() {
      _isUploadingRequirementFiles = true;
      _isSubmittingRequirements = true;
    });

    try {
      for (final item in List<Map<String, dynamic>>.from(
        _pendingRequirementFiles,
      )) {
        await AuthService.uploadAdmissionRequirement(
          widget.token,
          intakeId: _selectedIntakeId!,
          requirementId: item['requirementId'] as int,
          fileBytes: List<int>.from(item['bytes'] as List),
          fileName: item['name'].toString(),
        );
      }

      await AuthService.submitAdmissionRequirements(
        widget.token,
        _selectedIntakeId!,
      );

      if (!mounted) return;

      setState(() {
        _pendingRequirementFiles.clear();
      });

      await _loadAdmissionRequirements();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Requirements submitted for verification.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submission failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingRequirementFiles = false;
          _isSubmittingRequirements = false;
        });
      }
    }
  }

  Widget _buildAdmissionRequirementsPage() {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    if (_isLoadingRequirements) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.adminPrimary),
      );
    }

    if (_admissionIntakes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No active admission application is available yet.',
          style: TextStyle(color: AppColors.textGray),
        ),
      );
    }

    final selectedIntake = _admissionIntakes.firstWhere(
      (intake) => intake['id'] == _selectedIntakeId,
      orElse: () => _admissionIntakes.first,
    );

    final hasApplied = selectedIntake['has_applied'] == true;
    final isOpen = selectedIntake['is_open'] == true;
    final applicationStatus =
        (_applicantApplication?['verification_status']?.toString() ??
                selectedIntake['verification_status']?.toString() ??
                'NOT_SUBMITTED')
            .toUpperCase();
    final applicationRemarks =
        _applicantApplication?['remarks']?.toString() ?? '';
    final submissions =
        (_applicantApplication?['requirements'] as List<dynamic>?) ?? [];
    final locked = _requirementsLocked(applicationStatus);
    final appliedProgramName =
        _applicantApplication?['program_name']?.toString().trim() ??
        selectedIntake['program_name']?.toString().trim() ??
        '';
    final appliedProgramCode =
        _applicantApplication?['program_code']?.toString().trim() ??
        selectedIntake['program_code']?.toString().trim() ??
        '';
    final appliedProgramDepartmentName =
        _applicantApplication?['program_department_name']
                ?.toString()
                .trim() ??
            selectedIntake['program_department_name']
                ?.toString()
                .trim() ??
            '';
    final appliedProgramDepartmentCode =
        _applicantApplication?['program_department_code']
                ?.toString()
                .trim() ??
            selectedIntake['program_department_code']
                ?.toString()
                .trim() ??
            '';

    Map<String, dynamic>? submissionFor(int requirementId) {
      for (final raw in submissions) {
        if (raw['requirement'] == requirementId) {
          return Map<String, dynamic>.from(raw);
        }
      }
      return null;
    }

    Color statusColor(String status) {
      if (status == 'VERIFIED' || status == 'VALID') {
        return const Color(0xFF15803D);
      }
      if (status == 'FOR_VERIFICATION' || status == 'PENDING') {
        return const Color(0xFFB45309);
      }
      if (status == 'INCOMPLETE' || status == 'INVALID') {
        return const Color(0xFFB91C1C);
      }
      return AppColors.textGray;
    }

    Widget statusBadge(String status) {
      final color = statusColor(status);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          _prettyStatus(status),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      );
    }

    final submittedRows = submissions.where((raw) {
      final fileValue = raw['file'] ?? raw['file_name'] ?? raw['filename'];
      final reviewStatus = raw['review_status']?.toString().toUpperCase();
      return (fileValue?.toString().trim().isNotEmpty ?? false) ||
          (reviewStatus != null && reviewStatus != 'NOT_UPLOADED');
    }).toList();
    final submittedRequirementKeys = submittedRows
        .map((raw) => raw['requirement']?.toString() ?? raw['id']?.toString())
        .whereType<String>()
        .toSet();
    final totalRequirements = _admissionRequirements.length;
    final submittedCount = totalRequirements == 0
        ? submittedRows.length
        : (submittedRequirementKeys.isNotEmpty
              ? submittedRequirementKeys.length
              : submittedRows.length)
            .clamp(0, totalRequirements);
    final isVerifiedStatus =
        applicationStatus == 'VERIFIED' || applicationStatus == 'VALID';
    final needsUpdateStatus = applicationStatus == 'INCOMPLETE' ||
        applicationStatus == 'INVALID' ||
        applicationStatus == 'REJECTED';
    final summaryStatusColor = statusColor(applicationStatus);
    final summaryStatusLabel = _prettyStatus(applicationStatus);
    final summaryDocumentText = totalRequirements == 0
        ? '$submittedCount submitted'
        : '$submittedCount of $totalRequirements submitted';
    final summaryActionLabel = !hasApplied
        ? 'Start Application'
        : isVerifiedStatus
            ? 'View Exam Schedule'
            : needsUpdateStatus
                ? 'Review Requirements'
                : 'View Requirements';
    final summaryActionDestination = isVerifiedStatus
        ? 'Exam Schedule'
        : 'Admission Requirements';

    Widget buildApplicationSummaryCard() {
      final nextStepTitle = !hasApplied
          ? 'Start your application'
          : isVerifiedStatus
              ? 'Proceed to exam scheduling'
              : needsUpdateStatus
                  ? 'Update your requirements'
                  : 'Await OSAS verification';
      final nextStepDescription = !hasApplied
          ? 'Choose an admission application to begin.'
          : isVerifiedStatus
              ? 'Your requirements are verified. You can now view available exam schedules.'
              : needsUpdateStatus
                  ? 'Review the OSAS remarks and resubmit the requested documents.'
                  : 'Your submitted documents are being reviewed by OSAS.';

      Widget summaryRow({
        required IconData icon,
        required Color iconColor,
        required String label,
        required String value,
        String? detail,
      }) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: .10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: label == 'Status'
                            ? iconColor
                            : AppColors.textDark,
                      ),
                    ),
                    if (detail != null && detail.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        detail,
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.3,
                          color: AppColors.textGray,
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

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Application Summary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.adminPrimary,
              ),
            ),
            const SizedBox(height: 16),
            summaryRow(
              icon: isVerifiedStatus
                  ? Icons.check_circle_outline
                  : needsUpdateStatus
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline,
              iconColor: summaryStatusColor,
              label: 'Status',
              value: summaryStatusLabel,
              detail: applicationRemarks.isNotEmpty
                  ? applicationRemarks
                  : 'Current application verification status.',
            ),
            const Divider(height: 1),
            const SizedBox(height: 16),
            summaryRow(
              icon: Icons.description_outlined,
              iconColor: AppColors.adminPrimary,
              label: 'Documents',
              value: summaryDocumentText,
              detail: totalRequirements == 0
                  ? 'No requirement list is available yet.'
                  : submittedCount >= totalRequirements
                      ? 'All required documents have been submitted.'
                      : '${totalRequirements - submittedCount} document(s) still need to be submitted.',
            ),
            const Divider(height: 1),
            const SizedBox(height: 16),
            summaryRow(
              icon: Icons.school_outlined,
              iconColor: AppColors.adminPrimary,
              label: 'Applied Program',
              value: appliedProgramName.isNotEmpty
                  ? appliedProgramName
                  : 'No program selected',
              detail: appliedProgramDepartmentName.isNotEmpty
                  ? '${appliedProgramDepartmentCode.isNotEmpty ? '$appliedProgramDepartmentCode • ' : ''}$appliedProgramDepartmentName'
                  : appliedProgramCode,
            ),
            const SizedBox(height: 2),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _dashboardNavigate(summaryActionDestination),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: Icon(
                  isVerifiedStatus
                      ? Icons.calendar_month_outlined
                      : Icons.folder_open_outlined,
                  size: 17,
                ),
                label: Text(
                  summaryActionLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4F5),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFF6D8DE)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: AppColors.adminPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Next Step',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textGray,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          nextStepTitle,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          nextStepDescription,
                          style: const TextStyle(
                            fontSize: 11,
                            height: 1.3,
                            color: AppColors.textGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: isMobile
          ? const EdgeInsets.fromLTRB(16, 18, 16, 18)
          : PortalHeader.pagePadding,
      child: Align(
        // Keep the page content beside the fixed sidebar instead of centering
        // it across the available workspace.
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AdminPageHeading(
                title: 'Admission Requirements',
                subtitle:
                    'Upload and submit your admission documents for OSAS verification.',
              ),
              const SizedBox(height: 22),

              LayoutBuilder(
                builder: (context, layoutConstraints) {
                  final wideLayout =
                      !isMobile && layoutConstraints.maxWidth >= 1000;
                  final mainContent = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 620;
                    final dropdown = DropdownButtonFormField<int>(
                      initialValue: _selectedIntakeId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Admission Application',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 13,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: _admissionIntakes.map<DropdownMenuItem<int>>(
                        (intake) {
                          final year = (intake['school_year'] ?? '').toString();
                          return DropdownMenuItem<int>(
                            value: intake['id'] as int,
                            child: Text(
                              '${intake['title'] ?? 'Admission'}${year.isEmpty ? '' : ' • $year'}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        },
                      ).toList(),
                      onChanged: (value) {
                        if (value != null) _selectAdmissionIntake(value);
                      },
                    );

                    final action = !hasApplied
                        ? ElevatedButton(
                            onPressed: !isOpen || _isApplyingToIntake
                                ? null
                                : _applyToSelectedAdmissionIntake,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.adminPrimary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                            ),
                            child: Text(
                              _isApplyingToIntake
                                  ? 'Applying...'
                                  : isOpen
                                      ? 'Apply'
                                      : 'Closed',
                            ),
                          )
                        : statusBadge(applicationStatus);

                    if (compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          dropdown,
                          const SizedBox(height: 10),
                          action,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: dropdown),
                        const SizedBox(width: 12),
                        action,
                      ],
                    );
                  },
                ),
              ),

              if (!hasApplied) ...[
                const SizedBox(height: 14),
                const Text(
                  'Select the course/program you want to apply for before uploading admission requirements.',
                  style: TextStyle(color: AppColors.textGray),
                ),
              ] else ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 650;

                      final programInfo = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Applied Program',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textGray,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            appliedProgramName.isNotEmpty &&
                                    appliedProgramCode.isNotEmpty
                                ? '$appliedProgramName ($appliedProgramCode)'
                                : appliedProgramName.isNotEmpty
                                    ? appliedProgramName
                                    : 'No program selected',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          if (
                            appliedProgramDepartmentName.isNotEmpty ||
                            appliedProgramDepartmentCode.isNotEmpty
                          ) ...[
                            const SizedBox(height: 3),
                            Text(
                              appliedProgramDepartmentCode.isNotEmpty &&
                                      appliedProgramDepartmentName.isNotEmpty
                                  ? '$appliedProgramDepartmentCode - $appliedProgramDepartmentName'
                                  : appliedProgramDepartmentName.isNotEmpty
                                      ? appliedProgramDepartmentName
                                      : appliedProgramDepartmentCode,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textGray,
                              ),
                            ),
                          ],
                        ],
                      );

                      final changeButton = OutlinedButton.icon(
                        onPressed: locked || _isApplyingToIntake
                            ? null
                            : _applyToSelectedAdmissionIntake,
                        icon: const Icon(
                          Icons.swap_horiz_rounded,
                          size: 17,
                        ),
                        label: Text(
                          appliedProgramName.isEmpty
                              ? 'Select Program'
                              : 'Change Program',
                        ),
                      );

                      if (compact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            programInfo,
                            const SizedBox(height: 10),
                            changeButton,
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: programInfo),
                          const SizedBox(width: 12),
                          changeButton,
                        ],
                      );
                    },
                  ),
                ),
                if (applicationRemarks.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      'OSAS remarks: $applicationRemarks',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                if (locked)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: applicationStatus == 'VERIFIED'
                          ? const Color(0xFFF0FDF4)
                          : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: applicationStatus == 'VERIFIED'
                            ? const Color(0xFFBBF7D0)
                            : const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          applicationStatus == 'VERIFIED'
                              ? Icons.check_circle_outline
                              : Icons.hourglass_top_rounded,
                          size: 20,
                          color: applicationStatus == 'VERIFIED'
                              ? const Color(0xFF15803D)
                              : const Color(0xFFB45309),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            applicationStatus == 'VERIFIED'
                                ? 'Your admission requirements have been verified by OSAS.'
                                : 'Your requirements are under OSAS verification. Uploading is locked for now.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: applicationStatus == 'VERIFIED'
                                  ? const Color(0xFF166534)
                                  : const Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  const Text(
                    'Upload files',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Add all files first, assign each one to a requirement, then submit once.',
                    style: TextStyle(fontSize: 12, color: AppColors.textGray),
                  ),
                  const SizedBox(height: 10),

                  DropTarget(
                    onDragDone: (details) {
                      _addDroppedRequirementFiles(details.files);
                    },
                    child: InkWell(
                      onTap: _isSubmittingRequirements
                          ? null
                          : _addPickedRequirementFiles,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 24,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.adminPrimary.withValues(alpha: .025),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.adminPrimary.withValues(alpha: .28),
                          ),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.cloud_upload_outlined,
                              size: 32,
                              color: AppColors.adminPrimary,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Drag files here, or click to choose files',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'PDF, JPG, JPEG, PNG • Maximum 5 MB per file',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  if (_pendingRequirementFiles.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Files ready for submission',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              Text(
                                '${_pendingRequirementFiles.length} file${_pendingRequirementFiles.length == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textGray,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...List.generate(
                            _pendingRequirementFiles.length,
                            (index) {
                              final item = _pendingRequirementFiles[index];
                              final sizeMb = ((item['size'] as int?) ?? 0) /
                                  (1024 * 1024);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final compact = constraints.maxWidth < 650;
                                    final fileInfo = Row(
                                      children: [
                                        const Icon(
                                          Icons.insert_drive_file_outlined,
                                          size: 22,
                                          color: AppColors.adminPrimary,
                                        ),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item['name']?.toString() ??
                                                    'Selected file',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textDark,
                                                ),
                                              ),
                                              Text(
                                                '${sizeMb.toStringAsFixed(2)} MB',
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: AppColors.textGray,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    );
                                    final picker = DropdownButtonFormField<int>(
                                      initialValue:
                                          item['requirementId'] as int?,
                                      isExpanded: true,
                                      decoration: InputDecoration(
                                        hintText: 'Select requirement',
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 10,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(7),
                                        ),
                                      ),
                                      items: _admissionRequirements
                                          .map<DropdownMenuItem<int>>(
                                        (requirement) => DropdownMenuItem<int>(
                                          value: requirement['id'] as int,
                                          child: Text(
                                            requirement['name']?.toString() ??
                                                'Requirement',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ).toList(),
                                      onChanged: _isSubmittingRequirements
                                          ? null
                                          : (value) {
                                              setState(() {
                                                _pendingRequirementFiles[index]
                                                    ['requirementId'] = value;
                                              });
                                            },
                                    );
                                    final remove = IconButton(
                                      tooltip: 'Remove',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: _isSubmittingRequirements
                                          ? null
                                          : () {
                                              setState(() {
                                                _pendingRequirementFiles
                                                    .removeAt(index);
                                              });
                                            },
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: Color(0xFFB91C1C),
                                      ),
                                    );

                                    if (compact) {
                                      return Column(
                                        children: [
                                          fileInfo,
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(child: picker),
                                              const SizedBox(width: 4),
                                              remove,
                                            ],
                                          ),
                                        ],
                                      );
                                    }
                                    return Row(
                                      children: [
                                        Expanded(child: fileInfo),
                                        const SizedBox(width: 12),
                                        SizedBox(width: 250, child: picker),
                                        const SizedBox(width: 4),
                                        remove,
                                      ],
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: _isSubmittingRequirements
                                    ? null
                                    : _addPickedRequirementFiles,
                                icon: const Icon(Icons.add, size: 17),
                                label: const Text('Add more files'),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: _isSubmittingRequirements
                                    ? null
                                    : () {
                                        setState(() {
                                          _pendingRequirementFiles.clear();
                                        });
                                      },
                                child: const Text('Clear all'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],

                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      locked ? 'Submitted Documents' : 'Current Documents',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${submissions.length}/${_admissionRequirements.length} uploaded',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),

                ..._admissionRequirements.map<Widget>((requirement) {
                  final submission = submissionFor(requirement['id'] as int);
                  final status =
                      submission?['review_status']?.toString() ?? 'NOT UPLOADED';
                  final remarks = submission?['remarks']?.toString() ?? '';
                  final fileName = submission?['file_name']?.toString() ??
                      submission?['filename']?.toString() ??
                      '';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          size: 20,
                          color: AppColors.adminPrimary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                requirement['name']?.toString() ?? 'Requirement',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                              if (fileName.isNotEmpty)
                                Text(
                                  fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textGray,
                                  ),
                                ),
                              if (remarks.isNotEmpty)
                                Text(
                                  'OSAS: $remarks',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textGray,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        statusBadge(status),
                      ],
                    ),
                  );
                }),

                if (!locked) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(
                      width: isMobile ? double.infinity : 210,
                      height: 42,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmittingRequirements ||
                                _admissionRequirements.isEmpty
                            ? null
                            : _uploadPendingRequirementFiles,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.adminPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: _isSubmittingRequirements
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_outlined, size: 17),
                        label: Text(
                          _isSubmittingRequirements
                              ? 'Submitting...'
                              : 'Submit Requirements',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                    ],
                    ],
                  );

                  if (!wideLayout) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        mainContent,
                        const SizedBox(height: 16),
                        buildApplicationSummaryCard(),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: mainContent),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 320,
                        child: buildApplicationSummaryCard(),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
