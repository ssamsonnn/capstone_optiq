part of '../instructor_dashboard.dart';

extension _InstructorSubjectsActions on _InstructorDashboardState {
  Future<void> _loadSubjects({bool showMainLoader = false}) async {
    if (showMainLoader) {
      setState(() {
        _isLoadingSubjects = true;
        _subjectError = null;
      });
    } else {
      setState(() {
        _isRefreshingSubjects = true;
        _subjectError = null;
      });
    }

    try {
      final subjects = await InstructorService.getMySubjects(
        token: widget.token,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _subjects = subjects;

        _isLoadingSubjects = false;
        _isRefreshingSubjects = false;
      });

      _refreshSelectedSubject();

      await _loadDashboardTests(
        subjects,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingSubjects = false;
        _isRefreshingSubjects = false;

        _subjectError = _cleanError(e);
      });
    }
  }

  Future<void> _loadDashboardTests(
    List<Map<String, dynamic>> subjects,
  ) async {
    if (!mounted) {
      return;
    }

    setState(() {
      _isLoadingDashboardTests = true;
      _dashboardTestsError = null;
    });

    try {
      final futures = subjects.map(
        (subject) async {
          final subjectId =
              _toInt(
            subject['id'],
          );

          if (subjectId == null) {
            return <
                Map<String, dynamic>>[];
          }

          try {
            final tests =
                await InstructorService
                    .getTests(
              token: widget.token,
              subjectId: subjectId,
            );

            return tests.map(
              (test) {
                return <
                    String,
                    dynamic>{
                  ...test,
                  '_dashboard_subject':
                      subject,
                };
              },
            ).toList();
          } catch (_) {
            return <
                Map<String, dynamic>>[];
          }
        },
      ).toList();

      final results =
          await Future.wait(
        futures,
      );

      if (!mounted) {
        return;
      }

      final combined = <
          Map<String, dynamic>>[];

      for (final tests in results) {
        combined.addAll(
          tests,
        );
      }

      setState(() {
        _dashboardTests =
            combined;

        _isLoadingDashboardTests =
            false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _dashboardTests = [];

        _isLoadingDashboardTests =
            false;

        _dashboardTestsError =
            _cleanError(e);
      });
    }
  }

  void _refreshSelectedSubject() {
    final selected = _selectedSubject;

    if (selected == null) {
      return;
    }

    final selectedId = _toInt(selected['id']);

    if (selectedId == null) {
      return;
    }

    for (final subject in _subjects) {
      if (_toInt(subject['id']) == selectedId) {
        setState(() {
          _selectedSubject = subject;
        });

        return;
      }
    }
  }

  // =========================================================
  // OPEN SUBJECT
  // =========================================================

  void _openSubject(Map<String, dynamic> subject) {
    setState(() {
      _selectedSubject = subject;

      _selectedSubjectTab = 'Overview';

      _enrolledStudents = [];
      _availableStudents = [];
      _tests = [];
      _questionBank = [];
      _academicResults = [];
      _academicResultsError = null;
    });
  }

  // =========================================================
  // SELECT SUBJECT TAB
  // =========================================================

  void _selectSubjectTab(String tab) {
    setState(() {
      _selectedSubjectTab = tab;
    });

    final subjectId = _toInt(_selectedSubject?['id']);

    if (subjectId == null) {
      return;
    }

    if (tab == 'Students') {
      _loadEnrolledStudents(subjectId);
    }

    if (tab == 'Tests') {
      _loadTests(subjectId);
    }

    if (tab == 'Question Bank') {
      _loadQuestionBank(subjectId);
    }

    if (tab == 'Results') {
      _loadAcademicResultsForSubject(subjectId);
    }
  }

  // =========================================================
  // ENROLLED STUDENTS
  // =========================================================

  Future<void> _loadEnrolledStudents(int subjectId) async {
    if (_isLoadingEnrolledStudents) {
      return;
    }

    setState(() {
      _isLoadingEnrolledStudents = true;
    });

    try {
      final students = await InstructorService.getEnrolledStudents(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _enrolledStudents = students;

        _isLoadingEnrolledStudents = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingEnrolledStudents = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // AVAILABLE STUDENTS
  // =========================================================

  Future<void> _loadAvailableStudents(int subjectId) async {
    setState(() {
      _isLoadingAvailableStudents = true;
    });

    try {
      final students = await InstructorService.getAvailableStudents(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _availableStudents = students;

        _isLoadingAvailableStudents = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingAvailableStudents = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // TESTS
  // =========================================================


  // =========================================================
  // CREATE SUBJECT
  // =========================================================

  Future<void> _showCreateSubjectDialog() async {
    final codeController = TextEditingController();
    final nameController = TextEditingController();

    const scheduleDayOptions = [
      ('MON', 'Mon'),
      ('TUE', 'Tue'),
      ('WED', 'Wed'),
      ('THU', 'Thu'),
      ('FRI', 'Fri'),
      ('SAT', 'Sat'),
    ];

    final selectedDays = <String>{};

    TimeOfDay? startTime;
    TimeOfDay? endTime;

    bool isCreating = false;
    String? dialogError;

    String apiTime(
      TimeOfDay value,
    ) {
      final hour =
          value.hour.toString().padLeft(
        2,
        '0',
      );

      final minute =
          value.minute.toString().padLeft(
        2,
        '0',
      );

      return '$hour:$minute:00';
    }

    String friendlyTime(
      TimeOfDay? value,
    ) {
      if (value == null) {
        return 'Select time';
      }

      final hour =
          value.hourOfPeriod == 0
              ? 12
              : value.hourOfPeriod;

      final minute =
          value.minute.toString().padLeft(
        2,
        '0',
      );

      final period =
          value.period == DayPeriod.am
              ? 'AM'
              : 'PM';

      return '$hour:$minute $period';
    }

    int minutesOfDay(
      TimeOfDay value,
    ) {
      return (
        value.hour * 60
        + value.minute
      );
    }

    String schedulePreview() {
      if (
        selectedDays.isEmpty ||
        startTime == null ||
        endTime == null
      ) {
        return (
          'Choose the class days, '
          'start time, and end time.'
        );
      }

      final labels = scheduleDayOptions
          .where(
            (item) =>
                selectedDays.contains(
              item.$1,
            ),
          )
          .map(
            (item) => item.$2,
          )
          .join(', ');

      return (
        '$labels • '
        '${friendlyTime(startTime)} - '
        '${friendlyTime(endTime)}'
      );
    }

    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            Future<void> pickStartTime() async {
              final selected =
                  await showTimePicker(
                context: dialogContext,
                initialTime:
                    startTime ??
                    const TimeOfDay(
                      hour: 8,
                      minute: 0,
                    ),
              );

              if (
                selected != null &&
                dialogContext.mounted
              ) {
                setDialogState(() {
                  startTime = selected;

                  if (
                    endTime != null &&
                    minutesOfDay(endTime!) <=
                        minutesOfDay(
                          selected,
                        )
                  ) {
                    endTime = null;
                  }

                  dialogError = null;
                });
              }
            }

            Future<void> pickEndTime() async {
              final selected =
                  await showTimePicker(
                context: dialogContext,
                initialTime:
                    endTime ??
                    const TimeOfDay(
                      hour: 10,
                      minute: 0,
                    ),
              );

              if (
                selected != null &&
                dialogContext.mounted
              ) {
                setDialogState(() {
                  endTime = selected;
                  dialogError = null;
                });
              }
            }

            Future<void> submit() async {
              final code =
                  codeController.text.trim();

              final name =
                  nameController.text.trim();

              if (
                code.isEmpty ||
                name.isEmpty
              ) {
                setDialogState(() {
                  dialogError =
                      'Subject code and subject name are required.';
                });

                return;
              }

              if (selectedDays.isEmpty) {
                setDialogState(() {
                  dialogError =
                      'Select at least one class day.';
                });

                return;
              }

              if (
                startTime == null ||
                endTime == null
              ) {
                setDialogState(() {
                  dialogError =
                      'Select the class start and end time.';
                });

                return;
              }

              if (
                minutesOfDay(endTime!) <=
                minutesOfDay(startTime!)
              ) {
                setDialogState(() {
                  dialogError =
                      'End time must be later than start time.';
                });

                return;
              }

              final orderedDays =
                  scheduleDayOptions
                      .where(
                        (item) =>
                            selectedDays
                                .contains(
                          item.$1,
                        ),
                      )
                      .map(
                        (item) =>
                            item.$1,
                      )
                      .toList();

              setDialogState(() {
                isCreating = true;
                dialogError = null;
              });

              try {
                await InstructorService.createSubject(
                  token: widget.token,
                  code: code,
                  name: name,
                  scheduleDays:
                      orderedDays,
                  scheduleStartTime:
                      apiTime(
                    startTime!,
                  ),
                  scheduleEndTime:
                      apiTime(
                    endTime!,
                  ),
                );

                if (!dialogContext.mounted) {
                  return;
                }

                Navigator.of(
                  dialogContext,
                ).pop(true);
              } catch (e) {
                if (!dialogContext.mounted) {
                  return;
                }

                setDialogState(() {
                  isCreating = false;
                  dialogError =
                      _cleanError(e);
                });
              }
            }

            return AlertDialog(
              backgroundColor: Colors.white,
              titlePadding:
                  const EdgeInsets.fromLTRB(
                24,
                24,
                24,
                0,
              ),
              contentPadding:
                  const EdgeInsets.fromLTRB(
                24,
                18,
                24,
                8,
              ),
              actionsPadding:
                  const EdgeInsets.fromLTRB(
                24,
                8,
                24,
                20,
              ),
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  18,
                ),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons
                        .add_box_outlined,
                    color: AdminColors.adminPrimary,
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Create Subject',
                    style: TextStyle(
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 560,
                child:
                    SingleChildScrollView(
                  child: Column(
                    mainAxisSize:
                        MainAxisSize.min,
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      const Text(
                        'The subject will automatically be assigned to you and your department. The schedule below will also appear on your weekly dashboard.',
                        style: TextStyle(
                          color:
                              AppColors
                                  .textGray,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(
                        height: 20,
                      ),

                      TextField(
                        controller:
                            codeController,
                        enabled:
                            !isCreating,
                        textCapitalization:
                            TextCapitalization
                                .characters,
                        decoration:
                            const InputDecoration(
                          labelText:
                              'Subject Code *',
                          hintText:
                              'Example: ITWM103',
                          prefixIcon: Icon(
                            Icons.tag_rounded,
                          ),
                          border:
                              OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(
                        height: 14,
                      ),

                      TextField(
                        controller:
                            nameController,
                        enabled:
                            !isCreating,
                        decoration:
                            const InputDecoration(
                          labelText:
                              'Subject Name *',
                          hintText:
                              'Example: Web Development',
                          prefixIcon: Icon(
                            Icons
                                .menu_book_outlined,
                          ),
                          border:
                              OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(
                        height: 20,
                      ),

                      const Text(
                        'Class Days *',
                        style: TextStyle(
                          color:
                              AppColors
                                  .textDark,
                          fontSize: 13,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),

                      const SizedBox(
                        height: 9,
                      ),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            scheduleDayOptions
                                .map(
                          (item) {
                            final selected =
                                selectedDays
                                    .contains(
                              item.$1,
                            );

                            return FilterChip(
                              selected:
                                  selected,
                              label: Text(
                                item.$2,
                              ),
                              showCheckmark:
                                  false,
                              selectedColor:
                                  AdminColors.adminPrimarySoft,
                              side:
                                  BorderSide(
                                color: selected
                                    ? AdminColors.adminPrimary
                                    : AdminColors.adminBorder,
                              ),
                              labelStyle:
                                  TextStyle(
                                color: selected
                                    ? AdminColors.adminPrimary
                                    : AppColors
                                        .textGray,
                                fontWeight:
                                    selected
                                        ? FontWeight
                                            .w700
                                        : FontWeight
                                            .w500,
                              ),
                              onSelected:
                                  isCreating
                                      ? null
                                      : (
                                          value,
                                        ) {
                                          setDialogState(
                                            () {
                                              if (value) {
                                                selectedDays
                                                    .add(
                                                  item.$1,
                                                );
                                              } else {
                                                selectedDays
                                                    .remove(
                                                  item.$1,
                                                );
                                              }

                                              dialogError =
                                                  null;
                                            },
                                          );
                                        },
                            );
                          },
                        ).toList(),
                      ),

                      const SizedBox(
                        height: 18,
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap:
                                  isCreating
                                      ? null
                                      : pickStartTime,
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                10,
                              ),
                              child:
                                  InputDecorator(
                                decoration:
                                    const InputDecoration(
                                  labelText:
                                      'Start Time *',
                                  prefixIcon:
                                      Icon(
                                    Icons
                                        .schedule_outlined,
                                  ),
                                  border:
                                      OutlineInputBorder(),
                                ),
                                child: Text(
                                  friendlyTime(
                                    startTime,
                                  ),
                                  style:
                                      TextStyle(
                                    color: startTime ==
                                            null
                                        ? AppColors
                                            .textGray
                                        : AppColors
                                            .textDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 12,
                          ),
                          Expanded(
                            child: InkWell(
                              onTap:
                                  isCreating
                                      ? null
                                      : pickEndTime,
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                10,
                              ),
                              child:
                                  InputDecorator(
                                decoration:
                                    const InputDecoration(
                                  labelText:
                                      'End Time *',
                                  prefixIcon:
                                      Icon(
                                    Icons
                                        .schedule_rounded,
                                  ),
                                  border:
                                      OutlineInputBorder(),
                                ),
                                child: Text(
                                  friendlyTime(
                                    endTime,
                                  ),
                                  style:
                                      TextStyle(
                                    color: endTime ==
                                            null
                                        ? AppColors
                                            .textGray
                                        : AppColors
                                            .textDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 14,
                      ),

                      Container(
                        width: double.infinity,
                        padding:
                            const EdgeInsets.all(
                          13,
                        ),
                        decoration:
                            BoxDecoration(
                          color: AdminColors.adminSurfaceMuted,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            10,
                          ),
                          border: Border.all(
                            color: AdminColors.adminBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons
                                  .calendar_month_outlined,
                              color:
                                  AdminColors.adminPrimary,
                              size: 20,
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            Expanded(
                              child: Text(
                                schedulePreview(),
                                style:
                                    const TextStyle(
                                  color:
                                      AppColors
                                          .textDark,
                                  fontSize: 12,
                                  fontWeight:
                                      FontWeight
                                          .w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (
                        dialogError != null
                      ) ...[
                        const SizedBox(
                          height: 14,
                        ),
                        Container(
                          width:
                              double.infinity,
                          padding:
                              const EdgeInsets
                                  .all(
                            11,
                          ),
                          decoration:
                              BoxDecoration(
                            color:
                                const Color(
                              0xFFFEF2F2,
                            ),
                            borderRadius:
                                BorderRadius
                                    .circular(
                              8,
                            ),
                          ),
                          child: Text(
                            dialogError!,
                            style:
                                const TextStyle(
                              color:
                                  AppColors
                                      .error,
                              fontSize: 12,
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
                  onPressed:
                      isCreating
                          ? null
                          : () {
                              Navigator.of(
                                dialogContext,
                              ).pop(false);
                            },
                  child:
                      const Text(
                    'Cancel',
                  ),
                ),
                ElevatedButton.icon(
                  onPressed:
                      isCreating
                          ? null
                          : submit,
                  style:
                      ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor:
                        AdminColors.adminPrimary,
                    foregroundColor:
                        Colors.white,
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                  ),
                  icon: isCreating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2,
                            color:
                                Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.add_rounded,
                        ),
                  label: Text(
                    isCreating
                        ? 'Creating...'
                        : 'Create Subject',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    codeController.dispose();
    nameController.dispose();

    if (
      created == true &&
      mounted
    ) {
      await _loadSubjects();

      if (!mounted) {
        return;
      }

      _showMessage(
        'Subject created successfully.',
      );
    }
  }

  Widget _buildMySubjects() {
    final isNarrow =
        MediaQuery.sizeOf(context).width < 700;

    const primaryBlue =
        AdminColors.adminPrimary;
    const darkText =
        AdminColors.adminText;
    const mutedText =
        AdminColors.adminTextMuted;
    const border =
        AdminColors.adminBorder;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 18 : 32,
        isNarrow ? 20 : 28,
        isNarrow ? 18 : 32,
        40,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          if (isNarrow)
            Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'INSTRUCTOR PORTAL',
                  style: TextStyle(
                    color: primaryBlue,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'My Subjects',
                  style: TextStyle(
                    fontSize: 26,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Create and manage your own subjects.',
                  style: TextStyle(
                    color: mutedText,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed:
                        _showCreateSubjectDialog,
                    icon: const Icon(
                      Icons.add_rounded,
                      size: 19,
                    ),
                    label: const Text(
                      'Create Subject',
                    ),
                    style:
                        ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor:
                          primaryBlue,
                      foregroundColor:
                          Colors.white,
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          10,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed:
                        _isRefreshingSubjects
                            ? null
                            : () {
                                _loadSubjects();
                              },
                    icon:
                        _isRefreshingSubjects
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color:
                                      primaryBlue,
                                ),
                              )
                            : const Icon(
                                Icons.refresh_rounded,
                                size: 18,
                              ),
                    label: const Text(
                      'Refresh',
                    ),
                    style:
                        OutlinedButton.styleFrom(
                      foregroundColor:
                          primaryBlue,
                      side: const BorderSide(
                        color: border,
                      ),
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          10,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else if (false)
            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'INSTRUCTOR PORTAL',
                        style: TextStyle(
                          color: primaryBlue,
                          fontSize: 10,
                          fontWeight:
                              FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'My Subjects',
                        style: TextStyle(
                          fontSize: 27,
                          height: 1.1,
                          fontWeight:
                              FontWeight.w800,
                          color: darkText,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Create and manage your own subjects.',
                        style: TextStyle(
                          color: mutedText,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                OutlinedButton.icon(
                  onPressed:
                      _isRefreshingSubjects
                          ? null
                          : () {
                              _loadSubjects();
                            },
                  icon:
                      _isRefreshingSubjects
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2,
                                color:
                                    primaryBlue,
                              ),
                            )
                          : const Icon(
                              Icons.refresh_rounded,
                              size: 18,
                            ),
                  label: const Text('Refresh'),
                  style:
                      OutlinedButton.styleFrom(
                    foregroundColor:
                        primaryBlue,
                    backgroundColor:
                        Colors.white,
                    side: const BorderSide(
                      color: border,
                    ),
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed:
                      _showCreateSubjectDialog,
                  icon: const Icon(
                    Icons.add_rounded,
                    size: 19,
                  ),
                  label: const Text(
                    'Create Subject',
                  ),
                  style:
                      ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor:
                        primaryBlue,
                    foregroundColor:
                        Colors.white,
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        10,
                      ),
                    ),
                  ),
                ),
              ],
            ),

          if (!isNarrow)
            _buildInstructorPageHeader(
              title: 'My Subjects',
              subtitle: 'Create and manage your own subjects.',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isRefreshingSubjects
                        ? null
                        : () {
                            _loadSubjects();
                          },
                    icon: _isRefreshingSubjects
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.adminPrimary,
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            size: 17,
                          ),
                    label: const Text('Refresh'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.adminPrimary,
                      side: const BorderSide(
                        color: AppColors.adminBorder,
                      ),
                      backgroundColor: AppColors.adminSurface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _showCreateSubjectDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Create Subject'),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.adminPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 24),

          Container(
            width: double.infinity,
            padding: EdgeInsets.all(
              isNarrow ? 16 : 20,
            ),
            decoration: BoxDecoration(
              color: AdminColors.adminSurface,
              borderRadius:
                  BorderRadius.circular(14),
              border: Border.all(
                color: border,
              ),
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration:
                          BoxDecoration(
                        color: AdminColors.adminPrimarySoft,
                        borderRadius:
                            BorderRadius.circular(
                          10,
                        ),
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: primaryBlue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'All Subjects',
                            style: TextStyle(
                              color: darkText,
                              fontSize: 17,
                              fontWeight:
                                  FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Open a subject to manage students, tests, questions, schedules, and results.',
                            style: TextStyle(
                              color: mutedText,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_isLoadingSubjects)
                      Container(
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration:
                            BoxDecoration(
                          color: AdminColors.adminPrimarySoft,
                          borderRadius:
                              BorderRadius.circular(
                            20,
                          ),
                        ),
                        child: Text(
                          '${_subjects.length} subject${_subjects.length == 1 ? '' : 's'}',
                          style:
                              const TextStyle(
                            color: primaryBlue,
                            fontSize: 10,
                            fontWeight:
                                FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                _buildSubjects(
                  dashboardMode: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjects({
    required bool dashboardMode,
  }) {
    if (_isLoadingSubjects) {
      return const Padding(
        padding: EdgeInsets.all(36),
        child: Center(
          child:
              CircularProgressIndicator(),
        ),
      );
    }

    if (
      _subjectError != null &&
      _subjects.isEmpty
    ) {
      return _emptyState(
        icon: Icons.error_outline,
        title:
            'Unable to load subjects',
        subtitle: _subjectError!,
      );
    }

    if (_subjects.isEmpty) {
      return _emptyState(
        icon:
            Icons.menu_book_outlined,
        title: 'No subjects yet',
        subtitle:
            'Create your first subject to get started.',
      );
    }

    final list =
        dashboardMode
            ? _subjects.take(4).toList()
            : _subjects;

    if (dashboardMode) {
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children:
            list.map(
          (subject) {
            return SizedBox(
              width: 420,
              child:
                  _subjectCard(subject),
            );
          },
        ).toList(),
      );
    }

    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final width =
            constraints.maxWidth;

        final columns =
            width >= 1180
                ? 3
                : width >= 760
                    ? 2
                    : 1;

        const gap = 16.0;

        final cardWidth =
            (width -
                    (gap *
                        (columns - 1))) /
                columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final subject
                in list)
              SizedBox(
                width: cardWidth,
                child:
                    _subjectCard(subject),
              ),
          ],
        );
      },
    );
  }

  Widget _subjectCard(
    Map<String, dynamic> subject,
  ) {
    const primaryBlue =
        AdminColors.adminPrimary;
    const softBlue =
        AdminColors.adminPrimarySoft;
    const darkText =
        AdminColors.adminText;
    const mutedText =
        AdminColors.adminTextMuted;
    const border =
        AdminColors.adminBorder;

    final code =
        subject['code']?.toString() ??
            '';

    final name =
        subject['name']?.toString() ??
            '';

    final schedule =
        subject['schedule']
                ?.toString()
                .trim() ??
            '';

    final departmentCode =
        subject['department_code']
                ?.toString()
                .trim() ??
            '';

    final enrolled =
        _toInt(
          subject[
              'enrolled_students'],
        ) ??
        0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _openSubject(subject);
        },
        borderRadius:
            BorderRadius.circular(13),
        child: Container(
          constraints:
              const BoxConstraints(
            minHeight: 218,
          ),
          padding:
              const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AdminColors.adminSurface,
            borderRadius:
                BorderRadius.circular(13),
            border: Border.all(
              color: border,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black
                    .withValues(
                  alpha: 0.025,
                ),
                blurRadius: 12,
                offset:
                    const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration:
                        BoxDecoration(
                      color: softBlue,
                      borderRadius:
                          BorderRadius.circular(
                        11,
                      ),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: primaryBlue,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 7,
                          runSpacing: 5,
                          crossAxisAlignment:
                              WrapCrossAlignment
                                  .center,
                          children: [
                            Text(
                              code,
                              maxLines: 1,
                              overflow:
                                  TextOverflow.ellipsis,
                              style:
                                  const TextStyle(
                                color:
                                    primaryBlue,
                                fontSize: 11,
                                fontWeight:
                                    FontWeight.w800,
                              ),
                            ),
                            if (departmentCode
                                .isNotEmpty)
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration:
                                    BoxDecoration(
                                  color:
                                      AdminColors.adminSurfaceMuted,
                                  borderRadius:
                                      BorderRadius.circular(
                                    20,
                                  ),
                                ),
                                child: Text(
                                  departmentCode,
                                  style:
                                      const TextStyle(
                                    color: mutedText,
                                    fontSize: 9,
                                    fontWeight:
                                        FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          name,
                          maxLines: 2,
                          overflow:
                              TextOverflow.ellipsis,
                          style:
                              const TextStyle(
                            color: darkText,
                            fontSize: 16,
                            height: 1.2,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AdminColors.adminTextMuted,
                    size: 21,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AdminColors.adminSurfaceMuted,
                  borderRadius:
                      BorderRadius.circular(9),
                  border: Border.all(
                    color: AdminColors.adminBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      schedule.isNotEmpty
                          ? Icons.schedule_rounded
                          : Icons.schedule_outlined,
                      size: 16,
                      color:
                          schedule.isNotEmpty
                              ? primaryBlue
                              : mutedText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        schedule.isNotEmpty
                            ? schedule
                            : 'No schedule set',
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                              schedule.isNotEmpty
                                  ? darkText
                                  : mutedText,
                          fontSize: 11,
                          fontWeight:
                              schedule.isNotEmpty
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.groups_2_outlined,
                    size: 16,
                    color: mutedText,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '$enrolled enrolled student${enrolled == 1 ? '' : 's'}',
                    style:
                        const TextStyle(
                      color: mutedText,
                      fontSize: 11,
                      fontWeight:
                          FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: 16,
              ),
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 12,
                ),
                child: Divider(
                  height: 1,
                  color: border,
                ),
              ),
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Manage subject',
                      style: TextStyle(
                        color: mutedText,
                        fontSize: 10,
                        fontWeight:
                            FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    'Open Subject',
                    style: TextStyle(
                      color: primaryBlue,
                      fontSize: 11,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 5),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: primaryBlue,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // SUBJECT DETAILS
  // =========================================================

  Widget _buildSubjectDetails() {
    final subject = _selectedSubject!;

    const primaryBlue =
        AdminColors.adminPrimary;
    const softBlue =
        AdminColors.adminPrimarySoft;
    const darkText =
        AdminColors.adminText;
    const mutedText =
        AdminColors.adminTextMuted;
    const border =
        AdminColors.adminBorder;

    final code =
        subject['code']?.toString() ??
            '';

    final name =
        subject['name']?.toString() ??
            '';

    final departmentCode =
        subject['department_code']
                ?.toString()
                .trim() ??
            '';

    final departmentName =
        subject['department_name']
                ?.toString()
                .trim() ??
            '';

    final schedule =
        subject['schedule']
                ?.toString()
                .trim() ??
            '';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        32,
        26,
        32,
        40,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _buildInstructorPageHeader(
            title: name.isEmpty ? 'Subject Details' : name,
            subtitle: departmentCode.isEmpty
                ? 'Manage your subject, students, and assessments.'
                : '$departmentCode • Manage your subject, students, and assessments.',
          ),

          const SizedBox(height: 16),

          TextButton.icon(
            onPressed: () {
              setState(() {
                _selectedSubject = null;
                _selectedSubjectTab =
                    'Overview';
              });
            },
            icon: const Icon(
              Icons.arrow_back_rounded,
              size: 18,
            ),
            label: const Text(
              'Back to My Subjects',
            ),
            style:
                TextButton.styleFrom(
              foregroundColor:
                  primaryBlue,
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 0,
                vertical: 8,
              ),
            ),
          ),

          const SizedBox(
            height: 10,
          ),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(
              22,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              border: Border.all(
                color: border,
              ),
            ),
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration:
                      BoxDecoration(
                    color: softBlue,
                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color:
                        primaryBlue,
                    size: 27,
                  ),
                ),

                const SizedBox(
                  width: 16,
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment:
                            WrapCrossAlignment
                                .center,
                        children: [
                          Text(
                            code,
                            style:
                                const TextStyle(
                              color:
                                  primaryBlue,
                              fontSize: 12,
                              fontWeight:
                                  FontWeight
                                      .w800,
                              letterSpacing:
                                  0.2,
                            ),
                          ),
                          if (departmentCode
                              .isNotEmpty)
                            Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration:
                                  BoxDecoration(
                                color:
                                    AdminColors.adminSurfaceMuted,
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  20,
                                ),
                              ),
                              child: Text(
                                departmentCode,
                                style:
                                    const TextStyle(
                                  color:
                                      mutedText,
                                  fontSize: 9,
                                  fontWeight:
                                      FontWeight
                                          .w700,
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(
                        height: 5,
                      ),

                      Text(
                        name,
                        style:
                            const TextStyle(
                          color: darkText,
                          fontSize: 28,
                          height: 1.1,
                          fontWeight:
                              FontWeight.w800,
                          letterSpacing:
                              -0.4,
                        ),
                      ),

                      const SizedBox(
                        height: 11,
                      ),

                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          if (departmentName
                              .isNotEmpty)
                            _subjectHeaderChip(
                              icon: Icons
                                  .account_balance_outlined,
                              label:
                                  departmentName,
                            ),
                          if (schedule
                              .isNotEmpty)
                            _subjectHeaderChip(
                              icon: Icons
                                  .schedule_rounded,
                              label:
                                  schedule,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.all(
              6,
            ),
            decoration: BoxDecoration(
              color: AdminColors.adminSurface,
              borderRadius:
                  BorderRadius.circular(
                12,
              ),
              border: Border.all(
                color: border,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _subjectTab(
                    'Overview',
                    Icons
                        .dashboard_outlined,
                  ),
                ),
                const SizedBox(
                  width: 6,
                ),
                Expanded(
                  child: _subjectTab(
                    'Students',
                    Icons
                        .people_outline,
                  ),
                ),
                const SizedBox(
                  width: 6,
                ),
                Expanded(
                  child: _subjectTab(
                    'Tests',
                    Icons
                        .assignment_outlined,
                  ),
                ),
                const SizedBox(
                  width: 6,
                ),
                Expanded(
                  child: _subjectTab(
                    'Question Bank',
                    Icons
                        .inventory_2_outlined,
                  ),
                ),
                const SizedBox(
                  width: 6,
                ),
                Expanded(
                  child: _subjectTab(
                    'Results',
                    Icons.bar_chart_outlined,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 22,
          ),

          if (_selectedSubjectTab == 'Overview') _buildOverview(subject),

          if (_selectedSubjectTab == 'Students') _buildStudents(subject),

          if (_selectedSubjectTab == 'Tests') _buildTests(subject),

          if (_selectedSubjectTab == 'Question Bank')
            _buildQuestionBank(subject),

          if (_selectedSubjectTab == 'Results')
            _buildAcademicResults(subject),
        ],
      ),
    );
  }

  Widget _subjectHeaderChip({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: AdminColors.adminSurfaceMuted,
        borderRadius:
            BorderRadius.circular(
          9,
        ),
        border: Border.all(
          color: AdminColors.adminBorder,
        ),
      ),
      child: Row(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: AdminColors.adminTextMuted,
          ),
          const SizedBox(
            width: 6,
          ),
          Text(
            label,
            style: const TextStyle(
              color: AdminColors.adminTextMuted,
              fontSize: 10,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _subjectTab(
    String label,
    IconData icon,
  ) {
    const primaryBlue =
        AdminColors.adminPrimary;

    final selected =
        _selectedSubjectTab ==
        label;

    return InkWell(
      onTap: () {
        _selectSubjectTab(
          label,
        );
      },
      borderRadius:
          BorderRadius.circular(
        9,
      ),
      child: AnimatedContainer(
        duration: const Duration(
          milliseconds: 200,
        ),
        curve:
            Curves.easeOutCubic,
        padding:
            const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AdminColors.adminPrimarySoft
              : Colors.transparent,
          borderRadius:
              BorderRadius.circular(
            9,
          ),
        ),
        child: Row(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? primaryBlue
                  : AdminColors.adminTextMuted,
            ),
            const SizedBox(
              width: 8,
            ),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? primaryBlue
                    : AdminColors.adminTextMuted,
                fontSize: 12,
                fontWeight:
                    selected
                        ? FontWeight
                            .w700
                        : FontWeight
                            .w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // OVERVIEW
  // =========================================================

  Widget _buildOverview(
    Map<String, dynamic> subject,
  ) {
    const primaryBlue =
        AdminColors.adminPrimary;
    const darkText =
        AdminColors.adminText;
    const mutedText =
        AdminColors.adminTextMuted;
    const border =
        AdminColors.adminBorder;

    final enrolled =
        _toInt(
          subject[
              'enrolled_students'],
        ) ??
        0;

    final schedule =
        subject['schedule']
                ?.toString()
                .trim() ??
            '';

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (
            context,
            constraints,
          ) {
            final useColumn =
                constraints.maxWidth <
                720;

            final first =
                _subjectOverviewStatCard(
              title:
                  'Enrolled Students',
              value: '$enrolled',
              subtitle:
                  'Students currently enrolled',
              icon:
                  Icons.groups_2_rounded,
            );

            final second =
                _subjectOverviewStatCard(
              title: 'Tests',
              value:
                  '${_tests.length}',
              subtitle:
                  'Academic tests in this subject',
              icon: Icons
                  .assignment_outlined,
            );

            if (useColumn) {
              return Column(
                children: [
                  first,
                  const SizedBox(
                    height: 12,
                  ),
                  second,
                ],
              );
            }

            return Row(
              children: [
                Expanded(
                  child: first,
                ),
                const SizedBox(
                  width: 16,
                ),
                Expanded(
                  child: second,
                ),
              ],
            );
          },
        ),

        const SizedBox(
          height: 18,
        ),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(
            22,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: border,
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration:
                        BoxDecoration(
                      color:
                          AdminColors.adminPrimarySoft,
                      borderRadius:
                          BorderRadius
                              .circular(
                        10,
                      ),
                    ),
                    child:
                        const Icon(
                      Icons
                          .info_outline_rounded,
                      color:
                          primaryBlue,
                      size: 20,
                    ),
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
                          'Subject Information',
                          style:
                              TextStyle(
                            color:
                                darkText,
                            fontSize: 17,
                            fontWeight:
                                FontWeight
                                    .w800,
                          ),
                        ),
                        SizedBox(
                          height: 3,
                        ),
                        Text(
                          'Basic information and class schedule',
                          style:
                              TextStyle(
                            color:
                                mutedText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(
                height: 18,
              ),

              _subjectInfoRow(
                icon:
                    Icons.tag_rounded,
                label:
                    'Subject Code',
                value:
                    subject['code']
                            ?.toString() ??
                        '-',
              ),

              const Divider(
                height: 1,
                color: border,
              ),

              _subjectInfoRow(
                icon: Icons
                    .menu_book_outlined,
                label:
                    'Subject Name',
                value:
                    subject['name']
                            ?.toString() ??
                        '-',
              ),

              const Divider(
                height: 1,
                color: border,
              ),

              _subjectInfoRow(
                icon: Icons
                    .account_balance_outlined,
                label:
                    'Department',
                value:
                    subject[
                                'department_name']
                            ?.toString() ??
                        '-',
              ),

              const Divider(
                height: 1,
                color: border,
              ),

              _subjectInfoRow(
                icon:
                    Icons.schedule_rounded,
                label: 'Schedule',
                value:
                    schedule.isNotEmpty
                        ? schedule
                        : 'No schedule set',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _subjectOverviewStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
  }) {
    const primaryBlue =
        AdminColors.adminPrimary;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 118,
      ),
      padding: const EdgeInsets.all(
        18,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: AdminColors.adminBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration:
                BoxDecoration(
              color: AdminColors.adminPrimarySoft,
              borderRadius:
                  BorderRadius.circular(
                12,
              ),
            ),
            child: Icon(
              icon,
              color:
                  primaryBlue,
              size: 22,
            ),
          ),
          const SizedBox(
            width: 14,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:
                      const TextStyle(
                    color: AdminColors.adminTextMuted,
                    fontSize: 11,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  value,
                  style:
                      const TextStyle(
                    color: AdminColors.adminText,
                    fontSize: 25,
                    height: 1,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
                const SizedBox(
                  height: 6,
                ),
                Text(
                  subtitle,
                  style:
                      const TextStyle(
                    color: AdminColors.adminTextMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _subjectInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 14,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration:
                BoxDecoration(
              color: AdminColors.adminSurfaceMuted,
              borderRadius:
                  BorderRadius.circular(
                8,
              ),
            ),
            child: Icon(
              icon,
              size: 17,
              color: AdminColors.adminTextMuted,
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          SizedBox(
            width: 150,
            child: Text(
              label,
              style:
                  const TextStyle(
                color: AdminColors.adminTextMuted,
                fontSize: 11,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Text(
              value,
              style:
                  const TextStyle(
                color: AdminColors.adminText,
                fontSize: 12,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }


  // =========================================================
  // STUDENTS
  // =========================================================

  Widget _buildStudents(
    Map<String, dynamic> subject,
  ) {
    const primaryBlue =
        AdminColors.adminPrimary;
    const softBlue =
        AdminColors.adminPrimarySoft;
    const darkText =
        AdminColors.adminText;
    const mutedText =
        AdminColors.adminTextMuted;
    const border =
        AdminColors.adminBorder;
    const success =
        Color(0xFF15803D);
    const successSoft =
        Color(0xFFECFDF3);

    final subjectId =
        _toInt(subject['id']);

    final code =
        subject['invitation_code']
            ?.toString();

    final expiration =
        subject[
                'invitation_code_expires_at']
            ?.toString();

    final valid =
        subject[
                'invitation_code_valid'] ==
            true;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'Students',
                    style: TextStyle(
                      color: darkText,
                      fontSize: 21,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Manage enrollment, invitation codes, and direct subject invitations.',
                    style: TextStyle(
                      color: mutedText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: subjectId == null
                  ? null
                  : () {
                      _showInviteStudentsDialog(
                        subjectId,
                      );
                    },
              icon: const Icon(
                Icons.person_add_alt_1_rounded,
                size: 18,
              ),
              label: const Text(
                'Invite Students',
              ),
              style:
                  ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor:
                    primaryBlue,
                foregroundColor:
                    Colors.white,
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 14,
                ),
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(
            20,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: border,
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration:
                        BoxDecoration(
                      color: softBlue,
                      borderRadius:
                          BorderRadius.circular(
                        11,
                      ),
                    ),
                    child: const Icon(
                      Icons.key_rounded,
                      color:
                          primaryBlue,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Subject Invitation Code',
                          style: TextStyle(
                            color: darkText,
                            fontSize: 16,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Students can enter this code to join the subject directly.',
                          style: TextStyle(
                            color: mutedText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              if (
                code != null &&
                code.isNotEmpty
              )
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.all(
                    16,
                  ),
                  decoration:
                      BoxDecoration(
                    color:
                        AdminColors.adminSurfaceMuted,
                    borderRadius:
                        BorderRadius.circular(
                      11,
                    ),
                    border: Border.all(
                      color:
                          AdminColors.adminBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ACTIVE CODE',
                              style: TextStyle(
                                color: mutedText,
                                fontSize: 9,
                                fontWeight:
                                    FontWeight.w700,
                                letterSpacing:
                                    0.8,
                              ),
                            ),
                            const SizedBox(
                              height: 6,
                            ),
                            SelectableText(
                              code,
                              style:
                                  const TextStyle(
                                color:
                                    primaryBlue,
                                fontSize: 24,
                                fontWeight:
                                    FontWeight.w800,
                                letterSpacing:
                                    3,
                              ),
                            ),
                            if (
                              expiration !=
                                  null &&
                              expiration
                                  .isNotEmpty
                            ) ...[
                              const SizedBox(
                                height: 7,
                              ),
                              Text(
                                'Expires: ${_formatDateTime(expiration)}',
                                style:
                                    const TextStyle(
                                  color:
                                      mutedText,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration:
                            BoxDecoration(
                          color: valid
                              ? successSoft
                              : const Color(
                                  0xFFFEF2F2,
                                ),
                          borderRadius:
                              BorderRadius.circular(
                            20,
                          ),
                        ),
                        child: Text(
                          valid
                              ? 'ACTIVE'
                              : 'EXPIRED',
                          style: TextStyle(
                            color: valid
                                ? success
                                : const Color(
                                    0xFFDC2626,
                                  ),
                            fontSize: 9,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.all(
                    16,
                  ),
                  decoration:
                      BoxDecoration(
                    color:
                        AdminColors.adminSurfaceMuted,
                    borderRadius:
                        BorderRadius.circular(
                      11,
                    ),
                    border: Border.all(
                      color:
                          AdminColors.adminBorder,
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons
                            .info_outline_rounded,
                        size: 18,
                        color: mutedText,
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'No invitation code generated yet.',
                          style:
                              TextStyle(
                            color:
                                mutedText,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 14),

              Align(
                alignment:
                    Alignment.centerLeft,
                child:
                    OutlinedButton.icon(
                  onPressed:
                      subjectId == null ||
                              _isGeneratingCode
                          ? null
                          : () {
                              _generateCode(
                                subjectId,
                              );
                            },
                  icon:
                      _isGeneratingCode
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2,
                                color:
                                    primaryBlue,
                              ),
                            )
                          : const Icon(
                              Icons
                                  .key_rounded,
                              size: 17,
                            ),
                  label: Text(
                    _isGeneratingCode
                        ? 'Generating...'
                        : code != null &&
                                code.isNotEmpty
                            ? 'Generate New Code'
                            : 'Generate Code',
                  ),
                  style:
                      OutlinedButton.styleFrom(
                    foregroundColor:
                        primaryBlue,
                    side:
                        const BorderSide(
                      color:
                          primaryBlue,
                    ),
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 15,
                      vertical: 12,
                    ),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        9,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(
            20,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: border,
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration:
                        BoxDecoration(
                      color: softBlue,
                      borderRadius:
                          BorderRadius.circular(
                        10,
                      ),
                    ),
                    child: const Icon(
                      Icons
                          .groups_2_rounded,
                      color:
                          primaryBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Enrolled Students',
                          style: TextStyle(
                            color: darkText,
                            fontSize: 16,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Students currently enrolled in this subject.',
                          style: TextStyle(
                            color: mutedText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration:
                        BoxDecoration(
                      color: softBlue,
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                    ),
                    child: Text(
                      '${_enrolledStudents.length}',
                      style:
                          const TextStyle(
                        color:
                            primaryBlue,
                        fontSize: 10,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip:
                        'Refresh students',
                    onPressed:
                        subjectId == null
                            ? null
                            : () {
                                _loadEnrolledStudents(
                                  subjectId,
                                );
                              },
                    style:
                        IconButton.styleFrom(
                      foregroundColor:
                          primaryBlue,
                      backgroundColor:
                          AdminColors.adminSurfaceMuted,
                      side:
                          const BorderSide(
                        color: border,
                      ),
                    ),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 19,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              if (_isLoadingEnrolledStudents)
                const Padding(
                  padding:
                      EdgeInsets.all(
                    28,
                  ),
                  child: Center(
                    child:
                        CircularProgressIndicator(
                      color:
                          primaryBlue,
                    ),
                  ),
                )
              else if (
                _enrolledStudents
                    .isEmpty
              )
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets
                          .symmetric(
                    vertical: 32,
                    horizontal: 18,
                  ),
                  decoration:
                      BoxDecoration(
                    color:
                        AdminColors.adminSurfaceMuted,
                    borderRadius:
                        BorderRadius.circular(
                      11,
                    ),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons
                            .person_search_outlined,
                        color:
                            AdminColors.adminTextMuted,
                        size: 30,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'No enrolled students',
                        style:
                            TextStyle(
                          color:
                              darkText,
                          fontSize: 13,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Students will appear here after enrollment or after accepting an invitation.',
                        textAlign:
                            TextAlign.center,
                        style:
                            TextStyle(
                          color:
                              mutedText,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ..._enrolledStudents.map(
                  (student) =>
                      _studentCard(
                    student,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _studentCard(
    Map<String, dynamic> student,
  ) {
    const primaryBlue =
        AdminColors.adminPrimary;
    const darkText =
        AdminColors.adminText;
    const mutedText =
        AdminColors.adminTextMuted;
    const border =
        AdminColors.adminBorder;

    final first =
        student['first_name']
                ?.toString() ??
            student[
                    'student_first_name']
                ?.toString() ??
            '';

    final last =
        student['last_name']
                ?.toString() ??
            student[
                    'student_last_name']
                ?.toString() ??
            '';

    final username =
        student['username']
                ?.toString() ??
            student[
                    'student_username']
                ?.toString() ??
            '';

    final email =
        student['email']
                ?.toString() ??
            student[
                    'student_email']
                ?.toString() ??
            '';

    final name =
        '$first $last'.trim().isNotEmpty
            ? '$first $last'.trim()
            : username;

    final initial =
        name.isEmpty
            ? '?'
            : name[0].toUpperCase();

    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 9,
      ),
      padding:
          const EdgeInsets.all(
        14,
      ),
      decoration: BoxDecoration(
        color: AdminColors.adminSurfaceMuted,
        borderRadius:
            BorderRadius.circular(
          10,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Row(
        children: [
          UserProfileAvatar(
  token: widget.token,
  userId: student['student_id'] ?? student['id'],
  refreshKey: student,
  size: 40,
  
  fallback: CircleAvatar(
            radius: 20,
            backgroundColor:
                AdminColors.adminPrimarySoft,
            child: Text(
              initial,
              style:
                  const TextStyle(
                color:
                    primaryBlue,
                fontWeight:
                    FontWeight.w800,
              ),
            ),
          ),
),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style:
                      const TextStyle(
                    color: darkText,
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w700,
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    email,
                    style:
                        const TextStyle(
                      color: mutedText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 9,
              vertical: 5,
            ),
            decoration:
                BoxDecoration(
              color: const Color(
                0xFFECFDF3,
              ),
              borderRadius:
                  BorderRadius.circular(
                20,
              ),
            ),
            child: const Text(
              'Enrolled',
              style: TextStyle(
                color: Color(
                  0xFF15803D,
                ),
                fontSize: 9,
                fontWeight:
                    FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // GENERATE CODE
  // =========================================================

  Future<void> _generateCode(int subjectId) async {
    setState(() {
      _isGeneratingCode = true;
    });

    try {
      final result = await InstructorService.generateCode(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      final newCode = result['invitation_code']?.toString();

      final expires =
          result['invitation_code_expires_at']?.toString() ??
          result['expires_at']?.toString();

      setState(() {
        for (int i = 0; i < _subjects.length; i++) {
          if (_toInt(_subjects[i]['id']) == subjectId) {
            _subjects[i] = {
              ..._subjects[i],

              'invitation_code': newCode,

              'invitation_code_expires_at': expires,

              'invitation_code_valid': true,

              'invitation_code_expired': false,
            };

            _selectedSubject = _subjects[i];

            break;
          }
        }

        _isGeneratingCode = false;
      });

      _showMessage('Invitation code generated.');
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isGeneratingCode = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // INVITE STUDENTS
  // =========================================================

  Future<void> _showInviteStudentsDialog(int subjectId) async {
    await _loadAvailableStudents(subjectId);

    if (!mounted) {
      return;
    }

    final selectedIds = <int>{};

    await showDialog(
      context: context,

      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Invite Students'),

              content: SizedBox(
                width: 550,
                height: 430,

                child: _isLoadingAvailableStudents
                    ? const Center(child: CircularProgressIndicator())
                    : _availableStudents.isEmpty
                    ? const Center(child: Text('No available students.'))
                    : ListView.builder(
                        itemCount: _availableStudents.length,

                        itemBuilder: (context, index) {
                          final student = _availableStudents[index];

                          final id = _toInt(student['id']);

                          if (id == null) {
                            return const SizedBox();
                          }

                          final first = student['first_name']?.toString() ?? '';

                          final last = student['last_name']?.toString() ?? '';

                          final username =
                              student['username']?.toString() ?? '';

                          final name = '$first $last'.trim().isNotEmpty
                              ? '$first $last'.trim()
                              : username;

                          return CheckboxListTile(
                            secondary: UserProfileAvatar(
                              token: widget.token,
                              userId: student['id'],
                              refreshKey: student,
                              size: 32,
                              fallback: const CircleAvatar(child: Icon(Icons.person_outline)),
                            ),
                            value: selectedIds.contains(id),

                            title: Text(name),

                            subtitle: Text(student['email']?.toString() ?? ''),

                            onChanged: (checked) {
                              setDialogState(() {
                                if (checked == true) {
                                  selectedIds.add(id);
                                } else {
                                  selectedIds.remove(id);
                                }
                              });
                            },
                          );
                        },
                      ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },

                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: selectedIds.isEmpty || _isSendingInvitations
                      ? null
                      : () async {
                          setDialogState(() {
                            _isSendingInvitations = true;
                          });

                          try {
                            await InstructorService.inviteStudents(
                              token: widget.token,

                              subjectId: subjectId,

                              studentIds: selectedIds.toList(),
                            );

                            if (!mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            setState(() {
                              _isSendingInvitations = false;
                            });

                            _showMessage('Invitation sent successfully.');
                          } catch (e) {
                            setDialogState(() {
                              _isSendingInvitations = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },

                  child: Text(
                    _isSendingInvitations ? 'Sending...' : 'Send Invitation',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // TESTS TAB
  // =========================================================

}
