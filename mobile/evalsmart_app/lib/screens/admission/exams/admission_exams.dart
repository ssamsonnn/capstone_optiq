part of '../admission_exams.dart';

extension _AdmissionExamsActions on _AdmissionExamsScreenState {
  void _loadExams() async {
    try {
      final exams = await AuthService.getAdmissionExams(widget.token);
      setState(() {
        _exams = exams;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _showCreateExamDialog() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final scoreController = TextEditingController(text: '50');

    DateTime? startDate;
    DateTime? endDate;

    int? selectedIntakeId;
    List<dynamic> admissionIntakes = [];

    try {
      admissionIntakes = await AuthService.getAdmissionIntakes(widget.token);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admission applications: $e')),
      );

      return;
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Create Admission Exam'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedIntakeId,
                  decoration: const InputDecoration(
                    labelText: 'Admission Application',
                    border: OutlineInputBorder(),
                  ),
                  hint: const Text('Select admission application'),
                  items: admissionIntakes.map<DropdownMenuItem<int>>((intake) {
                    final title =
                        intake['title']?.toString() ?? 'Admission Application';

                    final schoolYear = intake['school_year']?.toString() ?? '';

                    return DropdownMenuItem<int>(
                      value: intake['id'],
                      child: Text(
                        schoolYear.isEmpty ? title : '$title ($schoolYear)',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedIntakeId = value;
                    });
                  },
                ),

                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: scoreController,
                  decoration: const InputDecoration(
                    labelText: 'Qualifying Score',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _pickDate(context, startDate);
                          if (picked != null)
                            setDialogState(() => startDate = picked);
                        },
                        child: Text(
                          startDate == null
                              ? 'Start Date'
                              : '${startDate!.month}/${startDate!.day}/${startDate!.year}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _pickDate(context, endDate);
                          if (picked != null)
                            setDialogState(() => endDate = picked);
                        },
                        child: Text(
                          endDate == null
                              ? 'End Date'
                              : '${endDate!.month}/${endDate!.day}/${endDate!.year}',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  if (selectedIntakeId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please select an admission application.',
                        ),
                      ),
                    );

                    return;
                  }

                  final exam = await AuthService.createAdmissionExam(
                    widget.token,
                    titleController.text.trim(),
                    descController.text.trim(),
                    int.tryParse(scoreController.text) ?? 50,
                    intakeId: selectedIntakeId!,
                  );

                  if (startDate != null || endDate != null) {
                    await AuthService.updateExam(widget.token, exam['id'], {
                      if (startDate != null)
                        'start_date': startDate!.toIso8601String(),
                      if (endDate != null)
                        'end_date': endDate!.toIso8601String(),
                    });
                  }

                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  _loadExams();
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to create exam')),
                  );
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  int _answerCountForSection(dynamic sectionId) {
    final sections = _answerKeyForExpanded['sections'];
    if (sections is! List) return 0;

    for (final section in sections) {
      if (section is Map &&
          section['section_id']?.toString() == sectionId?.toString()) {
        return int.tryParse(section['answer_count']?.toString() ?? '') ?? 0;
      }
    }

    return 0;
  }

  Widget _buildAnswerKeyPanel(
    dynamic exam, {
    required bool isMobile,
  }) {
    final hasKey = _answerKeyForExpanded['has_answer_key'] == true;
    final totalAnswers =
        int.tryParse(_answerKeyForExpanded['total_answers']?.toString() ?? '') ??
        0;
    final sourceName =
        _answerKeyForExpanded['source_name']?.toString().trim() ?? '';
    final sections = _answerKeyForExpanded['sections'];
    final sectionCount = sections is List
        ? sections.where((item) {
            if (item is! Map) return false;
            final count =
                int.tryParse(item['answer_count']?.toString() ?? '') ?? 0;
            return count > 0;
          }).length
        : 0;

    final buttons = <Widget>[
      OutlinedButton.icon(
        onPressed: () => _pickAndPreviewAnswerKey(exam),
        icon: const Icon(Icons.upload_file_outlined, size: 16),
        label: Text(hasKey ? 'Replace Answer Key' : 'Upload Answer Key'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.adminPrimary,
          side: BorderSide(
            color: AppColors.adminPrimary.withOpacity(0.45),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
          ),
        ),
      ),
      if (hasKey)
        OutlinedButton.icon(
          onPressed: () => _showStoredAnswerKey(exam),
          icon: const Icon(Icons.visibility_outlined, size: 16),
          label: const Text('View Answer Key'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.adminPrimary,
            side: const BorderSide(color: AppColors.adminBorder),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
          ),
        ),
      if (hasKey)
        OutlinedButton.icon(
          onPressed: () => _confirmClearAnswerKey(exam),
          icon: const Icon(Icons.delete_outline, size: 16),
          label: const Text('Clear'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: BorderSide(color: AppColors.error.withOpacity(0.35)),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
          ),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isMobile)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.key_outlined,
                    size: 18,
                    color: AppColors.adminPrimary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Answer Key',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: buttons),
            ],
          )
        else
          Row(
            children: [
              const Icon(
                Icons.key_outlined,
                size: 18,
                color: AppColors.adminPrimary,
              ),
              const SizedBox(width: 8),
              const Text(
                'Answer Key',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.adminText,
                ),
              ),
              const Spacer(),
              ...buttons.expand((button) => [button, const SizedBox(width: 8)]),
            ],
          ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: hasKey
                ? AppColors.adminPrimary.withOpacity(0.035)
                : AppColors.adminSurface,
            border: Border.all(color: AppColors.adminBorder),
            borderRadius: BorderRadius.circular(8),
          ),
          child: hasKey
              ? Wrap(
                  spacing: 28,
                  runSpacing: 10,
                  children: [
                    _answerKeyStat('Status', 'Ready'),
                    _answerKeyStat('Sections', '$sectionCount'),
                    _answerKeyStat('Total Answers', '$totalAnswers'),
                    if (sourceName.isNotEmpty)
                      _answerKeyStat('Source File', sourceName),
                  ],
                )
              : const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No answer key uploaded yet.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.adminText,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Upload the standardized exam answer key as a .txt file. '
                      'The TXT does not need one strict format; EvalSmart can '
                      'recognize common numbering, separators, section headings, '
                      'and answer-only sequences.',
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.45,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _answerKeyStat(String label, String value) {
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.adminTextMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.adminText,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndPreviewAnswerKey(dynamic exam) async {
    final examId = int.tryParse(exam['id']?.toString() ?? '');
    if (examId == null) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final bytes = file.bytes;

    if (bytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read the selected TXT file.')),
      );
      return;
    }

    try {
      final preview = await AuthService.previewAdmissionAnswerKey(
        widget.token,
        examId,
        bytes,
        file.name,
      );

      if (!mounted) return;

      final shouldSave = await _showAnswerKeyPreviewDialog(preview);
      if (shouldSave != true) return;

      final saved = await AuthService.saveAdmissionAnswerKey(
        widget.token,
        examId,
        bytes,
        file.name,
      );

      if (!mounted) return;
      setState(() {
        _answerKeyForExpanded = saved;
      });
      _loadExams();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Answer key saved successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to process answer key: $e')),
      );
    }
  }

  Future<bool?> _showAnswerKeyPreviewDialog(Map<String, dynamic> preview) {
    final canSave = preview['can_save'] == true;
    final sections = preview['sections'] is List
        ? List<dynamic>.from(preview['sections'])
        : <dynamic>[];
    final warnings = preview['warnings'] is List
        ? List<dynamic>.from(preview['warnings'])
        : <dynamic>[];
    final errors = preview['errors'] is List
        ? List<dynamic>.from(preview['errors'])
        : <dynamic>[];

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Answer Key Preview'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${preview['total_answers'] ?? 0} answers detected',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.adminText,
                  ),
                ),
                const SizedBox(height: 14),
                ...sections.map((section) {
                  if (section is! Map) return const SizedBox.shrink();
                  final title = section['section_title']?.toString() ?? 'Section';
                  final count = section['answer_count'] ?? 0;
                  final expected = section['expected_count'];
                  final complete = section['complete'] == true;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.adminBorder),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          complete ? Icons.check_circle : Icons.info_outline,
                          size: 17,
                          color: complete ? Colors.green : AppColors.adminTextMuted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          expected == null ? '$count' : '$count / $expected',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  );
                }),
                if (warnings.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Notes',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  ...warnings.map(
                    (warning) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $warning',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ],
                if (errors.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Needs Attention',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 5),
                  ...errors.map(
                    (error) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $error',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.error,
                        ),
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
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: canSave
                ? () => Navigator.pop(dialogContext, true)
                : null,
            child: const Text('Confirm Answer Key'),
          ),
        ],
      ),
    );
  }

  Future<void> _showStoredAnswerKey(dynamic exam) async {
    final examId = int.tryParse(exam['id']?.toString() ?? '');
    if (examId == null) return;

    Map<String, dynamic> data = _answerKeyForExpanded;

    if (data.isEmpty) {
      try {
        data = await AuthService.getAdmissionAnswerKey(widget.token, examId);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load answer key: $e')),
        );
        return;
      }
    }

    if (!mounted) return;

    final sections = data['sections'] is List
        ? List<dynamic>.from(data['sections'])
        : <dynamic>[];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Saved Answer Key'),
        content: SizedBox(
          width: 650,
          height: 520,
          child: sections.isEmpty
              ? const Center(child: Text('No answer key saved.'))
              : ListView.builder(
                  itemCount: sections.length,
                  itemBuilder: (context, index) {
                    final section = sections[index];
                    if (section is! Map) return const SizedBox.shrink();
                    final answers = section['answers'] is List
                        ? List<dynamic>.from(section['answers'])
                        : <dynamic>[];
                    final answerText = answers.map((entry) {
                      if (entry is! Map) return '';
                      return '${entry['item']}:${entry['answer']}';
                    }).where((value) => value.isNotEmpty).join('   ');

                    return ExpansionTile(
                      initiallyExpanded: index == 0,
                      title: Text(
                        section['section_title']?.toString() ?? 'Section',
                      ),
                      subtitle: Text('${section['answer_count'] ?? 0} items'),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SelectableText(
                            answerText,
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearAnswerKey(dynamic exam) async {
    final examId = int.tryParse(exam['id']?.toString() ?? '');
    if (examId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Answer Key'),
        content: const Text(
          'Remove the saved answer key from this admission exam?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AuthService.clearAdmissionAnswerKey(widget.token, examId);
      if (!mounted) return;
      setState(() {
        _answerKeyForExpanded = {};
      });
      _loadExams();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Answer key cleared.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to clear answer key: $e')),
      );
    }
  }

  void _showAddQuestionDialog(dynamic exam) {
    final textController = TextEditingController();
    final aController = TextEditingController();
    final bController = TextEditingController();
    final cController = TextEditingController();
    final dController = TextEditingController();

    String correctAnswer = 'A';

    final nextOrder = _questionsForExpanded.length + 1;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Add Question'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: MediaQuery.of(dialogContext).size.width < 700
                      ? double.maxFinite
                      : 450,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: textController,
                        decoration: const InputDecoration(
                          labelText: 'Question',
                        ),
                      ),

                      const SizedBox(height: 10),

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

                      const SizedBox(height: 14),

                      DropdownButtonFormField<String>(
                        value: correctAnswer,
                        decoration: const InputDecoration(
                          labelText: 'Correct Answer',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'A', child: Text('A')),
                          DropdownMenuItem(value: 'B', child: Text('B')),
                          DropdownMenuItem(value: 'C', child: Text('C')),
                          DropdownMenuItem(value: 'D', child: Text('D')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;

                          setDialogState(() {
                            correctAnswer = value;
                          });
                        },
                      ),
                    ],
                  ),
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
                  onPressed: () async {
                    if (textController.text.trim().isEmpty ||
                        aController.text.trim().isEmpty ||
                        bController.text.trim().isEmpty ||
                        cController.text.trim().isEmpty ||
                        dController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please complete all question fields.'),
                        ),
                      );

                      return;
                    }

                    try {
                      await AuthService.createQuestion(
                        widget.token,
                        examId: exam['id'],
                        questionText: textController.text.trim(),
                        choiceA: aController.text.trim(),
                        choiceB: bController.text.trim(),
                        choiceC: cController.text.trim(),
                        choiceD: dController.text.trim(),
                        correctAnswer: correctAnswer,
                        order: nextOrder,
                      );

                      if (!mounted) return;

                      Navigator.pop(dialogContext);

                      final questions = await AuthService.getQuestions(
                        widget.token,
                        exam['id'],
                      );

                      if (!mounted) return;

                      setState(() {
                        _questionsForExpanded = questions;
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Question added successfully.'),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Failed to add question.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showEditExamDialog(dynamic exam) async {
    final titleController = TextEditingController(text: exam['title']);

    final descController = TextEditingController(text: exam['description']);

    final scoreController = TextEditingController(
      text: exam['qualifying_score'].toString(),
    );

    List<dynamic> admissionIntakes = [];

    int? selectedIntakeId = exam['intake'] is int
        ? exam['intake']
        : int.tryParse(exam['intake']?.toString() ?? '');

    try {
      admissionIntakes = await AuthService.getAdmissionIntakes(widget.token);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load admission applications: $e')),
      );

      return;
    }

    if (!mounted) return;
    DateTime? startDate = exam['start_date'] != null
        ? DateTime.parse(exam['start_date'])
        : null;
    DateTime? endDate = exam['end_date'] != null
        ? DateTime.parse(exam['end_date'])
        : null;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Edit Exam'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedIntakeId,
                  decoration: const InputDecoration(
                    labelText: 'Admission Application',
                    border: OutlineInputBorder(),
                  ),
                  hint: const Text('Select admission application'),
                  items: admissionIntakes.map<DropdownMenuItem<int>>((intake) {
                    final title =
                        intake['title']?.toString() ?? 'Admission Application';

                    final schoolYear = intake['school_year']?.toString() ?? '';

                    return DropdownMenuItem<int>(
                      value: intake['id'],
                      child: Text(
                        schoolYear.isEmpty ? title : '$title ($schoolYear)',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedIntakeId = value;
                    });
                  },
                ),

                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: scoreController,
                  decoration: const InputDecoration(
                    labelText: 'Qualifying Score',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _pickDate(context, startDate);
                          if (picked != null)
                            setDialogState(() => startDate = picked);
                        },
                        child: Text(
                          startDate == null
                              ? 'Start Date'
                              : '${startDate!.month}/${startDate!.day}/${startDate!.year}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _pickDate(context, endDate);
                          if (picked != null)
                            setDialogState(() => endDate = picked);
                        },
                        child: Text(
                          endDate == null
                              ? 'End Date'
                              : '${endDate!.month}/${endDate!.day}/${endDate!.year}',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  if (selectedIntakeId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please select an admission application.',
                        ),
                      ),
                    );

                    return;
                  }

                  await AuthService.updateExam(widget.token, exam['id'], {
                    'intake': selectedIntakeId,
                    'title': titleController.text.trim(),
                    'description': descController.text.trim(),
                    'qualifying_score':
                        int.tryParse(scoreController.text) ?? 50,
                    if (startDate != null)
                      'start_date': startDate!.toIso8601String(),
                    if (endDate != null) 'end_date': endDate!.toIso8601String(),
                  });
                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  _loadExams();
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to update exam')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteExam(dynamic exam) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Exam'),
        content: Text(
          'Are you sure you want to delete "${exam['title']}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              try {
                await AuthService.deleteExam(widget.token, exam['id']);
                if (!mounted) return;
                Navigator.pop(dialogContext);
                _loadExams();
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to delete exam')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditQuestionDialog(dynamic question, int examId) {
    final textController = TextEditingController(
      text: question['question_text'],
    );
    final aController = TextEditingController(text: question['choice_a']);
    final bController = TextEditingController(text: question['choice_b']);
    final cController = TextEditingController(text: question['choice_c']);
    final dController = TextEditingController(text: question['choice_d']);
    String correctAnswer = question['correct_answer'];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Edit Question'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: textController,
                  decoration: const InputDecoration(labelText: 'Question'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: aController,
                  decoration: const InputDecoration(labelText: 'Choice A'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: bController,
                  decoration: const InputDecoration(labelText: 'Choice B'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: cController,
                  decoration: const InputDecoration(labelText: 'Choice C'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: dController,
                  decoration: const InputDecoration(labelText: 'Choice D'),
                ),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  value: correctAnswer,
                  items: ['A', 'B', 'C', 'D'].map((letter) {
                    return DropdownMenuItem(
                      value: letter,
                      child: Text('Correct Answer: $letter'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      correctAnswer = value!;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await AuthService.updateQuestion(
                    widget.token,
                    question['id'],
                    {
                      'question_text': textController.text,
                      'choice_a': aController.text,
                      'choice_b': bController.text,
                      'choice_c': cController.text,
                      'choice_d': dController.text,
                      'correct_answer': correctAnswer,
                    },
                  );
                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  final questions = await AuthService.getQuestions(
                    widget.token,
                    examId,
                  );
                  setState(() {
                    _questionsForExpanded = questions;
                  });
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to update question')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _questionRow(dynamic question, int examId) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: const BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
        border: Border(bottom: BorderSide(color: Color(0xFFEEF0F4))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${question['order']}.',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question['question_text']?.toString() ?? '',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 22,
                  runSpacing: 8,
                  children: [
                    Text(
                      'A  ${question['choice_a']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                    Text(
                      'B  ${question['choice_b']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                    Text(
                      'C  ${question['choice_c']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                    Text(
                      'D  ${question['choice_d']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Text(
                  'Correct Answer: ${question['correct_answer']}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryStart,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          IconButton(
            tooltip: 'Edit Question',
            onPressed: () {
              _showEditQuestionDialog(question, examId);
            },
            icon: const Icon(
              Icons.edit_outlined,
              size: 18,
              color: AppColors.textGray,
            ),
          ),

          IconButton(
            tooltip: 'Delete Question',
            onPressed: () {
              _confirmDeleteQuestion(question, examId);
            },
            icon: const Icon(
              Icons.delete_outline,
              size: 18,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteQuestion(dynamic question, int examId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Question'),
          content: Text(
            'Are you sure you want to delete Question ${question['order']}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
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

    if (confirmed != true) {
      return;
    }

    try {
      await AuthService.deleteQuestion(widget.token, question['id']);

      final questions = await AuthService.getQuestions(widget.token, examId);

      if (!mounted) return;

      setState(() {
        _questionsForExpanded = questions;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Question deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete question.')),
      );
    }
  }

  Widget _buildExamSections(dynamic exam) {
    final int examId = exam['id'];
    final sections = _sectionsByExam[examId] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: () {
              _showAddSectionDialog(exam);
            },
            icon: const Icon(Icons.add, size: 15),
            label: const Text('Add Section'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryStart,
              side: BorderSide(color: AppColors.primaryStart.withOpacity(0.40)),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(7),
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        if (sections.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
              border: Border.all(color: const Color(0xFFE6E9EF)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'No exam sections created yet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final sectionTable = Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
              border: Border.all(color: const Color(0xFFE6E9EF)),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  color: const Color(0xFFFAFAFC),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          'SECTION NAME',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Text(
                          'DESCRIPTION',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 110,
                        child: Text(
                          'KEY ITEMS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: Text(
                          'ACTIONS',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                ...List.generate(sections.length, (index) {
                  final section = sections[index];

                  final title =
                      section['title']?.toString() ?? 'Untitled Section';

                  final instructions =
                      section['instructions']?.toString() ?? '';

                  final keyCount = _answerCountForSection(section['id']);

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      border: index == sections.length - 1
                          ? null
                          : const Border(
                              bottom: BorderSide(color: Color(0xFFEEF0F4)),
                            ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),

                        Expanded(
                          flex: 4,
                          child: Text(
                            instructions.isEmpty ? '-' : instructions,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),

                        SizedBox(
                          width: 110,
                          child: Text(
                            '$keyCount',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                        ),

                        SizedBox(
                          width: 120,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [

                              IconButton(
                                tooltip: 'Edit Section',
                                onPressed: () {
                                  _showEditSectionDialog(exam, section);
                                },
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: AppColors.textGray,
                                ),
                              ),

                              IconButton(
                                tooltip: 'Delete Section',
                                onPressed: () {
                                  _confirmDeleteSection(examId, section);
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );

              if (constraints.maxWidth < 700) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: 820, child: sectionTable),
                );
              }

              return sectionTable;
            },
          ),
      ],
    );
  }

  Future<void> _showAssignQuestionsDialog(dynamic exam, dynamic section) async {
    final startController = TextEditingController();
    final endController = TextEditingController();

    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Assign Questions'),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                      ? double.maxFinite
                      : 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section['title']?.toString() ?? 'Exam Section',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Enter the question number range that belongs to this section.',
                      style: TextStyle(fontSize: 12, color: AppColors.textGray),
                    ),

                    const SizedBox(height: 18),

                    TextField(
                      controller: startController,
                      enabled: !isSaving,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Start Item',
                        hintText: 'e.g. 1',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: endController,
                      enabled: !isSaving,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'End Item',
                        hintText: 'e.g. 20',
                        border: OutlineInputBorder(),
                      ),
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

                ElevatedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final startItem = int.tryParse(
                            startController.text.trim(),
                          );

                          final endItem = int.tryParse(
                            endController.text.trim(),
                          );

                          if (startItem == null ||
                              endItem == null ||
                              startItem <= 0 ||
                              endItem < startItem) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid question range.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await AuthService.assignQuestionsToAdmissionSection(
                              widget.token,
                              sectionId: section['id'],
                              startItem: startItem,
                              endItem: endItem,
                            );

                            final sections =
                                await AuthService.getAdmissionExamSections(
                                  widget.token,
                                  exam['id'],
                                );

                            final questions = await AuthService.getQuestions(
                              widget.token,
                              exam['id'],
                            );

                            if (!mounted) return;

                            setState(() {
                              _sectionsByExam[exam['id']] = sections;

                              _questionsForExpanded = questions;
                            });

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Questions $startItem-$endItem assigned successfully.',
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
                                content: Text('Failed to assign questions: $e'),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(isSaving ? 'Assigning...' : 'Assign'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryStart,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    startController.dispose();
    endController.dispose();
  }

  Future<void> _showAddSectionDialog(dynamic exam) async {
    final titleController = TextEditingController();

    final instructionsController = TextEditingController();

    final orderController = TextEditingController(
      text: ((_sectionsByExam[exam['id']]?.length ?? 0) + 1).toString(),
    );

    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Add Exam Section'),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                      ? double.maxFinite
                      : 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exam['title']?.toString() ?? 'Admission Exam',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),

                      const SizedBox(height: 18),

                      TextField(
                        controller: titleController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Section Title',
                          hintText: 'e.g. SECTION I - ENGLISH',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: instructionsController,
                        enabled: !isSaving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Section Instructions',
                          hintText: 'e.g. Choose the best answer.',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: orderController,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Section Order',
                          hintText: 'e.g. 1',
                          border: OutlineInputBorder(),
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
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final instructions = instructionsController.text
                              .trim();

                          final order = int.tryParse(
                            orderController.text.trim(),
                          );

                          if (title.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Section title is required.'),
                              ),
                            );

                            return;
                          }

                          if (order == null || order <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid section order.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await AuthService.createAdmissionExamSection(
                              widget.token,
                              examId: exam['id'],
                              title: title,
                              instructions: instructions,
                              order: order,
                            );

                            final sections =
                                await AuthService.getAdmissionExamSections(
                                  widget.token,
                                  exam['id'],
                                );

                            if (!mounted) {
                              return;
                            }

                            setState(() {
                              _sectionsByExam[exam['id']] = sections;
                            });

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Exam section created successfully.',
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!mounted) {
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to create section: $e'),
                              ),
                            );
                          }
                        },
                  icon: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add, size: 18),
                  label: Text(isSaving ? 'Creating...' : 'Create Section'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryStart,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    instructionsController.dispose();
    orderController.dispose();
  }

  Future<void> _showEditSectionDialog(dynamic exam, dynamic section) async {
    final titleController = TextEditingController(
      text: section['title']?.toString() ?? '',
    );

    final instructionsController = TextEditingController(
      text: section['instructions']?.toString() ?? '',
    );

    final orderController = TextEditingController(
      text: section['order']?.toString() ?? '1',
    );

    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Exam Section'),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                      ? double.maxFinite
                      : 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: titleController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Section Title',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: instructionsController,
                        enabled: !isSaving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Section Instructions',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: orderController,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Section Order',
                          border: OutlineInputBorder(),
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
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Cancel'),
                ),

                ElevatedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final title = titleController.text.trim();

                          final instructions = instructionsController.text
                              .trim();

                          final order = int.tryParse(
                            orderController.text.trim(),
                          );

                          if (title.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Section title is required.'),
                              ),
                            );

                            return;
                          }

                          if (order == null || order <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid section order.',
                                ),
                              ),
                            );

                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await AuthService.updateAdmissionExamSection(
                              widget.token,
                              sectionId: section['id'],
                              title: title,
                              instructions: instructions,
                              order: order,
                            );

                            final sections =
                                await AuthService.getAdmissionExamSections(
                                  widget.token,
                                  exam['id'],
                                );

                            if (!mounted) return;

                            setState(() {
                              _sectionsByExam[exam['id']] = sections;
                            });

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Exam section updated successfully.',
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
                                content: Text('Failed to update section: $e'),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(isSaving ? 'Saving...' : 'Save Changes'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryStart,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    instructionsController.dispose();
    orderController.dispose();
  }

  Future<void> _confirmDeleteSection(int examId, dynamic section) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Exam Section'),
          content: Text(
            'Are you sure you want to delete '
            '"${section['title']}"?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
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

    if (confirmed != true) {
      return;
    }

    try {
      await AuthService.deleteAdmissionExamSection(widget.token, section['id']);

      final sections = await AuthService.getAdmissionExamSections(
        widget.token,
        examId,
      );

      if (!mounted) return;

      setState(() {
        _sectionsByExam[examId] = sections;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exam section deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete section: $e')));
    }
  }

}
