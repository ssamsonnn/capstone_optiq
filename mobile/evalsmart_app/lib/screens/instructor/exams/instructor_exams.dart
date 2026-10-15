part of '../instructor_dashboard.dart';

extension _InstructorExamsActions on _InstructorDashboardState {
  Future<void> _loadTests(int subjectId) async {
    if (_isLoadingTests) {
      return;
    }

    setState(() {
      _isLoadingTests = true;
    });

    try {
      final tests = await InstructorService.getTests(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _tests = tests;
        _isLoadingTests = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingTests = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  Widget _buildTests(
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

    final subjectId =
        _toInt(subject['id']);

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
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
                Icons
                    .assignment_outlined,
                color:
                    primaryBlue,
                size: 21,
              ),
            ),
            const SizedBox(
              width: 12,
            ),
            const Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tests',
                    style: TextStyle(
                      color: darkText,
                      fontSize: 21,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                  SizedBox(
                    height: 4,
                  ),
                  Text(
                    'Create tests, manage questions, sections, Bloom targets, batches, and OMR papers.',
                    style: TextStyle(
                      color: mutedText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              width: 16,
            ),
            OutlinedButton.icon(
              onPressed:
                  subjectId == null
                      ? null
                      : () async {
                          _questionsByTest
                              .clear();
                          _sectionsByTest
                              .clear();
                          _schedulesByTest
                              .clear();
                          _bloomBlueprintByTest
                              .clear();

                          await _loadTests(
                            subjectId,
                          );
                        },
              icon: const Icon(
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
                backgroundColor:
                    AdminColors.adminSurface,
                side: const BorderSide(
                  color: border,
                ),
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 15,
                  vertical: 13,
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
            const SizedBox(
              width: 10,
            ),
            ElevatedButton.icon(
              onPressed: () {
                _showAddTestDialog(
                  subject,
                );
              },
              icon: const Icon(
                Icons.add_rounded,
                size: 18,
              ),
              label: const Text(
                'Add Test',
              ),
              style:
                  ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor:
                    primaryBlue,
                foregroundColor:
                    Colors.white,
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 17,
                  vertical: 13,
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

        const SizedBox(
          height: 20,
        ),

        if (_isLoadingTests)
          const Padding(
            padding:
                EdgeInsets.all(
              36,
            ),
            child: Center(
              child:
                  CircularProgressIndicator(
                color:
                    primaryBlue,
              ),
            ),
          )
        else if (_tests.isEmpty)
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 20,
              vertical: 38,
            ),
            decoration: BoxDecoration(
              color: AdminColors.adminSurface,
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              border: Border.all(
                color: border,
              ),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons
                      .assignment_outlined,
                  color:
                      AdminColors.adminTextMuted,
                  size: 34,
                ),
                SizedBox(
                  height: 9,
                ),
                Text(
                  'No tests yet',
                  style: TextStyle(
                    color: darkText,
                    fontSize: 14,
                    fontWeight:
                        FontWeight.w700,
                  ),
                ),
                SizedBox(
                  height: 4,
                ),
                Text(
                  'Click Add Test to create your first academic test.',
                  textAlign:
                      TextAlign.center,
                  style: TextStyle(
                    color: mutedText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          )
        else
          ..._tests.map(
            _testCard,
          ),
      ],
    );
  }


  // =========================================================
  // LOAD TEST QUESTIONS + SCHEDULES
  // =========================================================

  Future<void> _loadTestDetails(int testId, {bool force = false}) async {
    if (_loadingTestDetails.contains(testId)) return;

    if (!force &&
        _questionsByTest.containsKey(testId) &&
        _sectionsByTest.containsKey(testId) &&
        _schedulesByTest.containsKey(testId) &&
        _bloomBlueprintByTest.containsKey(testId)) {
      return;
    }

    setState(() {
      _loadingTestDetails.add(testId);
    });

    try {
      final results = await Future.wait<Object?>([
        InstructorService.getTestQuestions(
          token: widget.token,
          testId: testId,
        ),
        InstructorService.getAcademicTestSections(
          token: widget.token,
          testId: testId,
        ),
        InstructorService.getTestSchedules(
          token: widget.token,
          testId: testId,
        ),
        InstructorService.getBloomBlueprint(
          token: widget.token,
          testId: testId,
        ),
      ]);

      if (!mounted) return;

      setState(() {
        _questionsByTest[testId] = List<Map<String, dynamic>>.from(
          results[0] as List,
        );

        _sectionsByTest[testId] = List<dynamic>.from(
          results[1] as List,
        );

        _schedulesByTest[testId] = List<Map<String, dynamic>>.from(
          results[2] as List,
        );

        _bloomBlueprintByTest[testId] = Map<String, dynamic>.from(
          results[3] as Map,
        );

        _loadingTestDetails.remove(testId);
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingTestDetails.remove(testId);
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // TEST CARD / DROPDOWN
  // =========================================================

  Widget _testCard(Map<String, dynamic> test) {
    const primaryBlue = AdminColors.adminPrimary;
    const softBlue = AdminColors.adminPrimarySoft;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;
    const border = AdminColors.adminBorder;

    final testId = _toInt(test['id']);
    final examMode =
        test['exam_mode']?.toString().trim().toUpperCase() ?? 'REGULAR';
    final title = test['title']?.toString() ?? 'Untitled Test';
    final description = test['description']?.toString() ?? '';
    final score = test['qualifying_score']?.toString() ?? '0';
    final questionCount = test['question_count']?.toString() ?? '0';
    final scheduleCount = test['schedule_count']?.toString() ?? '0';
    final startDate = test['start_date']?.toString();
    final endDate = test['end_date']?.toString();

    if (testId == null) {
      return const SizedBox();
    }

    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 16,
      ),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      clipBehavior:
          Clip.antiAlias,
      child: ExpansionTile(
        onExpansionChanged:
            (expanded) {
          if (expanded) {
            _loadTestDetails(
              testId,
            );
          }
        },
        tilePadding:
            const EdgeInsets.fromLTRB(
          18,
          12,
          12,
          12,
        ),
        childrenPadding:
            const EdgeInsets.fromLTRB(
          18,
          0,
          18,
          18,
        ),
        shape:
            const Border(),
        collapsedShape:
            const Border(),
        iconColor:
            primaryBlue,
        collapsedIconColor:
            mutedText,
        leading: Container(
          width: 48,
          height: 48,
          decoration:
              BoxDecoration(
            color: softBlue,
            borderRadius:
                BorderRadius.circular(
              11,
            ),
          ),
          child: const Icon(
            Icons
                .assignment_rounded,
            color:
                primaryBlue,
            size: 22,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: darkText,
            fontSize: 16,
            fontWeight:
                FontWeight.w800,
          ),
        ),
        subtitle: Padding(
          padding:
              const EdgeInsets.only(
            top: 5,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              if (description.isNotEmpty) ...[
                Text(
                  description,
                  maxLines: 2,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      const TextStyle(
                    color:
                        mutedText,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(
                  height: 9,
                ),
              ],
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _miniInfo(
                    examMode == 'BOARD_PRACTICE'
                        ? Icons.workspace_premium_outlined
                        : Icons.school_outlined,
                    examMode == 'BOARD_PRACTICE'
                        ? 'Board Exam Practice'
                        : 'Regular Exam',
                  ),
                  _miniInfo(
                    Icons
                        .check_circle_outline_rounded,
                    'Score: $score',
                  ),
                  _miniInfo(
                    Icons
                        .quiz_outlined,
                    '$questionCount Questions',
                  ),
                  _miniInfo(
                    Icons
                        .event_note_outlined,
                    '$scheduleCount Batches',
                  ),
                  if (startDate != null)
                    _miniInfo(
                      Icons
                          .calendar_today_outlined,
                      'Start: ${_formatDateOnly(startDate)}',
                    ),
                  if (endDate != null)
                    _miniInfo(
                      Icons
                          .event_outlined,
                      'End: ${_formatDateOnly(endDate)}',
                    ),
                ],
              ),
            ],
          ),
        ),
        trailing:
            PopupMenuButton<String>(
          tooltip:
              'Test Actions',
          color:
              AdminColors.adminSurface,
          onSelected:
              (value) {
            if (value ==
                'edit') {
              _showEditTestDialog(
                test,
              );
            } else if (
              value ==
                  'replace'
            ) {
              _replaceQuestionnaire(
                testId,
              );
            } else if (
              value ==
                  'delete'
            ) {
              _deleteTest(
                testId,
                title,
              );
            }
          },
          itemBuilder:
              (context) =>
                  const [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(
                    Icons
                        .edit_outlined,
                    size: 18,
                    color:
                        darkText,
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Edit Test',
                  ),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'replace',
              child: Row(
                children: [
                  Icon(
                    Icons
                        .upload_file_outlined,
                    size: 18,
                    color:
                        darkText,
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Replace Questionnaire',
                  ),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(
                    Icons
                        .delete_outline,
                    size: 18,
                    color:
                        Color(
                      0xFFDC2626,
                    ),
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Delete Test',
                    style:
                        TextStyle(
                      color:
                          Color(
                        0xFFDC2626,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        children: [
          const Divider(
            height: 1,
            color: border,
          ),

          const SizedBox(
            height: 16,
          ),

          if (
            _loadingTestDetails
                .contains(
              testId,
            )
          )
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
          else ...[
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.all(
                14,
              ),
              decoration:
                  BoxDecoration(
                color:
                    AdminColors.adminSurfaceMuted,
                borderRadius:
                    BorderRadius.circular(
                  10,
                ),
                border: Border.all(
                  color:
                      AdminColors.adminBorder,
                ),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      _showGenerateStudentPapersDialog(
                        testId,
                        printDirectly: false,
                      );
                    },
                    icon:
                        const Icon(
                      Icons
                          .picture_as_pdf_outlined,
                      size: 18,
                    ),
                    label:
                        const Text(
                      'Generate Student Papers',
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
                  OutlinedButton.icon(
                    onPressed: () {
                      _showGenerateStudentPapersDialog(
                        testId,
                        printDirectly: true,
                      );
                    },
                    icon:
                        const Icon(
                      Icons
                          .print_outlined,
                      size: 18,
                    ),
                    label:
                        const Text(
                      'Print Directly',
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
                          const EdgeInsets.symmetric(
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
                ],
              ),
            ),

            const SizedBox(
              height: 18,
            ),

            _buildExpandedSections(
              test,
            ),

            const SizedBox(height: 22),

            _buildBloomTracker(
              test,
            ),

            const SizedBox(
              height: 18,
            ),

            _buildExpandedQuestions(
              test,
            ),

            const SizedBox(
              height: 18,
            ),

            _buildExpandedSchedules(
              test,
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniInfo(
    IconData icon,
    String text,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AdminColors.adminSurfaceMuted,
        borderRadius:
            BorderRadius.circular(
          20,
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
            size: 13,
            color: AdminColors.adminTextMuted,
          ),
          const SizedBox(
            width: 5,
          ),
          Text(
            text,
            style: const TextStyle(
              color: AdminColors.adminTextMuted,
              fontSize: 9,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }


  Future<void> _showAddTestDialog(Map<String, dynamic> subject) async {
    final subjectId = _toInt(subject['id']);

    if (subjectId == null) {
      _showMessage('Invalid subject.', isError: true);
      return;
    }

    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final scoreController = TextEditingController(text: '50');

    DateTime? startDate;
    DateTime? endDate;
    String examMode = 'REGULAR';
    PlatformFile? questionsFile;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create Test'),
              content: SizedBox(
                width: 540,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Title'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: examMode,
                        decoration: const InputDecoration(
                          labelText: 'Exam Type',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'REGULAR',
                            child: Text('Regular Exam'),
                          ),
                          DropdownMenuItem(
                            value: 'BOARD_PRACTICE',
                            child: Text('Board Exam Practice'),
                          ),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    examMode = value;
                                  });
                                }
                              },
                      ),
                      if (examMode == 'BOARD_PRACTICE') ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryStart.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            "Board Exam Practice enables Question Bank reuse and Bloom's Taxonomy blueprint tracking.",
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: scoreController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qualifying Score',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            startDate ?? DateTime.now(),
                                        firstDate: DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          startDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                startDate == null
                                    ? 'Start Date'
                                    : _formatPickerDate(startDate!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            endDate ??
                                            startDate ??
                                            DateTime.now(),
                                        firstDate: startDate ?? DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          endDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                endDate == null
                                    ? 'End Date'
                                    : _formatPickerDate(endDate!),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: saving
                              ? null
                              : () async {
                                  final result = await FilePicker.platform
                                      .pickFiles(
                                        type: FileType.custom,
                                        allowedExtensions: const ['txt'],
                                        withData: true,
                                      );

                                  if (result != null &&
                                      result.files.isNotEmpty) {
                                    setDialogState(() {
                                      questionsFile = result.files.first;
                                    });
                                  }
                                },
                          icon: const Icon(Icons.upload_file_outlined),
                          label: Text(
                            questionsFile == null
                                ? 'Attach Questions File (.txt)'
                                : questionsFile!.name,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          final description = descriptionController.text.trim();
                          final score = int.tryParse(
                            scoreController.text.trim(),
                          );

                          if (title.isEmpty) {
                            _showMessage(
                              'Please enter a test title.',
                              isError: true,
                            );
                            return;
                          }

                          if (score == null || score < 0) {
                            _showMessage(
                              'Please enter a valid qualifying score.',
                              isError: true,
                            );
                            return;
                          }

                          if (startDate != null &&
                              endDate != null &&
                              endDate!.isBefore(startDate!)) {
                            _showMessage(
                              'End date cannot be earlier than start date.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final test = await InstructorService.createTest(
                              token: widget.token,
                              subjectId: subjectId,
                              title: title,
                              description: description,
                              qualifyingScore: score,
                              examMode: examMode,
                              startDate: startDate,
                              endDate: endDate,
                            );

                            final testId = _toInt(test['id']);

                            if (testId != null && questionsFile != null) {
                              final bytes = questionsFile!.bytes;

                              if (bytes == null) {
                                throw Exception(
                                  'Unable to read the selected questions file.',
                                );
                              }

                              await InstructorService.uploadTestQuestions(
                                token: widget.token,
                                testId: testId,
                                bytes: bytes,
                                filename: questionsFile!.name,
                              );
                            }

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage(
                              questionsFile == null
                                  ? 'Test created successfully.'
                                  : 'Test and questionnaire created successfully.',
                            );

                            await _loadTests(subjectId);
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
    scoreController.dispose();
  }

  // =========================================================
  // EDIT TEST + OPTIONAL REPLACE QUESTIONNAIRE
  // =========================================================

  Future<void> _showEditTestDialog(Map<String, dynamic> test) async {
    final testId = _toInt(test['id']);

    if (testId == null) return;

    final titleController = TextEditingController(
      text: test['title']?.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: test['description']?.toString() ?? '',
    );
    final scoreController = TextEditingController(
      text: test['qualifying_score']?.toString() ?? '50',
    );

    DateTime? startDate = _tryParseDate(test['start_date']);
    DateTime? endDate = _tryParseDate(test['end_date']);
    String examMode = test['exam_mode']?.toString() ?? 'REGULAR';
    PlatformFile? replacementFile;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Test'),
              content: SizedBox(
                width: 540,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Title'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: examMode,
                        decoration: const InputDecoration(
                          labelText: 'Exam Type',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'REGULAR',
                            child: Text('Regular Exam'),
                          ),
                          DropdownMenuItem(
                            value: 'BOARD_PRACTICE',
                            child: Text('Board Exam Practice'),
                          ),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    examMode = value;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: scoreController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qualifying Score',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            startDate ?? DateTime.now(),
                                        firstDate: DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          startDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                startDate == null
                                    ? 'Start Date'
                                    : _formatPickerDate(startDate!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            endDate ??
                                            startDate ??
                                            DateTime.now(),
                                        firstDate: startDate ?? DateTime(2025),
                                        lastDate: DateTime(2035),
                                      );

                                      if (picked != null) {
                                        setDialogState(() {
                                          endDate = picked;
                                        });
                                      }
                                    },
                              child: Text(
                                endDate == null
                                    ? 'End Date'
                                    : _formatPickerDate(endDate!),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: saving
                              ? null
                              : () async {
                                  final result = await FilePicker.platform
                                      .pickFiles(
                                        type: FileType.custom,
                                        allowedExtensions: const ['txt'],
                                        withData: true,
                                      );

                                  if (result != null &&
                                      result.files.isNotEmpty) {
                                    setDialogState(() {
                                      replacementFile = result.files.first;
                                    });
                                  }
                                },
                          icon: const Icon(Icons.upload_file_outlined),
                          label: Text(
                            replacementFile == null
                                ? 'Replace Questions File (.txt)'
                                : replacementFile!.name,
                          ),
                        ),
                      ),
                      if (replacementFile != null) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'The new file will replace all existing questions in this test.',
                          style: TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          final description = descriptionController.text.trim();
                          final score = int.tryParse(
                            scoreController.text.trim(),
                          );

                          if (title.isEmpty || score == null || score < 0) {
                            _showMessage(
                              'Please complete the test details correctly.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.updateTest(
                              token: widget.token,
                              testId: testId,
                              title: title,
                              description: description,
                              qualifyingScore: score,
                              examMode: examMode,
                              startDate: startDate,
                              endDate: endDate,
                            );

                            if (replacementFile != null) {
                              final bytes = replacementFile!.bytes;

                              if (bytes == null) {
                                throw Exception(
                                  'Unable to read the selected questions file.',
                                );
                              }

                              await InstructorService.uploadTestQuestions(
                                token: widget.token,
                                testId: testId,
                                bytes: bytes,
                                filename: replacementFile!.name,
                              );
                            }

                            final subjectId = _toInt(_selectedSubject?['id']);

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage('Test updated successfully.');

                            if (subjectId != null) {
                              await _loadTests(subjectId);
                            }

                            await _loadTestDetails(testId, force: true);
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },
                  child: saving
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

    titleController.dispose();
    descriptionController.dispose();
    scoreController.dispose();
  }

  // =========================================================
  // REPLACE QUESTIONNAIRE ONLY
  // =========================================================

  Future<void> _replaceQuestionnaire(int testId) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;

    if (file.bytes == null) {
      _showMessage('Unable to read selected file.', isError: true);
      return;
    }

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Smart Import Questionnaire?'),
          content: const Text(
            'EvalSmart will automatically detect common question, choice, answer-key, and optional SECTION/PART formats. No exact TXT template is required. A valid upload will replace the existing questions for this test.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Replace'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final importedQuestions = await InstructorService.uploadTestQuestions(
        token: widget.token,
        testId: testId,
        bytes: file.bytes!,
        filename: file.name,
      );

      if (!mounted) return;

      _showMessage(
        '${importedQuestions.length} question${importedQuestions.length == 1 ? '' : 's'} detected and imported successfully.',
      );

      await _loadTestDetails(testId, force: true);

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // ADD QUESTION
  // =========================================================

  Future<void> _showGenerateStudentPapersDialog(
    int testId, {
    required bool printDirectly,
  }) async {
    final subjectId = _toInt(_selectedSubject?['id']);

    if (subjectId == null) {
      _showMessage(
        'Open a subject first before generating papers.',
        isError: true,
      );
      return;
    }

    List<Map<String, dynamic>> students;

    try {
      students = await InstructorService.getEnrolledStudents(
        token: widget.token,
        subjectId: subjectId,
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage(_cleanError(e), isError: true);
      return;
    }

    if (!mounted) return;

    if (students.isEmpty) {
      _showMessage(
        'No students are enrolled in this subject yet.',
        isError: true,
      );
      return;
    }

    int? studentIdOf(Map<String, dynamic> student) {
      return _toInt(student['id'] ?? student['student_id']);
    }

    String studentNameOf(Map<String, dynamic> student) {
      final first =
          student['first_name']?.toString().trim() ??
          student['student_first_name']?.toString().trim() ??
          '';
      final last =
          student['last_name']?.toString().trim() ??
          student['student_last_name']?.toString().trim() ??
          '';
      final username =
          student['username']?.toString().trim() ??
          student['student_username']?.toString().trim() ??
          '';
      final fullName = '$first $last'.trim();
      return fullName.isNotEmpty ? fullName : username;
    }

    String studentNumberOf(Map<String, dynamic> student) {
      return student['student_number']?.toString().trim() ??
          student['username']?.toString().trim() ??
          student['student_username']?.toString().trim() ??
          '';
    }

    final availableIds = students
        .map(studentIdOf)
        .whereType<int>()
        .toSet();
    final selectedIds = <int>{...availableIds};
    bool generating = false;

    final shouldGenerate = await showDialog<bool>(
      context: context,
      barrierDismissible: !generating,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final allSelected =
                selectedIds.length == availableIds.length &&
                availableIds.isNotEmpty;

            return AlertDialog(
              backgroundColor: AdminColors.adminSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
              contentPadding: const EdgeInsets.fromLTRB(22, 14, 22, 8),
              actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              title: const Row(
                children: [
                  Icon(
                    Icons.picture_as_pdf_outlined,
                    color: AdminColors.adminPrimary,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Generate Student Papers',
                      style: TextStyle(
                        color: AdminColors.adminText,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 520,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Only students currently enrolled in this subject can be printed. Each selected student receives a personalized paper with their name, student number, and QR code.',
                      style: TextStyle(
                        color: AdminColors.adminTextMuted,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: AdminColors.adminSurfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AdminColors.adminBorder,
                        ),
                      ),
                      child: CheckboxListTile(
                        value: allSelected,
                        activeColor: AdminColors.adminPrimary,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          'Select all enrolled students (${availableIds.length})',
                          style: const TextStyle(
                            color: AdminColors.adminText,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        onChanged: generating
                            ? null
                            : (value) {
                                setDialogState(() {
                                  if (value == true) {
                                    selectedIds
                                      ..clear()
                                      ..addAll(availableIds);
                                  } else {
                                    selectedIds.clear();
                                  }
                                });
                              },
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 330),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: students.length,
                        separatorBuilder: (_, __) => const Divider(
                          height: 1,
                          color: AdminColors.adminBorder,
                        ),
                        itemBuilder: (context, index) {
                          final student = students[index];
                          final id = studentIdOf(student);
                          final name = studentNameOf(student);
                          final studentNo = studentNumberOf(student);
                          final checked = id != null && selectedIds.contains(id);

                          return CheckboxListTile(
                            value: checked,
                            activeColor: AdminColors.adminPrimary,
                            controlAffinity: ListTileControlAffinity.leading,
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            title: Text(
                              name.isEmpty ? 'Student' : name,
                              style: const TextStyle(
                                color: AdminColors.adminText,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: studentNo.isEmpty
                                ? null
                                : Text(
                                    studentNo,
                                    style: const TextStyle(
                                      color: AdminColors.adminTextMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                            onChanged: generating || id == null
                                ? null
                                : (value) {
                                    setDialogState(() {
                                      if (value == true) {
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
                    const SizedBox(height: 10),
                    Text(
                      '${selectedIds.length} student${selectedIds.length == 1 ? '' : 's'} selected',
                      style: const TextStyle(
                        color: AdminColors.adminTextMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: generating
                      ? null
                      : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: generating || selectedIds.isEmpty
                      ? null
                      : () {
                          Navigator.of(dialogContext).pop(true);
                        },
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AdminColors.adminPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  icon: Icon(
                    printDirectly
                        ? Icons.print_outlined
                        : Icons.picture_as_pdf_outlined,
                    size: 18,
                  ),
                  label: Text(
                    printDirectly ? 'Print Selected' : 'Generate Selected',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (shouldGenerate != true || selectedIds.isEmpty) {
      return;
    }

    if (printDirectly) {
      await _printTestPaper(testId, selectedIds.toList());
    } else {
      await _generateTestPaper(testId, selectedIds.toList());
    }
  }

  Future<void> _generateTestPaper(
    int testId,
    List<int> studentIds,
  ) async {
    try {
      final pdfBytes = await InstructorService.generateTestPaper(
        token: widget.token,
        testId: testId,
        studentIds: studentIds,
      );

      if (!mounted) return;

      downloadPdf(
        pdfBytes,
        'academic_test_${testId}_personalized_papers.pdf',
      );

      _showMessage(
        'Generated ${studentIds.length} personalized student paper${studentIds.length == 1 ? '' : 's'}.',
      );
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _printTestPaper(
    int testId,
    List<int> studentIds,
  ) async {
    try {
      final pdfBytes = await InstructorService.generateTestPaper(
        token: widget.token,
        testId: testId,
        studentIds: studentIds,
      );

      if (!mounted) {
        return;
      }

      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name: 'academic_test_${testId}_personalized_papers.pdf',
      );
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // DELETE TEST
  // =========================================================

  Future<void> _deleteTest(int testId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Test'),
          content: Text(
            'Delete "$title"? All questions, batches, and assignments under this test will also be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await InstructorService.deleteTest(token: widget.token, testId: testId);

      if (!mounted) return;

      _questionsByTest.remove(testId);
      _schedulesByTest.remove(testId);

      _showMessage('Test deleted.');

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // TEST HELPERS
  // =========================================================

}
