part of '../instructor_dashboard.dart';

extension _InstructorQuestionBankActions on _InstructorDashboardState {
  Future<void> _importQuestionBankTxt(int subjectId) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => QuestionBankImportDialog(
        onImport: (upload) => InstructorService.importQuestionBankTxt(
          token: widget.token,
          subjectId: subjectId,
          bytes: upload.file.bytes!,
          filename: upload.file.name,
          usageType: upload.usageType,
          difficulty: upload.difficulty,
          topic: upload.topic,
          sourceReference: upload.sourceReference,
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (_toInt(_selectedSubject?['id']) == subjectId) {
      await _loadQuestionBank(subjectId);
    }
    if (!mounted) return;
    _showMessage(
      '${result['imported_count']} questions added. '
      '${result['skipped_count']} duplicates skipped.',
    );
  }

  Future<void> _loadQuestionBank(int subjectId) async {
    if (_isLoadingQuestionBank) return;

    setState(() {
      _isLoadingQuestionBank = true;
    });

    try {
      final items = await InstructorService.getQuestionBank(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) return;

      setState(() {
        _questionBank = items;
        _isLoadingQuestionBank = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingQuestionBank = false;
      });

      _showMessage(_cleanError(e), isError: true);
    }
  }

  Widget _buildQuestionBank(Map<String, dynamic> subject) {
    final subjectId = _toInt(subject['id']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Question Bank',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Store reusable questions for regular exams and board exam practice.',
                    style: TextStyle(color: AppColors.textGray),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Refresh Question Bank',
              onPressed: subjectId == null
                  ? null
                  : () => _loadQuestionBank(subjectId),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: subjectId == null
                  ? null
                  : () => _importQuestionBankTxt(subjectId),
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload TXT'),
            ),
            ElevatedButton.icon(
              onPressed: subjectId == null
                  ? null
                  : () => _showQuestionBankEditorDialog(subjectId: subjectId),
              icon: const Icon(Icons.add),
              label: const Text('Add Question'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (_isLoadingQuestionBank)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 44),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_questionBank.isEmpty)
          _emptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Question Bank is empty',
            subtitle:
                'Add reusable questions here, then select them while building a test.',
          )
        else
          QuestionBankBrowser(
            key: ValueKey('question-bank-$subjectId'),
            items: _questionBank,
            itemBuilder: _questionBankCard,
            onDelete: subjectId == null ? null : (ids) async {
              final count = await InstructorService.deleteQuestionBankItems(
                token: widget.token, subjectId: subjectId, itemIds: ids,
              );
              if (!mounted) return;
              if (_toInt(_selectedSubject?['id']) == subjectId) {
                setState(() => _questionBank.removeWhere((item) => ids.contains(_toInt(item['id']))));
              }
              _showMessage('$count questions deleted from the Question Bank.');
            },
          ),
      ],
    );
  }

  Widget _questionBankCard(Map<String, dynamic> item) {
    final itemId = _toInt(item['id']);
    final question = item['question_text']?.toString() ?? '';
    final topic = item['topic']?.toString().trim() ?? '';
    final difficulty = item['difficulty_label']?.toString() ??
        item['difficulty']?.toString() ??
        'Medium';
    final usage = item['usage_label']?.toString() ??
        _questionBankUsageLabel(item['usage_type']?.toString() ?? 'BOTH');
    final bloom = item['bloom_label']?.toString() ??
        _formatBloomLevel(item['bloom_level']?.toString() ?? 'REMEMBER');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryStart.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.quiz_outlined,
              color: AppColors.primaryStart,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 7,
                  children: [
                    if (topic.isNotEmpty)
                      _questionBankMetaChip(Icons.label_outline, topic),
                    _questionBankMetaChip(Icons.speed_outlined, difficulty),
                    _questionBankMetaChip(Icons.school_outlined, usage),
                    _questionBankMetaChip(Icons.psychology_outlined, bloom),
                  ],
                ),
              ],
            ),
          ),
          if (itemId != null)
            PopupMenuButton<String>(
              tooltip: 'Question Actions',
              onSelected: (value) {
                if (value == 'edit') {
                  _showQuestionBankEditorDialog(
                    subjectId: _toInt(_selectedSubject?['id']) ?? 0,
                    item: item,
                  );
                } else if (value == 'delete') {
                  _deleteQuestionBankItem(itemId, question);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Edit Question'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 18),
                      SizedBox(width: 10),
                      Text('Delete Question'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _questionBankMetaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textGray),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textGray,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _questionBankUsageLabel(String value) {
    switch (value.toUpperCase()) {
      case 'REGULAR':
        return 'Regular Exam';
      case 'BOARD_PRACTICE':
        return 'Board Exam Practice';
      default:
        return 'Both';
    }
  }

  Future<void> _showQuestionBankEditorDialog({
    required int subjectId,
    Map<String, dynamic>? item,
  }) async {
    if (subjectId <= 0) {
      _showMessage('Invalid subject.', isError: true);
      return;
    }

    final questionController = TextEditingController(
      text: item?['question_text']?.toString() ?? '',
    );
    final aController = TextEditingController(
      text: item?['choice_a']?.toString() ?? '',
    );
    final bController = TextEditingController(
      text: item?['choice_b']?.toString() ?? '',
    );
    final cController = TextEditingController(
      text: item?['choice_c']?.toString() ?? '',
    );
    final dController = TextEditingController(
      text: item?['choice_d']?.toString() ?? '',
    );
    final topicController = TextEditingController(
      text: item?['topic']?.toString() ?? '',
    );
    final sourceController = TextEditingController(
      text: item?['source_reference']?.toString() ?? '',
    );
    final rationaleController = TextEditingController(
      text: item?['rationale']?.toString() ?? '',
    );

    String answer = item?['correct_answer']?.toString() ?? 'A';
    String difficulty = item?['difficulty']?.toString() ?? 'MEDIUM';
    String usageType = item?['usage_type']?.toString() ?? 'BOTH';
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
                horizontal: isMobile ? 14 : 40,
                vertical: 20,
              ),
              title: Text(item == null ? 'Add to Question Bank' : 'Edit Question'),
              content: SizedBox(
                width: isMobile
                    ? MediaQuery.sizeOf(context).width - 50
                    : 600,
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
                        decoration: const InputDecoration(labelText: 'Choice A'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: bController,
                        decoration: const InputDecoration(labelText: 'Choice B'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: cController,
                        decoration: const InputDecoration(labelText: 'Choice C'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: dController,
                        decoration: const InputDecoration(labelText: 'Choice D'),
                      ),
                      const SizedBox(height: 12),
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
                                  setDialogState(() => answer = value);
                                }
                              },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: difficulty,
                              decoration: const InputDecoration(
                                labelText: 'Difficulty',
                              ),
                              items: const [
                                DropdownMenuItem(value: 'EASY', child: Text('Easy')),
                                DropdownMenuItem(value: 'MEDIUM', child: Text('Medium')),
                                DropdownMenuItem(value: 'HARD', child: Text('Hard')),
                              ],
                              onChanged: saving
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        setDialogState(() => difficulty = value);
                                      }
                                    },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: usageType,
                              decoration: const InputDecoration(
                                labelText: 'Use For',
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
                                DropdownMenuItem(
                                  value: 'BOTH',
                                  child: Text('Both'),
                                ),
                              ],
                              onChanged: saving
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        setDialogState(() => usageType = value);
                                      }
                                    },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: topicController,
                        decoration: const InputDecoration(
                          labelText: 'Topic / Board Area',
                          hintText: 'Example: Networking, Database, Fundamentals',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: sourceController,
                        decoration: const InputDecoration(
                          labelText: 'Source / Reference (optional)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: rationaleController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Answer Rationale (optional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "Bloom's Taxonomy level is classified automatically by EvalSmart.",
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textGray,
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
                              'Please complete the question and all four choices.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() => saving = true);

                          try {
                            if (item == null) {
                              await InstructorService.createQuestionBankItem(
                                token: widget.token,
                                subjectId: subjectId,
                                questionText: questionText,
                                choiceA: choiceA,
                                choiceB: choiceB,
                                choiceC: choiceC,
                                choiceD: choiceD,
                                correctAnswer: answer,
                                difficulty: difficulty,
                                usageType: usageType,
                                topic: topicController.text.trim(),
                                sourceReference: sourceController.text.trim(),
                                rationale: rationaleController.text.trim(),
                              );
                            } else {
                              final itemId = _toInt(item['id']);
                              if (itemId == null) {
                                throw Exception('Invalid Question Bank item.');
                              }

                              await InstructorService.updateQuestionBankItem(
                                token: widget.token,
                                itemId: itemId,
                                questionText: questionText,
                                choiceA: choiceA,
                                choiceB: choiceB,
                                choiceC: choiceC,
                                choiceD: choiceD,
                                correctAnswer: answer,
                                difficulty: difficulty,
                                usageType: usageType,
                                topic: topicController.text.trim(),
                                sourceReference: sourceController.text.trim(),
                                rationale: rationaleController.text.trim(),
                              );
                            }

                            if (!mounted) return;
                            Navigator.pop(dialogContext);
                            await _loadQuestionBank(subjectId);
                            _showMessage(
                              item == null
                                  ? 'Question saved to the Question Bank.'
                                  : 'Question updated successfully.',
                            );
                          } catch (e) {
                            setDialogState(() => saving = false);
                            _showMessage(_cleanError(e), isError: true);
                          }
                        },
                  child: Text(saving ? 'Saving...' : 'Save Question'),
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
    topicController.dispose();
    sourceController.dispose();
    rationaleController.dispose();
  }

  Future<void> _deleteQuestionBankItem(int itemId, String question) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Question'),
        content: Text(
          question.isEmpty
              ? 'Delete this question from the Question Bank?'
              : 'Delete this question from the Question Bank?\n\n$question',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await InstructorService.deleteQuestionBankItem(
        token: widget.token,
        itemId: itemId,
      );

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadQuestionBank(subjectId);
      }
      _showMessage('Question deleted from the Question Bank.');
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }
}
