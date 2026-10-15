part of '../admission_intakes.dart';

class _AdmissionIntakesScreenState extends State<AdmissionIntakesScreen> {
  List<dynamic> _intakes = [];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _loadIntakes();
  }

  Future<void> _loadIntakes() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final intakes = await AuthService.getAdmissionIntakes(widget.token);

      if (!mounted) return;

      setState(() {
        _intakes = intakes;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admission applications: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Padding(
      padding: EdgeInsets.all(isMobile ? 18 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OsasPageHeading(title: 'Admission Applications',
            subtitle: 'Manage application periods and required documents.', actions: [
              OutlinedButton.icon(onPressed: _showManageRequirementsDialog,
                icon: const Icon(Icons.folder_open_outlined, size: 18), label: const Text('Requirements')),
              FilledButton.icon(onPressed: _showCreateIntakeDialog,
                icon: const Icon(Icons.add, size: 18), label: const Text('Create application'))]),
          const SizedBox(height: 24),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.adminPrimary,
                    ),
                  )
                : _intakes.isEmpty
                ? _buildEmptyState()
                : _buildIntakeList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.025),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.description_outlined, size: 42, color: AppColors.adminTextMuted),

          SizedBox(height: 12),

          Text(
            'No admission applications yet.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.adminText,
            ),
          ),

          SizedBox(height: 5),

          Text(
            'Create an admission application to get started.',
            style: TextStyle(fontSize: 12, color: AppColors.adminTextMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildIntakeList() {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return ListView.separated(
      itemCount: _intakes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final intake = _intakes[index];
        final bool isPublished = intake['is_published'] == true;
        final bool isActive = intake['is_active'] == true;
        final requirements =
            (intake['requirement_names'] as List<dynamic>?) ?? [];

        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              intake['title']?.toString() ?? 'Admission Application',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.adminText,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'School Year: ${intake['school_year'] ?? '-'}',
              style: const TextStyle(fontSize: 12, color: AppColors.adminTextMuted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _statusChip(isPublished ? 'Published' : 'Draft', isPublished),
                _statusChip(isActive ? 'Active' : 'Inactive', isActive),
              ],
            ),
            if (requirements.isNotEmpty) ...[
              const SizedBox(height: 9),
              Text(
                'Requirements: ${requirements.join(', ')}',
                style: const TextStyle(fontSize: 11, color: AppColors.adminTextMuted),
              ),
            ],
          ],
        );

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(isMobile ? 15 : 18),
          decoration: OsasDesign.panel,
          child: isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.adminPrimary.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.assignment_outlined,
                            color: AppColors.adminPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: details),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            _showEditIntakeDialog(
                              Map<String, dynamic>.from(intake),
                            );
                          },
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Edit'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.adminPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () {
                            _deleteAdmissionIntake(
                              Map<String, dynamic>.from(intake),
                            );
                          },
                          icon: const Icon(Icons.delete_outline, size: 17),
                          label: const Text('Delete'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.adminDanger,
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.adminPrimary.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: AppColors.adminPrimary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: details),
                    const SizedBox(width: 16),
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: () {
                        _showEditIntakeDialog(Map<String, dynamic>.from(intake));
                      },
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.adminPrimary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: () {
                        _deleteAdmissionIntake(Map<String, dynamic>.from(intake));
                      },
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.adminDanger,
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _statusChip(String label, bool positive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: positive
            ? AppColors.adminSuccessSoft
            : AppColors.adminSurfaceMuted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: positive
              ? AppColors.adminSuccess
              : AppColors.adminTextMuted,
        ),
      ),
    );
  }

  Future<void> _showCreateIntakeDialog() async {
    List<dynamic> requirements;

    try {
      requirements = await AuthService.getManagedAdmissionRequirements(
        widget.token,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admission requirements: $e')),
      );

      return;
    }

    if (!mounted) return;

    final titleController = TextEditingController();
    final schoolYearController = TextEditingController();
    final descriptionController = TextEditingController();

    DateTime? applicationStart;
    DateTime? applicationEnd;

    final Set<int> selectedRequirementIds = {};

    bool isPublished = true;
    bool isActive = true;
    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> selectStartDate() async {
              final picked = await showDatePicker(
                context: dialogContext,
                initialDate: applicationStart ?? DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime(2035),
              );

              if (picked != null) {
                setDialogState(() {
                  applicationStart = picked;

                  if (applicationEnd != null &&
                      applicationEnd!.isBefore(picked)) {
                    applicationEnd = null;
                  }
                });
              }
            }

            Future<void> selectEndDate() async {
              final picked = await showDatePicker(
                context: dialogContext,
                initialDate:
                    applicationEnd ?? applicationStart ?? DateTime.now(),
                firstDate: applicationStart ?? DateTime.now(),
                lastDate: DateTime(2035),
              );

              if (picked != null) {
                setDialogState(() {
                  applicationEnd = picked;
                });
              }
            }

            String formatDate(DateTime? date) {
              if (date == null) {
                return 'Select date';
              }

              final month = date.month.toString().padLeft(2, '0');

              final day = date.day.toString().padLeft(2, '0');

              return '${date.year}-$month-$day';
            }

            return AlertDialog(
              backgroundColor: AppColors.adminSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Create Admission Application',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.adminText,
                ),
              ),

              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                    ? double.maxFinite
                    : 620,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: titleController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Application Title',
                          hintText: 'College Admission 2026-2027',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: schoolYearController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'School Year',
                          hintText: '2026-2027',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: descriptionController,
                        enabled: !isSaving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'Application Period',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.adminText,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isSaving ? null : selectStartDate,
                              icon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 17,
                              ),
                              label: Text(
                                'Start: '
                                '${formatDate(applicationStart)}',
                              ),
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isSaving ? null : selectEndDate,
                              icon: const Icon(Icons.event_outlined, size: 17),
                              label: Text(
                                'End: '
                                '${formatDate(applicationEnd)}',
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      const Text(
                        'Admission Requirements',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.adminText,
                        ),
                      ),

                      const SizedBox(height: 4),

                      const Text(
                        'Select the documents applicants must submit.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.adminTextMuted,
                        ),
                      ),

                      const SizedBox(height: 10),

                      if (requirements.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.adminBackground,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'No admission requirements have been created yet.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                        )
                      else
                        Container(
                          constraints: const BoxConstraints(maxHeight: 230),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.adminBorder),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: requirements.length,
                            separatorBuilder: (context, index) {
                              return const Divider(height: 1);
                            },
                            itemBuilder: (context, index) {
                              final requirement = requirements[index];

                              final int id = requirement['id'];

                              final bool selected = selectedRequirementIds
                                  .contains(id);

                              return CheckboxListTile(
                                value: selected,
                                activeColor: AppColors.adminPrimary,
                                title: Text(
                                  requirement['name']?.toString() ??
                                      'Requirement',
                                ),
                                subtitle: Text(
                                  requirement['description']?.toString() ?? '',
                                ),
                                onChanged: isSaving
                                    ? null
                                    : (checked) {
                                        setDialogState(() {
                                          if (checked == true) {
                                            selectedRequirementIds.add(id);
                                          } else {
                                            selectedRequirementIds.remove(id);
                                          }
                                        });
                                      },
                              );
                            },
                          ),
                        ),

                      const SizedBox(height: 18),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: isPublished,
                        activeThumbColor: AppColors.adminPrimary,
                        title: const Text('Published'),
                        subtitle: const Text(
                          'Applicants can see this application.',
                        ),
                        onChanged: isSaving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  isPublished = value;
                                });
                              },
                      ),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: isActive,
                        activeThumbColor: AppColors.adminPrimary,
                        title: const Text('Active'),
                        subtitle: const Text(
                          'Allow this admission application to be used.',
                        ),
                        onChanged: isSaving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  isActive = value;
                                });
                              },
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
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.adminPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final schoolYear = schoolYearController.text.trim();

                          if (title.isEmpty || schoolYear.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Title and school year are required.',
                                ),
                              ),
                            );

                            return;
                          }

                          if (applicationStart == null ||
                              applicationEnd == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please select the application start and end dates.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            final startDateTime = DateTime(
                              applicationStart!.year,
                              applicationStart!.month,
                              applicationStart!.day,
                              0,
                              0,
                            );

                            final endDateTime = DateTime(
                              applicationEnd!.year,
                              applicationEnd!.month,
                              applicationEnd!.day,
                              23,
                              59,
                            );

                            await AuthService.createAdmissionIntake(
                              widget.token,
                              title: title,
                              schoolYear: schoolYear,
                              description: descriptionController.text.trim(),
                              applicationStart: startDateTime.toIso8601String(),
                              applicationEnd: endDateTime.toIso8601String(),
                              requirementIds: selectedRequirementIds.toList(),
                              isPublished: isPublished,
                              isActive: isActive,
                            );

                            if (!mounted) return;

                            Navigator.pop(dialogContext);

                            await _loadIntakes();

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Admission application created successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Failed to create application: $e',
                                ),
                              ),
                            );
                          }
                        },
                  icon: isSaving
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add, size: 17),
                  label: Text(isSaving ? 'Creating...' : 'Create Application'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showEditIntakeDialog(Map<String, dynamic> intake) async {
    List<dynamic> requirements;

    try {
      requirements = await AuthService.getManagedAdmissionRequirements(
        widget.token,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admission requirements: $e')),
      );

      return;
    }

    if (!mounted) return;

    final titleController = TextEditingController(
      text: intake['title']?.toString() ?? '',
    );

    final schoolYearController = TextEditingController(
      text: intake['school_year']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: intake['description']?.toString() ?? '',
    );

    DateTime? applicationStart;

    DateTime? applicationEnd;

    if (intake['application_start'] != null) {
      applicationStart = DateTime.tryParse(
        intake['application_start'].toString(),
      );
    }

    if (intake['application_end'] != null) {
      applicationEnd = DateTime.tryParse(intake['application_end'].toString());
    }

    final Set<int> selectedRequirementIds = Set<int>.from(
      (intake['requirements'] as List<dynamic>? ?? []).map((id) => id as int),
    );

    bool isPublished = intake['is_published'] == true;

    bool isActive = intake['is_active'] == true;

    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> selectStartDate() async {
              final picked = await showDatePicker(
                context: dialogContext,
                initialDate: applicationStart ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
              );

              if (picked != null) {
                setDialogState(() {
                  applicationStart = picked;

                  if (applicationEnd != null &&
                      applicationEnd!.isBefore(picked)) {
                    applicationEnd = null;
                  }
                });
              }
            }

            Future<void> selectEndDate() async {
              final picked = await showDatePicker(
                context: dialogContext,
                initialDate:
                    applicationEnd ?? applicationStart ?? DateTime.now(),
                firstDate: applicationStart ?? DateTime(2020),
                lastDate: DateTime(2035),
              );

              if (picked != null) {
                setDialogState(() {
                  applicationEnd = picked;
                });
              }
            }

            String formatDate(DateTime? date) {
              if (date == null) {
                return 'Select date';
              }

              final month = date.month.toString().padLeft(2, '0');

              final day = date.day.toString().padLeft(2, '0');

              return '${date.year}-$month-$day';
            }

            return AlertDialog(
              backgroundColor: AppColors.adminSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Edit Admission Application',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.adminText,
                ),
              ),

              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                    ? double.maxFinite
                    : 620,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: titleController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Application Title',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: schoolYearController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'School Year',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: descriptionController,
                        enabled: !isSaving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'Application Period',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.adminText,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isSaving ? null : selectStartDate,
                              icon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 17,
                              ),
                              label: Text(
                                'Start: '
                                '${formatDate(applicationStart)}',
                              ),
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isSaving ? null : selectEndDate,
                              icon: const Icon(Icons.event_outlined, size: 17),
                              label: Text(
                                'End: '
                                '${formatDate(applicationEnd)}',
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      const Text(
                        'Admission Requirements',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.adminText,
                        ),
                      ),

                      const SizedBox(height: 10),

                      if (requirements.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.adminBackground,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'No admission requirements are available.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                        )
                      else
                        Container(
                          constraints: const BoxConstraints(maxHeight: 230),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.adminBorder),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: requirements.length,
                            separatorBuilder: (context, index) {
                              return const Divider(height: 1);
                            },
                            itemBuilder: (context, index) {
                              final requirement = requirements[index];

                              final int id = requirement['id'];

                              return CheckboxListTile(
                                value: selectedRequirementIds.contains(id),
                                activeColor: AppColors.adminPrimary,
                                title: Text(
                                  requirement['name']?.toString() ??
                                      'Requirement',
                                ),
                                subtitle: Text(
                                  requirement['description']?.toString() ?? '',
                                ),
                                onChanged: isSaving
                                    ? null
                                    : (checked) {
                                        setDialogState(() {
                                          if (checked == true) {
                                            selectedRequirementIds.add(id);
                                          } else {
                                            selectedRequirementIds.remove(id);
                                          }
                                        });
                                      },
                              );
                            },
                          ),
                        ),

                      const SizedBox(height: 18),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: isPublished,
                        activeThumbColor: AppColors.adminPrimary,
                        title: const Text('Published'),
                        subtitle: const Text(
                          'Applicants can see this application.',
                        ),
                        onChanged: isSaving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  isPublished = value;
                                });
                              },
                      ),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: isActive,
                        activeThumbColor: AppColors.adminPrimary,
                        title: const Text('Active'),
                        subtitle: const Text(
                          'Allow this admission application to be used.',
                        ),
                        onChanged: isSaving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  isActive = value;
                                });
                              },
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
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.adminPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final schoolYear = schoolYearController.text.trim();

                          if (title.isEmpty || schoolYear.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Title and school year are required.',
                                ),
                              ),
                            );

                            return;
                          }

                          if (applicationStart == null ||
                              applicationEnd == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please select the application period.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            final startDateTime = DateTime(
                              applicationStart!.year,
                              applicationStart!.month,
                              applicationStart!.day,
                              0,
                              0,
                            );

                            final endDateTime = DateTime(
                              applicationEnd!.year,
                              applicationEnd!.month,
                              applicationEnd!.day,
                              23,
                              59,
                            );

                            await AuthService.updateAdmissionIntake(
                              widget.token,
                              intake['id'],
                              title: title,
                              schoolYear: schoolYear,
                              description: descriptionController.text.trim(),
                              applicationStart: startDateTime.toIso8601String(),
                              applicationEnd: endDateTime.toIso8601String(),
                              requirementIds: selectedRequirementIds.toList(),
                              isPublished: isPublished,
                              isActive: isActive,
                            );

                            if (!mounted) return;

                            Navigator.pop(dialogContext);

                            await _loadIntakes();

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Admission application updated successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Failed to update application: $e',
                                ),
                              ),
                            );
                          }
                        },
                  child: Text(isSaving ? 'Saving...' : 'Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showAddRequirementDialog({
    required Future<void> Function() onSaved,
  }) async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();

    bool isRequired = true;
    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.adminSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Add Admission Requirement',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.adminText,
                ),
              ),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                    ? double.maxFinite
                    : 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      enabled: !isSaving,
                      decoration: const InputDecoration(
                        labelText: 'Requirement Name',
                        hintText: 'Example: Form 138',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: descriptionController,
                      enabled: !isSaving,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'Example: Latest copy of Form 138',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 10),

                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Required'),
                      subtitle: const Text(
                        'Applicants must submit this document.',
                      ),
                      value: isRequired,
                      onChanged: isSaving
                          ? null
                          : (value) {
                              setDialogState(() {
                                isRequired = value ?? true;
                              });
                            },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim();

                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Requirement name is required.'),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await AuthService.createAdmissionRequirement(
                              widget.token,
                              name: name,
                              description: descriptionController.text.trim(),
                              isRequired: isRequired,
                            );

                            if (!dialogContext.mounted) return;

                            Navigator.pop(dialogContext);

                            await onSaved();

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Admission requirement created successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!dialogContext.mounted) return;

                            setDialogState(() {
                              isSaving = false;
                            });

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Failed to create requirement: $e',
                                ),
                              ),
                            );
                          }
                        },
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
                      : const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showEditRequirementDialog(
    dynamic requirement, {
    required Future<void> Function() onSaved,
  }) async {
    final nameController = TextEditingController(
      text: requirement['name']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: requirement['description']?.toString() ?? '',
    );

    bool isRequired = requirement['is_required'] == true;
    bool isActive = requirement['is_active'] == true;
    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.adminSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Edit Admission Requirement',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.adminText,
                ),
              ),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                    ? double.maxFinite
                    : 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      enabled: !isSaving,
                      decoration: const InputDecoration(
                        labelText: 'Requirement Name',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: descriptionController,
                      enabled: !isSaving,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 10),

                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: isRequired,
                      title: const Text('Required'),
                      subtitle: const Text(
                        'Applicants must submit this document.',
                      ),
                      onChanged: isSaving
                          ? null
                          : (value) {
                              setDialogState(() {
                                isRequired = value ?? false;
                              });
                            },
                    ),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: isActive,
                      activeThumbColor: AppColors.adminPrimary,
                      title: const Text('Active'),
                      subtitle: const Text(
                        'Make this requirement available for use.',
                      ),
                      onChanged: isSaving
                          ? null
                          : (value) {
                              setDialogState(() {
                                isActive = value;
                              });
                            },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.adminPrimary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim();

                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Requirement name is required.'),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await AuthService.updateAdmissionRequirement(
                              widget.token,
                              requirement['id'],
                              name: name,
                              description: descriptionController.text.trim(),
                              isRequired: isRequired,
                              isActive: isActive,
                            );

                            if (!dialogContext.mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await onSaved();

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Admission requirement updated successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!dialogContext.mounted) {
                              return;
                            }

                            setDialogState(() {
                              isSaving = false;
                            });

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Failed to update requirement: $e',
                                ),
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showDeleteRequirementDialog(
    dynamic requirement, {
    required Future<void> Function() onDeleted,
  }) async {
    bool isDeleting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final requirementName =
                requirement['name']?.toString() ?? 'this requirement';

            return AlertDialog(
              backgroundColor: AppColors.adminSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.red),
                  SizedBox(width: 10),
                  Text('Delete Requirement'),
                ],
              ),

              content: Text(
                'Are you sure you want to delete '
                '"$requirementName"?\n\n'
                'This action cannot be undone.',
              ),

              actions: [
                TextButton(
                  onPressed: isDeleting
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isDeleting
                      ? null
                      : () async {
                          setDialogState(() {
                            isDeleting = true;
                          });

                          try {
                            await AuthService.deleteAdmissionRequirement(
                              widget.token,
                              requirement['id'],
                            );

                            if (!dialogContext.mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await onDeleted();

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Admission requirement deleted successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!dialogContext.mounted) {
                              return;
                            }

                            setDialogState(() {
                              isDeleting = false;
                            });

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Failed to delete requirement: $e',
                                ),
                              ),
                            );
                          }
                        },
                  icon: isDeleting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.delete_outline, size: 18),
                  label: Text(isDeleting ? 'Deleting...' : 'Delete'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showManageRequirementsDialog() async {
    List<dynamic> requirements = [];
    bool isLoading = true;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> loadRequirements() async {
              try {
                final data = await AuthService.getManagedAdmissionRequirements(
                  widget.token,
                );

                if (!dialogContext.mounted) return;

                setDialogState(() {
                  requirements = data;
                  isLoading = false;
                });
              } catch (e) {
                if (!dialogContext.mounted) return;

                setDialogState(() {
                  isLoading = false;
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to load admission requirements: $e'),
                  ),
                );
              }
            }

            if (isLoading) {
              Future.microtask(loadRequirements);
            }

            return AlertDialog(
              backgroundColor: AppColors.adminSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Manage Admission Requirements',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.adminText,
                ),
              ),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                    ? double.maxFinite
                    : 600,
                height: MediaQuery.of(dialogContext).size.width < 700
                    ? MediaQuery.of(dialogContext).size.height * 0.62
                    : 420,
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.adminPrimary,
                        ),
                      )
                    : requirements.isEmpty
                    ? const Center(
                        child: Text(
                          'No admission requirements have been created yet.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: requirements.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final requirement = requirements[index];

                          return ListTile(
                            leading: const Icon(
                              Icons.description_outlined,
                              color: AppColors.adminPrimary,
                            ),

                            title: Text(
                              requirement['name']?.toString() ?? 'Requirement',
                            ),

                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if ((requirement['description']?.toString() ??
                                        '')
                                    .isNotEmpty)
                                  Text(requirement['description'].toString()),

                                const SizedBox(height: 4),

                                Text(
                                  '${requirement['is_required'] == true ? 'Required' : 'Optional'}'
                                  ' • '
                                  '${requirement['is_active'] == true ? 'Active' : 'Inactive'}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: requirement['is_active'] == true
                                        ? Colors.green
                                        : AppColors.adminTextMuted,
                                  ),
                                ),
                              ],
                            ),

                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit Requirement',
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 19,
                                  ),
                                  onPressed: () {
                                    _showEditRequirementDialog(
                                      requirement,
                                      onSaved: loadRequirements,
                                    );
                                  },
                                ),

                                IconButton(
                                  tooltip: 'Delete Requirement',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 19,
                                    color: AppColors.adminDanger,
                                  ),
                                  onPressed: () {
                                    _showDeleteRequirementDialog(
                                      requirement,
                                      onDeleted: loadRequirements,
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              actions: [
                OutlinedButton.icon(
                  onPressed: () {
                    _showAddRequirementDialog(onSaved: loadRequirements);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.adminPrimary,
                    side: const BorderSide(
                      color: AppColors.adminBorder,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Add Requirement'),
                ),

                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteAdmissionIntake(Map<String, dynamic> intake) async {
    final title = intake['title']?.toString() ?? 'this admission application';

    final intakeId = intake['id'];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.adminSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Admission Application',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          content: Text(
            'Are you sure you want to delete "$title"?\n\n'
            'This action cannot be undone.',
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
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminDanger,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.delete_outline, size: 17),
              label: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await AuthService.deleteAdmissionIntake(widget.token, intakeId);

      await _loadIntakes();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Admission application deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete admission application: $e')),
      );
    }
  }
}
