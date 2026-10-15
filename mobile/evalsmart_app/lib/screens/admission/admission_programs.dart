import 'osas_design.dart';
import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/screens/admission/admission_programs.dart';

class AdmissionProgramsScreen extends StatefulWidget {
  final String token;

  const AdmissionProgramsScreen({
    super.key,
    required this.token,
  });

  @override
  State<AdmissionProgramsScreen> createState() =>
      _AdmissionProgramsScreenState();
}

class _AdmissionProgramsScreenState extends State<AdmissionProgramsScreen> {
  List<dynamic> _programs = [];
  List<dynamic> _masterPrograms = [];
  List<dynamic> _exams = [];
  List<dynamic> _sections = [];
  List<dynamic> _criteria = [];

  bool _isLoading = true;
  bool _isLoadingCriteria = false;

  int? _selectedProgramId;
  int? _selectedExamId;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final results = await Future.wait([
        AuthService.getAdmissionPrograms(widget.token),
        AuthService.getAdmissionProgramMaster(
          widget.token,
        ),
        AuthService.getAdmissionExams(widget.token),
      ]);

      if (!mounted) return;

      setState(() {
        _programs = results[0];
        _masterPrograms = results[1];
        _exams = results[2];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        _cleanError(e),
        isError: true,
      );
    }
  }

  Future<void> _reloadPrograms() async {
    try {
      final results = await Future.wait([
        AuthService.getAdmissionPrograms(widget.token),
        AuthService.getAdmissionProgramMaster(
          widget.token,
        ),
      ]);

      if (!mounted) return;

      final programs = results[0];
      final masterPrograms = results[1];

      setState(() {
        _programs = programs;
        _masterPrograms = masterPrograms;

        if (_selectedProgramId != null) {
          final exists = programs.any(
            (program) => program['id'] == _selectedProgramId,
          );

          if (!exists) {
            _selectedProgramId = null;
            _criteria = [];
          }
        }
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanError(e),
        isError: true,
      );
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.adminDanger : null,
      ),
    );
  }

  dynamic _selectedProgram() {
    for (final program in _programs) {
      if (program['id'] == _selectedProgramId) {
        return program;
      }
    }

    return null;
  }

  dynamic _masterProgramById(int? masterProgramId) {
    if (masterProgramId == null) {
      return null;
    }

    for (final masterProgram in _masterPrograms) {
      if (masterProgram['id'] == masterProgramId) {
        return masterProgram;
      }
    }

    return null;
  }

  String _masterProgramDisplayName(dynamic masterProgram) {
    final displayName =
        masterProgram?['display_name']?.toString().trim() ?? '';

    if (displayName.isNotEmpty) {
      return displayName;
    }

    final name =
        masterProgram?['name']?.toString().trim() ?? '';
    final code =
        masterProgram?['code']?.toString().trim() ?? '';

    if (name.isNotEmpty && code.isNotEmpty) {
      return '$name ($code)';
    }

    return name.isNotEmpty ? name : code;
  }

  String _masterDepartmentLabel(dynamic masterProgram) {
    if (masterProgram == null) {
      return 'Select a program first';
    }

    final code =
        masterProgram['department_code']?.toString().trim() ?? '';
    final name =
        masterProgram['department_name']?.toString().trim() ?? '';

    if (code.isNotEmpty && name.isNotEmpty) {
      return '$code - $name';
    }

    if (name.isNotEmpty) {
      return name;
    }

    if (code.isNotEmpty) {
      return code;
    }

    return 'Department';
  }

  String _programDepartmentLabel(dynamic program) {
    final code =
        program['department_code']?.toString().trim() ?? '';
    final name =
        program['department_name']?.toString().trim() ?? '';

    if (code.isNotEmpty && name.isNotEmpty) {
      return '$code - $name';
    }

    if (name.isNotEmpty) {
      return name;
    }

    if (code.isNotEmpty) {
      return code;
    }

    return 'Department';
  }

  List<dynamic> _masterProgramOptions({
    dynamic editingProgram,
  }) {
    final currentMasterProgramId =
        editingProgram?['master_program'];

    final usedMasterProgramIds = _programs
        .where(
          (program) =>
              program['id'] != editingProgram?['id'] &&
              program['master_program'] != null,
        )
        .map<int>(
          (program) => program['master_program'] as int,
        )
        .toSet();

    return _masterPrograms.where((masterProgram) {
      final id = masterProgram['id'];
      final isActive = masterProgram['is_active'] == true;

      if (id == currentMasterProgramId) {
        return true;
      }

      return isActive &&
          !usedMasterProgramIds.contains(id);
    }).toList();
  }

  Future<void> _showProgramDialog({
    dynamic program,
  }) async {
    final isEditing = program != null;

    final descriptionController = TextEditingController(
      text: program?['description']?.toString() ?? '',
    );

    int? masterProgramId =
        program?['master_program'] as int?;

    bool isActive = program?['is_active'] ?? true;
    bool isSaving = false;

    final masterOptions = _masterProgramOptions(
      editingProgram: program,
    );

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final selectedMasterProgram =
                _masterProgramById(masterProgramId);

            Future<void> save() async {
              if (masterProgramId == null) {
                _showMessage(
                  'Select a program.',
                  isError: true,
                );
                return;
              }

              setDialogState(() {
                isSaving = true;
              });

              try {
                if (isEditing) {
                  await AuthService.updateAdmissionProgram(
                    widget.token,
                    program['id'],
                    masterProgramId: masterProgramId!,
                    description:
                        descriptionController.text.trim(),
                    isActive: isActive,
                  );
                } else {
                  await AuthService.createAdmissionProgram(
                    widget.token,
                    masterProgramId: masterProgramId!,
                    description:
                        descriptionController.text.trim(),
                    isActive: isActive,
                  );
                }

                if (!mounted) return;

                Navigator.of(dialogContext).pop();

                await _reloadPrograms();

                if (!mounted) return;

                _showMessage(
                  isEditing
                      ? 'Program updated successfully.'
                      : 'Program added successfully.',
                );
              } catch (e) {
                if (!mounted) return;

                setDialogState(() {
                  isSaving = false;
                });

                _showMessage(
                  _cleanError(e),
                  isError: true,
                );
              }
            }

            return AlertDialog(
              backgroundColor: AppColors.adminSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                isEditing
                    ? 'Edit Admission Program'
                    : 'Add Admission Program',
              ),
              content: SizedBox(
                width: 540,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<int>(
                        value: masterProgramId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Program',
                          hintText: 'Select a program',
                          border: OutlineInputBorder(),
                          prefixIcon:
                              Icon(Icons.school_outlined),
                        ),
                        items: masterOptions.map((masterProgram) {
                          return DropdownMenuItem<int>(
                            value: masterProgram['id'] as int,
                            child: Text(
                              _masterProgramDisplayName(
                                masterProgram,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: isSaving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  masterProgramId = value;

                                  final selected =
                                      _masterProgramById(value);

                                  if (!isEditing &&
                                      descriptionController
                                          .text
                                          .trim()
                                          .isEmpty) {
                                    final defaultDescription =
                                        selected?['description']
                                                ?.toString() ??
                                            '';

                                    if (defaultDescription
                                        .trim()
                                        .isNotEmpty) {
                                      descriptionController.text =
                                          defaultDescription;
                                    }
                                  }
                                });
                              },
                      ),
                      const SizedBox(height: 14),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Department',
                          border: OutlineInputBorder(),
                          prefixIcon:
                              Icon(Icons.apartment_outlined),
                        ),
                        child: Text(
                          _masterDepartmentLabel(
                            selectedMasterProgram,
                          ),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selectedMasterProgram == null
                                ? AppColors.adminTextMuted
                                : AppColors.adminText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Padding(
                        padding: EdgeInsets.only(left: 2),
                        child: Text(
                          'Program code and department are assigned automatically from the selected program.',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText: 'Optional program description',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Active Program'),
                        subtitle: Text(
                          isActive
                              ? 'Applicants may select this program.'
                              : 'This program is currently inactive.',
                        ),
                        value: isActive,
                        onChanged: isSaving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  isActive = value;
                                });
                              },
                      ),
                      if (masterOptions.isEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius:
                                BorderRadius.circular(8),
                            border: Border.all(
                              color:
                                  const Color(0xFFFDE68A),
                            ),
                          ),
                          child: const Text(
                            'No available programs were found in the master program list.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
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
                  onPressed:
                      isSaving || masterOptions.isEmpty
                          ? null
                          : save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.adminPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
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
                          isEditing
                              ? 'Save Changes'
                              : 'Add Program',
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    descriptionController.dispose();
  }

  Future<void> _confirmDeleteProgram(
    dynamic program,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.adminSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Program',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          content: Text(
            'Delete ${program['code']} - ${program['name']}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminDanger,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await AuthService.deleteAdmissionProgram(
        widget.token,
        program['id'],
      );

      if (_selectedProgramId == program['id']) {
        setState(() {
          _selectedProgramId = null;
          _criteria = [];
        });
      }

      await _reloadPrograms();

      if (!mounted) return;

      _showMessage('Program deleted.');
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanError(e),
        isError: true,
      );
    }
  }

  Future<void> _selectProgram(int programId) async {
    setState(() {
      _selectedProgramId = programId;
      _criteria = [];
    });

    if (_selectedExamId != null) {
      await _loadCriteria();
    }
  }

  Future<void> _selectExam(int? examId) async {
    setState(() {
      _selectedExamId = examId;
      _sections = [];
      _criteria = [];
    });

    if (examId == null) return;

    setState(() {
      _isLoadingCriteria = true;
    });

    try {
      final sections = await AuthService.getAdmissionExamSections(
        widget.token,
        examId,
      );

      if (!mounted) return;

      setState(() {
        _sections = sections;
      });

      if (_selectedProgramId != null) {
        await _loadCriteria();
      } else {
        if (!mounted) return;

        setState(() {
          _isLoadingCriteria = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingCriteria = false;
      });

      _showMessage(
        _cleanError(e),
        isError: true,
      );
    }
  }

  Future<void> _loadCriteria() async {
    if (_selectedProgramId == null ||
        _selectedExamId == null) {
      return;
    }

    setState(() {
      _isLoadingCriteria = true;
    });

    try {
      final criteria =
          await AuthService.getAdmissionProgramCriteria(
        widget.token,
        programId: _selectedProgramId,
        examId: _selectedExamId,
      );

      if (!mounted) return;

      setState(() {
        _criteria = criteria;
        _isLoadingCriteria = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingCriteria = false;
      });

      _showMessage(
        _cleanError(e),
        isError: true,
      );
    }
  }

  dynamic _criterionForSection(int sectionId) {
    for (final criterion in _criteria) {
      final section = criterion['section'];

      if (section is Map) {
        if (section['id'] == sectionId) {
          return criterion;
        }
      } else if (section == sectionId) {
        return criterion;
      }

      if (criterion['section_id'] == sectionId) {
        return criterion;
      }
    }

    return null;
  }

  Future<void> _showCriterionDialog(
    dynamic section,
  ) async {
    if (_selectedProgramId == null) {
      _showMessage(
        'Select a program first.',
        isError: true,
      );
      return;
    }

    if (_selectedExamId == null) {
      _showMessage(
        'Select an admission exam first.',
        isError: true,
      );
      return;
    }

    final existing =
        _criterionForSection(section['id']);

    final percentageController = TextEditingController(
      text: existing?['minimum_percentage']?.toString() ?? '',
    );

    bool isRequired = existing?['is_required'] ?? true;
    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> save() async {
              final percentage = double.tryParse(
                percentageController.text.trim(),
              );

              if (percentage == null ||
                  percentage < 0 ||
                  percentage > 100) {
                _showMessage(
                  'Enter a percentage from 0 to 100.',
                  isError: true,
                );
                return;
              }

              setDialogState(() {
                isSaving = true;
              });

              try {
                if (existing == null) {
                  await AuthService
                      .createAdmissionProgramCriterion(
                    widget.token,
                    programId: _selectedProgramId!,
                    sectionId: section['id'],
                    minimumPercentage: percentage,
                    isRequired: isRequired,
                  );
                } else {
                  await AuthService
                      .updateAdmissionProgramCriterion(
                    widget.token,
                    existing['id'],
                    programId: _selectedProgramId!,
                    sectionId: section['id'],
                    minimumPercentage: percentage,
                    isRequired: isRequired,
                  );
                }

                if (!mounted) return;

                Navigator.of(dialogContext).pop();

                await _loadCriteria();

                if (!mounted) return;

                _showMessage(
                  existing == null
                      ? 'Qualification criterion added.'
                      : 'Qualification criterion updated.',
                );
              } catch (e) {
                if (!mounted) return;

                setDialogState(() {
                  isSaving = false;
                });

                _showMessage(
                  _cleanError(e),
                  isError: true,
                );
              }
            }

            return AlertDialog(
              backgroundColor: AppColors.adminSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                existing == null
                    ? 'Add Qualification Criterion'
                    : 'Edit Qualification Criterion',
              ),
              content: SizedBox(
                width: 460,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      section['title']?.toString() ??
                          'Exam Section',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: percentageController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Minimum Percentage',
                        hintText: 'Example: 60',
                        suffixText: '%',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Required Section'),
                      subtitle: Text(
                        isRequired
                            ? 'Applicant must meet this minimum score.'
                            : 'This section will not cause automatic disqualification.',
                      ),
                      value: isRequired,
                      onChanged: isSaving
                          ? null
                          : (value) {
                              setDialogState(() {
                                isRequired = value;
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
                          Navigator.pop(
                            dialogContext,
                          );
                        },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving ? null : save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.adminPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    percentageController.dispose();
  }

  Future<void> _deleteCriterion(
    dynamic criterion,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.adminSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Remove Qualification Criterion',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          content: const Text(
            'Remove this qualification criterion?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminDanger,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await AuthService.deleteAdmissionProgramCriterion(
        widget.token,
        criterion['id'],
      );

      await _loadCriteria();

      if (!mounted) return;

      _showMessage(
        'Qualification criterion removed.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        _cleanError(e),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile =
        MediaQuery.of(context).size.width < 1200;

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.adminPrimary,
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.adminPrimary,
      onRefresh: _loadInitialData,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(isMobile ? 18 : 28),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _buildHeader(isMobile),
            const SizedBox(height: 24),
            if (isMobile) ...[
              _buildProgramsPanel(),
              const SizedBox(height: 18),
              _buildCriteriaPanel(),
            ] else
              Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: _buildProgramsPanel(),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 5,
                    child: _buildCriteriaPanel(),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isMobile) {
    return OsasPageHeading(title: 'Admission Programs',
      subtitle: 'Manage programs and their qualification requirements.', actions: [
        FilledButton.icon(onPressed: () => _showProgramDialog(),
          icon: const Icon(Icons.add, size: 18), label: const Text('Add program'))]);
  }

  Widget _buildProgramsPanel() {
    return Container(
      decoration: OsasDesign.panel,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              16,
              18,
              14,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Programs',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.adminText,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Select a program to configure its qualification criteria.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.adminTextMuted,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (_programs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.school_outlined,
                      size: 38,
                      color: AppColors.adminTextMuted,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'No admission programs yet.',
                      style: TextStyle(
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics:
                  const NeverScrollableScrollPhysics(),
              itemCount: _programs.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1),
              itemBuilder: (context, index) {
                final program =
                    _programs[index];

                return _buildProgramItem(
                  program,
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildProgramItem(dynamic program) {
    final id = program['id'] as int;
    final isSelected =
        id == _selectedProgramId;

    final code =
        program['code']?.toString() ?? '';

    final name =
        program['name']?.toString() ?? '';

    final department =
        _programDepartmentLabel(program);

    final isActive =
        program['is_active'] == true;

    return Material(
      color: isSelected
          ? AppColors.adminPrimarySoft
          : Colors.transparent,
      child: InkWell(
        onTap: () {
          _selectProgram(id);
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            16,
            14,
            8,
            14,
          ),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                width: 3,
                color: isSelected
                    ? AppColors.adminPrimary
                    : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.adminPrimarySoft,
                  borderRadius:
                      BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.school_outlined,
                  size: 19,
                  color:
                      AppColors.adminPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name.isNotEmpty && code.isNotEmpty
                                ? '$name ($code)'
                                : name.isNotEmpty
                                    ? name
                                    : code,
                            overflow:
                                TextOverflow.ellipsis,
                            maxLines: 2,
                            style:
                                const TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  FontWeight.w700,
                              color:
                                  AppColors.adminText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration:
                              BoxDecoration(
                            color: isActive
                                ? AppColors.adminSuccessSoft
                                : AppColors.adminSurfaceMuted,
                            borderRadius:
                                BorderRadius.circular(
                                    20),
                          ),
                          child: Text(
                            isActive
                                ? 'Active'
                                : 'Inactive',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight:
                                  FontWeight.w600,
                              color: isActive
                                  ? AppColors.adminSuccess
                                  : AppColors.adminTextMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      department,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color:
                            AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Program actions',
                onSelected: (value) {
                  if (value == 'edit') {
                    _showProgramDialog(
                      program: program,
                    );
                  }

                  if (value == 'delete') {
                    _confirmDeleteProgram(
                      program,
                    );
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                        ),
                        SizedBox(width: 10),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 18,
                        ),
                        SizedBox(width: 10),
                        Text('Delete'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCriteriaPanel() {
    final program = _selectedProgram();

    return Container(
      decoration: OsasDesign.panel,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'Qualification Criteria',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.adminText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  program == null
                      ? 'Select a program to configure qualification requirements.'
                      : 'Configure the required exam sections for ${program['code']}.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: _selectedExamId,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(
                    labelText: 'Admission Exam',
                    border: OutlineInputBorder(),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: AppColors.adminPrimary,
                        width: 1.5,
                      ),
                    ),
                    prefixIcon: Icon(
                      Icons.assignment_outlined,
                      color: AppColors.adminPrimary,
                    ),
                  ),
                  items: _exams.map((exam) {
                    return DropdownMenuItem<int>(
                      value: exam['id'] as int,
                      child: Text(
                        exam['title']
                                ?.toString() ??
                            'Admission Exam',
                        overflow:
                            TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged:
                      program == null
                          ? null
                          : _selectExam,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          _buildCriteriaBody(),
        ],
      ),
    );
  }

  Widget _buildCriteriaBody() {
    if (_selectedProgramId == null) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.touch_app_outlined,
                size: 40,
                color: AppColors.adminTextMuted,
              ),
              SizedBox(height: 10),
              Text(
                'Select a program first.',
                style: TextStyle(
                  color: AppColors.adminTextMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedExamId == null) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons
                    .assignment_outlined,
                size: 40,
                color: AppColors.adminTextMuted,
              ),
              SizedBox(height: 10),
              Text(
                'Select an admission exam.',
                style: TextStyle(
                  color: AppColors.adminTextMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_isLoadingCriteria) {
      return const Padding(
        padding: EdgeInsets.all(45),
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.adminPrimary,
          ),
        ),
      );
    }

    if (_sections.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons
                    .view_list_outlined,
                size: 40,
                color: AppColors.adminTextMuted,
              ),
              SizedBox(height: 10),
              Text(
                'This exam has no sections yet.',
                style: TextStyle(
                  color: AppColors.adminTextMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding:
              const EdgeInsets.fromLTRB(
            18,
            14,
            18,
            10,
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Exam Sections',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w600,
                    color:
                        AppColors.adminText,
                  ),
                ),
              ),
              Text(
                '${_criteria.length} configured',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.adminTextMuted,
                ),
              ),
            ],
          ),
        ),
        ListView.separated(
          shrinkWrap: true,
          physics:
              const NeverScrollableScrollPhysics(),
          itemCount: _sections.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1),
          itemBuilder: (context, index) {
            final section =
                _sections[index];

            return _buildSectionCriterion(
              section,
            );
          },
        ),
      ],
    );
  }

  Widget _buildSectionCriterion(
    dynamic section,
  ) {
    final criterion =
        _criterionForSection(
      section['id'],
    );

    final configured =
        criterion != null;

    final percentage = configured
        ? criterion['minimum_percentage']
            ?.toString()
        : null;

    final required = configured &&
        criterion['is_required'] == true;

    return Padding(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 14,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: configured
                  ? AppColors.adminPrimarySoft
                  : AppColors.adminSurfaceMuted,
              borderRadius:
                  BorderRadius.circular(10),
            ),
            child: Icon(
              configured
                  ? Icons.check_circle_outline
                  : Icons
                      .radio_button_unchecked,
              size: 19,
              color: configured
                  ? AppColors.adminPrimary
                  : AppColors.adminTextMuted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  section['title']
                          ?.toString() ??
                      'Exam Section',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight:
                        FontWeight.w600,
                    color:
                        AppColors.adminText,
                  ),
                ),
                const SizedBox(height: 4),
                if (configured)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _smallBadge(
                        'Minimum: $percentage%',
                      ),
                      _smallBadge(
                        required
                            ? 'Required'
                            : 'Optional',
                      ),
                    ],
                  )
                else
                  const Text(
                    'No qualification requirement set.',
                    style: TextStyle(
                      fontSize: 10,
                      color:
                          AppColors.adminTextMuted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (configured)
            IconButton(
              tooltip:
                  'Remove criterion',
              onPressed: () {
                _deleteCriterion(
                  criterion,
                );
              },
              icon: const Icon(
                Icons.delete_outline,
                size: 19,
                color: AppColors.adminDanger,
              ),
            ),
          OutlinedButton(
            onPressed: () {
              _showCriterionDialog(
                section,
              );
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
            child: Text(
              configured ? 'Edit' : 'Set',
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallBadge(String text) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.adminPrimarySoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: AppColors.adminPrimary,
        ),
      ),
    );
  }
}
