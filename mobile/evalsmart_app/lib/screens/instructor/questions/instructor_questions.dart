part of '../instructor_dashboard.dart';

extension _InstructorQuestionsActions on _InstructorDashboardState {
  Widget _buildExpandedQuestions(
    Map<String, dynamic> test,
  ) {
    final testId =
        _toInt(test['id']);

    if (testId == null) {
      return const SizedBox();
    }

    final questions = _questionsByTest[testId] ?? <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Questions',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _replaceQuestionnaire(testId),
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: const Text('Smart Import .txt'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _showAddFromQuestionBankDialog(test),
              icon: const Icon(Icons.inventory_2_outlined, size: 18),
              label: const Text('Question Bank'),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _showAddQuestionDialog(testId),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Question'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (questions.isEmpty)
          _emptyState(
            icon: Icons.quiz_outlined,
            title: 'No questions',
            subtitle: 'Upload a .txt questionnaire or add a question manually.',
          )
        else
          ...questions.map(
            (question) => _academicQuestionCard(testId, question),
          ),
      ],
    );
  }

  Widget _academicQuestionCard(
    int testId,
    Map<String, dynamic> question,
  ) {
    const primaryMaroon =
        Color(0xFF7A0019);
    const softMaroon =
        Color(0xFFF8E8EC);
    const darkText =
        Color(0xFF1F2937);
    const mutedText =
        Color(0xFF667085);
    const border =
        Color(0xFFE5E7EB);
    const success =
        Color(0xFF15803D);
    const successSoft =
        Color(0xFFECFDF3);

    final questionId =
        _toInt(question['id']);

    final order =
        question['order']
                ?.toString() ??
            '';

    final text =
        question[
                    'question_text']
                ?.toString() ??
            '';

    final answer =
        question[
                    'correct_answer']
                ?.toString()
                .trim()
                .toUpperCase() ??
            '';

    final bloomLevel =
        question['bloom_level']
                ?.toString()
                .trim()
                .toUpperCase() ??
            'REMEMBER';

    final confidence =
        _toInt(
      question[
          'bloom_confidence'],
    );

    final questionSectionId = _toInt(question['section']);
    String sectionTitle = '';
    if (questionSectionId != null) {
      for (final section in _sectionsByTest[testId] ?? const <dynamic>[]) {
        if (_toInt(section['id']) == questionSectionId) {
          sectionTitle = section['title']?.toString().trim() ?? '';
          break;
        }
      }
    }

    final choices = [
      (
        'A',
        question['choice_a']
                ?.toString() ??
            '',
      ),
      (
        'B',
        question['choice_b']
                ?.toString() ??
            '',
      ),
      (
        'C',
        question['choice_c']
                ?.toString() ??
            '',
      ),
      (
        'D',
        question['choice_d']
                ?.toString() ??
            '',
      ),
    ];

    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 10,
      ),
      padding: const EdgeInsets.all(
        15,
      ),
      decoration: BoxDecoration(
        color: const Color(
          0xFFFAFAFB,
        ),
        borderRadius:
            BorderRadius.circular(
          10,
        ),
        border: Border.all(
          color: const Color(
            0xFFEAECF0,
          ),
        ),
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
                width: 30,
                height: 30,
                alignment:
                    Alignment.center,
                decoration:
                    BoxDecoration(
                  color: softMaroon,
                  borderRadius:
                      BorderRadius.circular(
                    8,
                  ),
                ),
                child: Text(
                  order.isEmpty
                      ? '?'
                      : order,
                  style:
                      const TextStyle(
                    color:
                        primaryMaroon,
                    fontSize: 10,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(
                width: 10,
              ),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.only(
                    top: 5,
                  ),
                  child: Text(
                    text,
                    style:
                        const TextStyle(
                      color: darkText,
                      fontSize: 12,
                      height: 1.4,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (questionId !=
                  null) ...[
                const SizedBox(
                  width: 8,
                ),
                IconButton(
                  tooltip:
                      'Edit Question',
                  onPressed: () {
                    _showEditQuestionDialog(
                      testId,
                      question,
                    );
                  },
                  style:
                      IconButton.styleFrom(
                    foregroundColor:
                        primaryMaroon,
                    backgroundColor:
                        Colors.white,
                    side:
                        const BorderSide(
                      color: border,
                    ),
                  ),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 17,
                  ),
                ),
                const SizedBox(
                  width: 6,
                ),
                IconButton(
                  tooltip:
                      'Delete Question',
                  onPressed: () {
                    _deleteQuestion(
                      testId,
                      questionId,
                    );
                  },
                  style:
                      IconButton.styleFrom(
                    foregroundColor:
                        const Color(
                      0xFFDC2626,
                    ),
                    backgroundColor:
                        const Color(
                      0xFFFEF2F2,
                    ),
                    side:
                        const BorderSide(
                      color: Color(
                        0xFFFECACA,
                      ),
                    ),
                  ),
                  icon: const Icon(
                    Icons
                        .delete_outline,
                    size: 17,
                  ),
                ),
              ],
            ],
          ),

          if (sectionTitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: softMaroon,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Section: $sectionTitle',
                style: const TextStyle(
                  color: primaryMaroon,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],

          const SizedBox(
            height: 14,
          ),

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final useTwoColumns =
                  constraints.maxWidth >=
                  760;

              final itemWidth =
                  useTwoColumns
                      ? (constraints
                                  .maxWidth -
                              10) /
                          2
                      : constraints
                          .maxWidth;

              return Wrap(
                spacing: 10,
                runSpacing: 8,
                children: choices.map(
                  (choice) {
                    final isCorrect =
                        choice.$1 ==
                        answer;

                    return SizedBox(
                      width:
                          itemWidth,
                      child:
                          Container(
                        padding:
                            const EdgeInsets
                                .all(
                          10,
                        ),
                        decoration:
                            BoxDecoration(
                          color:
                              isCorrect
                                  ? successSoft
                                  : Colors
                                      .white,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            9,
                          ),
                          border:
                              Border.all(
                            color:
                                isCorrect
                                    ? const Color(
                                        0xFFBBE4C9,
                                      )
                                    : border,
                          ),
                        ),
                        child:
                            Row(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Container(
                              width:
                                  24,
                              height:
                                  24,
                              alignment:
                                  Alignment
                                      .center,
                              decoration:
                                  BoxDecoration(
                                color:
                                    isCorrect
                                        ? success
                                        : softMaroon,
                                shape:
                                    BoxShape
                                        .circle,
                              ),
                              child:
                                  Text(
                                choice.$1,
                                style:
                                    TextStyle(
                                  color:
                                      isCorrect
                                          ? Colors.white
                                          : primaryMaroon,
                                  fontSize:
                                      9,
                                  fontWeight:
                                      FontWeight
                                          .w800,
                                ),
                              ),
                            ),
                            const SizedBox(
                              width:
                                  8,
                            ),
                            Expanded(
                              child:
                                  Text(
                                choice.$2,
                                style:
                                    const TextStyle(
                                  color:
                                      darkText,
                                  fontSize:
                                      10,
                                  height:
                                      1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ).toList(),
              );
            },
          ),

          const SizedBox(
            height: 13,
          ),

          Wrap(
            spacing: 8,
            runSpacing: 7,
            children: [
              Container(
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration:
                    BoxDecoration(
                  color:
                      successSoft,
                  borderRadius:
                      BorderRadius.circular(
                    20,
                  ),
                ),
                child: Row(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons
                          .check_circle_rounded,
                      color:
                          success,
                      size: 14,
                    ),
                    const SizedBox(
                      width: 5,
                    ),
                    Text(
                      'Correct: $answer',
                      style:
                          const TextStyle(
                        color:
                            success,
                        fontSize: 9,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration:
                    BoxDecoration(
                  color:
                      softMaroon,
                  borderRadius:
                      BorderRadius.circular(
                    20,
                  ),
                ),
                child: Row(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons
                          .account_tree_outlined,
                      color:
                          primaryMaroon,
                      size: 14,
                    ),
                    const SizedBox(
                      width: 5,
                    ),
                    Text(
                      '${_formatBloomLevel(bloomLevel)}${confidence != null ? ' • $confidence%' : ''}',
                      style:
                          const TextStyle(
                        color:
                            primaryMaroon,
                        fontSize: 9,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  // =========================================================
  // EXPANDED SCHEDULES / BATCHES
  // =========================================================

  Future<void> _showAddQuestionDialog(int testId) async {
    await _showQuestionEditorDialog(testId: testId, title: 'Add Question');
  }

  // =========================================================
  // EDIT QUESTION
  // =========================================================

  Future<void> _showEditQuestionDialog(
    int testId,
    Map<String, dynamic> question,
  ) async {
    await _showQuestionEditorDialog(
      testId: testId,
      title: 'Edit Question',
      question: question,
    );
  }

  Future<void> _showQuestionEditorDialog({
    required int testId,
    required String title,
    Map<String, dynamic>? question,
  }) async {
    final questionController = TextEditingController(
      text: question?['question_text']?.toString() ?? '',
    );
    final aController = TextEditingController(
      text: question?['choice_a']?.toString() ?? '',
    );
    final bController = TextEditingController(
      text: question?['choice_b']?.toString() ?? '',
    );
    final cController = TextEditingController(
      text: question?['choice_c']?.toString() ?? '',
    );
    final dController = TextEditingController(
      text: question?['choice_d']?.toString() ?? '',
    );

    String answer = question?['correct_answer']?.toString() ?? 'A';
    final sections = List<dynamic>.from(
      _sectionsByTest[testId] ?? const <dynamic>[],
    );
    int? selectedSectionId = _toInt(question?['section']);
    if (selectedSectionId != null &&
        !sections.any((section) => _toInt(section['id']) == selectedSectionId)) {
      selectedSectionId = null;
    }
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isMobile = MediaQuery.sizeOf(context).width < 700;

            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(
                horizontal: isMobile ? 16 : 40,
                vertical: isMobile ? 20 : 24,
              ),
              title: Text(title),
              content: SizedBox(
                width: isMobile
                    ? MediaQuery.sizeOf(context).width - 64
                    : 560,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: questionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Question',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: aController,
                        decoration: const InputDecoration(
                          labelText: 'Choice A',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: bController,
                        decoration: const InputDecoration(
                          labelText: 'Choice B',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: cController,
                        decoration: const InputDecoration(
                          labelText: 'Choice C',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: dController,
                        decoration: const InputDecoration(
                          labelText: 'Choice D',
                        ),
                      ),
                      const SizedBox(height: 15),
                      DropdownButtonFormField<String>(
                        value: answer,
                        decoration: const InputDecoration(
                          labelText: 'Correct Answer',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'A', child: Text('A')),
                          DropdownMenuItem(value: 'B', child: Text('B')),
                          DropdownMenuItem(value: 'C', child: Text('C')),
                          DropdownMenuItem(value: 'D', child: Text('D')),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    answer = value;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 15),
                      DropdownButtonFormField<int?>(
                        value: selectedSectionId,
                        decoration: const InputDecoration(
                          labelText: 'Section',
                          helperText: 'Optional. You can assign or change this later.',
                        ),
                        items: <DropdownMenuItem<int?>>[
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('No section / assign later'),
                          ),
                          ...sections.map((section) {
                            final sectionId = _toInt(section['id']);
                            final title =
                                section['title']?.toString().trim().isNotEmpty == true
                                    ? section['title'].toString().trim()
                                    : 'Untitled Section';
                            final order = _toInt(section['order']);
                            return DropdownMenuItem<int?>(
                              value: sectionId,
                              child: Text(
                                order == null ? title : '$order. $title',
                              ),
                            );
                          }),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedSectionId = value;
                                });
                              },
                      ),
                      const SizedBox(height: 15),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFE3E7EF),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.auto_awesome_outlined,
                              size: 20,
                              color: AppColors.primaryStart,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Automatic Bloom's Taxonomy",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    question == null
                                        ? 'EvalSmart will automatically classify this question after saving.'
                                        : 'EvalSmart will automatically reclassify this question when the question text is changed and saved.',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textGray,
                                      height: 1.35,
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
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final questionText = questionController.text.trim();
                          final choiceA = aController.text.trim();
                          final choiceB = bController.text.trim();
                          final choiceC = cController.text.trim();
                          final choiceD = dController.text.trim();

                          if (questionText.isEmpty ||
                              choiceA.isEmpty ||
                              choiceB.isEmpty ||
                              choiceC.isEmpty ||
                              choiceD.isEmpty) {
                            _showMessage(
                              'Complete all question fields.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final questionId = _toInt(question?['id']);
                            late final Map<String, dynamic> savedQuestion;

                            if (questionId == null) {
                              savedQuestion = await InstructorService.createQuestion(
                                token: widget.token,
                                testId: testId,
                                questionText: questionText,
                                choiceA: choiceA,
                                choiceB: choiceB,
                                choiceC: choiceC,
                                choiceD: choiceD,
                                correctAnswer: answer,
                                sectionId: selectedSectionId,
                              );
                            } else {
                              savedQuestion = await InstructorService.updateQuestion(
                                token: widget.token,
                                questionId: questionId,
                                questionText: questionText,
                                choiceA: choiceA,
                                choiceB: choiceB,
                                choiceC: choiceC,
                                choiceD: choiceD,
                                correctAnswer: answer,
                                sectionId: selectedSectionId,
                                order: _toInt(question?['order']),
                              );
                            }

                            if (!mounted || !dialogContext.mounted) return;

                            // Refresh while the dialog is still mounted. This avoids
                            // calling the dialog's StateSetter after Navigator.pop().
                            await _loadTestDetails(testId, force: true);

                            if (!mounted || !dialogContext.mounted) return;

                            final subjectId = _toInt(_selectedSubject?['id']);
                            if (subjectId != null) {
                              await _loadTests(subjectId);
                            }

                            if (!mounted || !dialogContext.mounted) return;

                            final detectedLevel =
                                savedQuestion['bloom_level']?.toString().trim();
                            final detectedConfidence =
                                _toInt(savedQuestion['bloom_confidence']);

                            Navigator.of(dialogContext).pop();

                            if (!mounted) return;

                            final detectedMessage =
                                detectedLevel != null && detectedLevel.isNotEmpty
                                    ? ' Detected: ${_formatBloomLevel(detectedLevel)}${detectedConfidence != null ? ' ($detectedConfidence%)' : ''}.'
                                    : '';

                            _showMessage(
                              questionId == null
                                  ? 'Question added successfully.$detectedMessage'
                                  : 'Question updated successfully.$detectedMessage',
                            );
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                saving = false;
                              });
                            }

                            if (mounted) {
                              _showMessage(_cleanError(e), isError: true);
                            }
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
                      : Text(
                          question == null ? 'Add Question' : 'Save Changes',
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    questionController.dispose();
    aController.dispose();
    bController.dispose();
    cController.dispose();
    dController.dispose();
  }

  Future<void> _loadTestSections(int testId) async {
    try {
      final sections = await InstructorService.getAcademicTestSections(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) return;

      setState(() {
        _sectionsByTest[testId] = sections;
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // DELETE QUESTION
  // =========================================================

  Future<void> _deleteQuestion(int testId, int questionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Question'),
          content: const Text('Are you sure you want to delete this question?'),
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
      await InstructorService.deleteQuestion(
        token: widget.token,
        questionId: questionId,
      );

      if (!mounted) return;

      _showMessage('Question deleted.');
      await _loadTestDetails(testId, force: true);

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _showAddFromQuestionBankDialog(
    Map<String, dynamic> test,
  ) async {
    final testId = _toInt(test['id']);
    final subjectId = _toInt(test['subject']) ?? _toInt(_selectedSubject?['id']);

    if (testId == null || subjectId == null) {
      _showMessage('Invalid test or subject.', isError: true);
      return;
    }

    List<Map<String, dynamic>> bankItems;

    try {
      bankItems = await InstructorService.getQuestionBank(
        token: widget.token,
        subjectId: subjectId,
      );
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
      return;
    }

    final mode = test['exam_mode']?.toString() ?? 'REGULAR';
    final allowedUsage = mode == 'BOARD_PRACTICE'
        ? {'BOARD_PRACTICE', 'BOTH'}
        : {'REGULAR', 'BOTH'};

    final existingBankIds = (_questionsByTest[testId] ?? [])
        .map((question) => _toInt(question['source_bank_item']))
        .whereType<int>()
        .toSet();

    final compatibleItems = bankItems.where((item) {
      final usage = item['usage_type']?.toString() ?? 'BOTH';
      final itemId = _toInt(item['id']);
      return allowedUsage.contains(usage) &&
          item['is_active'] != false &&
          itemId != null &&
          !existingBankIds.contains(itemId);
    }).toList();

    final sections = ((_sectionsByTest[testId] ?? const <dynamic>[]) as List)
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();

    if (!mounted) return;

    final selectedIds = <int>{};
    String selectedSectionValue = '';
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                mode == 'BOARD_PRACTICE'
                    ? 'Add Board Practice Questions'
                    : 'Add Questions from Question Bank',
              ),
              content: SizedBox(
                width: 680,
                height: 520,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (sections.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        value: selectedSectionValue,
                        decoration: const InputDecoration(
                          labelText: 'Add selected questions to section',
                          helperText:
                              'Optional. The questions can also be assigned to a section later.',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<String>(
                            value: '',
                            child: Text('No section / assign later'),
                          ),
                          ...sections.map((section) {
                            final id = _toInt(section['id']);
                            final title =
                                section['title']?.toString() ?? 'Untitled Section';
                            final order = _toInt(section['order']) ?? 0;
                            return DropdownMenuItem<String>(
                              value: id?.toString() ?? '',
                              child: Text(
                                order > 0 ? '$order. $title' : title,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }),
                        ],
                        onChanged: saving
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedSectionValue = value ?? '';
                                });
                              },
                      ),
                      const SizedBox(height: 12),
                    ],
                    Expanded(
                      child: QuestionBankBrowser(
                        items: compatibleItems,
                        scrollable: true,
                        enabled: !saving,
                        emptyMessage: 'No compatible Question Bank items are available. Add questions in the Question Bank first.',
                        onSelectionChanged: (ids) => setDialogState(() {
                          selectedIds..clear()..addAll(ids);
                        }),
                        itemBuilder: (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['question_text']?.toString() ?? '',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                [
                                  item['topic']?.toString() ?? '',
                                  item['difficulty_label']?.toString() ?? item['difficulty']?.toString() ?? '',
                                  item['bloom_label']?.toString() ?? _formatBloomLevel(item['bloom_level']?.toString() ?? ''),
                                ].where((value) => value.isNotEmpty).join(' • '),
                                style: const TextStyle(fontSize: 12, color: AppColors.textGray),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: saving || selectedIds.isEmpty
                      ? null
                      : () async {
                          setDialogState(() => saving = true);

                          try {
                            await InstructorService.addQuestionBankItemsToTest(
                              token: widget.token,
                              testId: testId,
                              questionBankIds: selectedIds.toList(),
                              sectionId: int.tryParse(selectedSectionValue),
                            );

                            if (!mounted) return;
                            Navigator.pop(dialogContext);
                            await _loadTestDetails(testId, force: true);
                            await _loadTests(subjectId);
                            _showMessage(
                              '${selectedIds.length} question(s) added from the Question Bank.',
                            );
                          } catch (e) {
                            setDialogState(() => saving = false);
                            _showMessage(_cleanError(e), isError: true);
                          }
                        },
                  icon: const Icon(Icons.add_task_outlined, size: 18),
                  label: Text(saving ? 'Adding...' : 'Add Selected (${selectedIds.length})'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // =========================================================
  // CREATE BATCH
  // =========================================================

}
