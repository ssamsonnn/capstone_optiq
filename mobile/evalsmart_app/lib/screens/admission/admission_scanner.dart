import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class AdmissionScannerScreen extends StatefulWidget {
  final String token;

  const AdmissionScannerScreen({
    super.key,
    required this.token,
  });

  @override
  State<AdmissionScannerScreen> createState() =>
      _AdmissionScannerScreenState();
}

class _AdmissionScannerScreenState extends State<AdmissionScannerScreen> {
  final ImagePicker _picker = ImagePicker();

  bool _loadingExams = true;
  bool _loadingSchedules = false;
  bool _loadingContext = false;
  bool _scanning = false;
  bool _submitting = false;

  List<dynamic> _exams = [];
  List<dynamic> _schedules = [];

  int? _selectedExamId;
  int? _selectedScheduleId;

  Map<String, dynamic>? _scannerContext;
  Map<String, dynamic>? _activeApplicant;

  final Map<int, Map<String, dynamic>> _scannedPages = {};
  final Map<int, String?> _answerOverrides = {};

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  Future<void> _loadExams() async {
    try {
      final exams = await AuthService.getAdmissionExams(widget.token);

      if (!mounted) return;
      setState(() {
        _exams = exams;
        _loadingExams = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingExams = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _selectExam(int? examId) async {
    setState(() {
      _selectedExamId = examId;
      _selectedScheduleId = null;
      _schedules = [];
      _scannerContext = null;
      _resetScanSession();
    });

    if (examId == null) return;

    setState(() => _loadingSchedules = true);

    try {
      final schedules = await AuthService.getExamSchedules(
        widget.token,
        examId,
      );

      if (!mounted) return;
      setState(() {
        _schedules = schedules;
        _loadingSchedules = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingSchedules = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _selectSchedule(int? scheduleId) async {
    setState(() {
      _selectedScheduleId = scheduleId;
      _scannerContext = null;
      _resetScanSession();
    });

    final examId = _selectedExamId;
    if (examId == null || scheduleId == null) return;

    setState(() => _loadingContext = true);

    try {
      final context = await AuthService.getAdmissionScannerContext(
        widget.token,
        examId: examId,
        scheduleId: scheduleId,
      );

      if (!mounted) return;
      setState(() {
        _scannerContext = context;
        _loadingContext = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingContext = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _scanPage() async {
    final examId = _selectedExamId;
    final scheduleId = _selectedScheduleId;

    if (examId == null || scheduleId == null) {
      _showMessage(
        'Select an admission exam and batch first.',
        isError: true,
      );
      return;
    }

    final image = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 95,
      preferredCameraDevice: CameraDevice.rear,
    );

    if (image == null) return;

    setState(() => _scanning = true);

    try {
      final bytes = await image.readAsBytes();
      final scan = await AuthService.scanAdmissionOmrPage(
        widget.token,
        examId: examId,
        scheduleId: scheduleId,
        imageBytes: bytes,
        filename: image.name.isEmpty ? 'omr_scan.jpg' : image.name,
      );

      if (!mounted) return;

      final applicant = Map<String, dynamic>.from(scan['applicant']);
      final detectedApplicantId = _toInt(applicant['id']);
      final currentApplicantId = _toInt(_activeApplicant?['id']);

      if (currentApplicantId != null &&
          detectedApplicantId != currentApplicantId) {
        final replace = await _confirmDifferentApplicant(
          applicant['name']?.toString() ?? 'another applicant',
        );

        if (!replace) {
          setState(() => _scanning = false);
          return;
        }

        _resetScanSession();
      }

      final pageNumber = _toInt(scan['page_number']);
      if (pageNumber == null) {
        throw Exception('Scanner did not return a valid page number.');
      }

      setState(() {
        _activeApplicant = applicant;
        _scannedPages[pageNumber] = scan;
        _scanning = false;
      });

      final issues = (scan['issues'] as List?) ?? const [];
      if (issues.isEmpty) {
        _showMessage('Page $pageNumber scanned successfully.');
      } else {
        _showMessage(
          'Page $pageNumber scanned with ${issues.length} item(s) to review.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _scanning = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<bool> _confirmDifferentApplicant(String newName) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Different applicant detected'),
        content: Text(
          'The new page belongs to $newName. '
          'Start a new scan session for this applicant?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Current'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Start New'),
          ),
        ],
      ),
    );

    return result == true;
  }

  void _resetScanSession() {
    _activeApplicant = null;
    _scannedPages.clear();
    _answerOverrides.clear();
  }

  int get _expectedPages => _toInt(_scannerContext?['total_pages']) ?? 0;

  int get _questionCount =>
      _toInt((_scannerContext?['exam'] as Map?)?['question_count']) ?? 0;

  bool get _allPagesScanned {
    if (_expectedPages <= 0) return false;
    for (var page = 1; page <= _expectedPages; page++) {
      if (!_scannedPages.containsKey(page)) return false;
    }
    return true;
  }

  List<Map<String, dynamic>> _combinedAnswers() {
    final answers = <Map<String, dynamic>>[];
    final pageNumbers = _scannedPages.keys.toList()..sort();

    for (final pageNumber in pageNumbers) {
      final page = _scannedPages[pageNumber]!;
      final pageAnswers = (page['answers'] as List?) ?? const [];

      for (final raw in pageAnswers) {
        final answer = Map<String, dynamic>.from(raw as Map);
        final questionId = _toInt(answer['question']);
        if (questionId == null) continue;

        final overridden = _answerOverrides.containsKey(questionId);
        answers.add({
          ...answer,
          'selected_answer': overridden
              ? _answerOverrides[questionId]
              : answer['selected_answer'],
        });
      }
    }

    answers.sort(
      (a, b) => (_toInt(a['order']) ?? 0).compareTo(
        _toInt(b['order']) ?? 0,
      ),
    );

    return answers;
  }

  int get _unresolvedIssueCount {
    var count = 0;

    for (final answer in _combinedAnswers()) {
      final questionId = _toInt(answer['question']);
      final originalStatus = answer['status']?.toString() ?? 'OK';
      final hasOverride =
          questionId != null && _answerOverrides.containsKey(questionId);

      if (originalStatus != 'OK' && !hasOverride) {
        count++;
      }
    }

    return count;
  }

  Future<void> _reviewAnswers() async {
    if (_scannedPages.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final answers = _combinedAnswers();

            return SafeArea(
              child: FractionallySizedBox(
                heightFactor: 0.92,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Review Detected Answers',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: answers.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final answer = answers[index];
                          final questionId = _toInt(answer['question']);
                          final order = _toInt(answer['order']) ?? index + 1;
                          final status = answer['status']?.toString() ?? 'OK';
                          final selected = answer['selected_answer']?.toString();
                          final needsReview = status != 'OK';

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: needsReview
                                  ? const Color(0xFFFFF7ED)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: needsReview
                                    ? const Color(0xFFF59E0B)
                                    : const Color(0xFFE3E7EF),
                              ),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 72,
                                  child: Text(
                                    'Q$order',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    status == 'OK'
                                        ? 'Detected normally'
                                        : status == 'BLANK'
                                            ? 'Blank / unclear mark'
                                            : 'Multiple marks detected',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: needsReview
                                          ? const Color(0xFFB45309)
                                          : AppColors.textGray,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                DropdownButton<String>(
                                  value: selected ?? 'BLANK',
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'BLANK',
                                      child: Text('Blank'),
                                    ),
                                    DropdownMenuItem(value: 'A', child: Text('A')),
                                    DropdownMenuItem(value: 'B', child: Text('B')),
                                    DropdownMenuItem(value: 'C', child: Text('C')),
                                    DropdownMenuItem(value: 'D', child: Text('D')),
                                  ],
                                  onChanged: questionId == null
                                      ? null
                                      : (value) {
                                          setState(() {
                                            _answerOverrides[questionId] =
                                                value == 'BLANK' ? null : value;
                                          });
                                          setSheetState(() {});
                                        },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _submitResult() async {
    final examId = _selectedExamId;
    final scheduleId = _selectedScheduleId;
    final applicantId = _toInt(_activeApplicant?['id']);

    if (examId == null || scheduleId == null || applicantId == null) return;

    if (!_allPagesScanned) {
      _showMessage(
        'Scan all $_expectedPages page(s) before submitting.',
        isError: true,
      );
      return;
    }

    if (_unresolvedIssueCount > 0) {
      _showMessage(
        'Review the $_unresolvedIssueCount unclear item(s) before submitting.',
        isError: true,
      );
      return;
    }

    final answers = _combinedAnswers()
        .map<Map<String, dynamic>>(
          (answer) => {
            'question': answer['question'],
            'selected_answer': answer['selected_answer'],
          },
        )
        .toList();

    if (answers.length != _questionCount) {
      _showMessage(
        'Detected answer count does not match this exam.',
        isError: true,
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      final response = await AuthService.processAdmissionScannerResult(
        widget.token,
        examId: examId,
        scheduleId: scheduleId,
        applicantId: applicantId,
        answers: answers,
      );

      if (!mounted) return;
      setState(() => _submitting = false);

      final result = Map<String, dynamic>.from(response['result'] as Map);
      await _showResultDialog(result, response['message']?.toString());

      if (!mounted) return;
      setState(_resetScanSession);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _showResultDialog(
    Map<String, dynamic> result,
    String? message,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Scan Result Saved'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message ?? 'Admission result processed successfully.'),
            const SizedBox(height: 16),
            Text('Score: ${result['score']} / ${result['total_items']}'),
            const SizedBox(height: 6),
            Text(
              'Status: ${result['qualification_status'] ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 16 : 28,
        20,
        isMobile ? 16 : 28,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'OMR Scanner',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Select the exact admission exam and batch before scanning.',
            style: TextStyle(fontSize: 12, color: AppColors.textGray),
          ),
          const SizedBox(height: 22),
          _buildSelectionCard(isMobile),
          const SizedBox(height: 16),
          if (_loadingContext)
            const Center(child: CircularProgressIndicator())
          else if (_scannerContext != null) ...[
            _buildExamSummary(),
            const SizedBox(height: 16),
            _buildScanSession(),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectionCard(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: isMobile
          ? Column(
              children: [
                _buildExamDropdown(),
                const SizedBox(height: 12),
                _buildScheduleDropdown(),
              ],
            )
          : Row(
              children: [
                Expanded(child: _buildExamDropdown()),
                const SizedBox(width: 14),
                Expanded(child: _buildScheduleDropdown()),
              ],
            ),
    );
  }

  Widget _buildExamDropdown() {
    if (_loadingExams) {
      return const LinearProgressIndicator();
    }

    return DropdownButtonFormField<int>(
      value: _selectedExamId,
      decoration: const InputDecoration(
        labelText: 'Admission Exam',
        border: OutlineInputBorder(),
      ),
      items: _exams
          .map<DropdownMenuItem<int>?>((exam) {
            final id = _toInt(exam['id']);
            if (id == null) return null;

            return DropdownMenuItem<int>(
              value: id,
              child: Text(exam['title']?.toString() ?? 'Admission Exam'),
            );
          })
          .whereType<DropdownMenuItem<int>>()
          .toList(),
      onChanged: _selectExam,
    );
  }

  Widget _buildScheduleDropdown() {
    return DropdownButtonFormField<int>(
      value: _selectedScheduleId,
      decoration: const InputDecoration(
        labelText: 'Schedule / Batch',
        border: OutlineInputBorder(),
      ),
      items: _schedules
          .map<DropdownMenuItem<int>?>((schedule) {
            final id = _toInt(schedule['id']);
            if (id == null) return null;

            final date = schedule['schedule_date']?.toString() ?? '';
            final start = schedule['start_time']?.toString() ?? '';
            return DropdownMenuItem<int>(
              value: id,
              child: Text('$date  $start'),
            );
          })
          .whereType<DropdownMenuItem<int>>()
          .toList(),
      onChanged: _loadingSchedules || _selectedExamId == null
          ? null
          : _selectSchedule,
    );
  }

  Widget _buildExamSummary() {
    final exam = Map<String, dynamic>.from(_scannerContext!['exam'] as Map);
    final schedule =
        Map<String, dynamic>.from(_scannerContext!['schedule'] as Map);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryStart.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.primaryStart.withValues(alpha: 0.25),
        ),
      ),
      child: Wrap(
        spacing: 28,
        runSpacing: 12,
        children: [
          _summaryItem('Exam', exam['title']?.toString() ?? ''),
          _summaryItem('Questions', '${exam['question_count'] ?? 0}'),
          _summaryItem('OMR Pages', '${_scannerContext!['total_pages'] ?? 0}'),
          _summaryItem('Booked', '${_scannerContext!['booked_count'] ?? 0}'),
          _summaryItem(
            'Schedule',
            '${schedule['schedule_date'] ?? ''} '
                '${schedule['start_time'] ?? ''}',
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value) {
    return SizedBox(
      width: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textGray),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanSession() {
    final pageChips = List<Widget>.generate(
      _expectedPages,
      (index) {
        final page = index + 1;
        final scanned = _scannedPages.containsKey(page);
        return Chip(
          avatar: Icon(
            scanned ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 17,
            color: scanned ? Colors.green : AppColors.textGray,
          ),
          label: Text('Page $page'),
        );
      },
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E7EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.document_scanner_outlined,
                color: AppColors.primaryStart,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _activeApplicant == null
                      ? 'No applicant scanned yet'
                      : '${_activeApplicant!['name']} '
                          '(ID ${_activeApplicant!['id']})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: pageChips),
          const SizedBox(height: 14),
          Text(
            'Detected answers: ${_combinedAnswers().length} / $_questionCount',
            style: const TextStyle(fontSize: 12, color: AppColors.textGray),
          ),
          if (_unresolvedIssueCount > 0) ...[
            const SizedBox(height: 5),
            Text(
              '$_unresolvedIssueCount item(s) need manual review.',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFB45309),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: _scanning ? null : _scanPage,
                icon: _scanning
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.camera_alt_outlined),
                label: Text(_scanning ? 'Scanning...' : 'Scan Page'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryStart,
                  foregroundColor: Colors.white,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _scannedPages.isEmpty ? null : _reviewAnswers,
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Review Answers'),
              ),
              OutlinedButton.icon(
                onPressed: _scannedPages.isEmpty
                    ? null
                    : () => setState(_resetScanSession),
                icon: const Icon(Icons.restart_alt),
                label: const Text('New Applicant'),
              ),
              ElevatedButton.icon(
                onPressed: _allPagesScanned && !_submitting
                    ? _submitResult
                    : null,
                icon: _submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.verified_outlined),
                label: Text(_submitting ? 'Submitting...' : 'Verify & Submit'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.primaryStart,
      ),
    );
  }
}
