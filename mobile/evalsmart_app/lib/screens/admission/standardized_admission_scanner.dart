import 'package:flutter/material.dart';
import 'standardized_scan_helpers.dart';
import 'package:evalsmart_app/screens/scanner/guided_capture.dart';
import 'package:image_picker/image_picker.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/screens/admission/standardized_score_review.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class StandardizedAdmissionScannerScreen extends StatefulWidget {
  final String token;

  const StandardizedAdmissionScannerScreen({
    super.key,
    required this.token,
  });

  @override
  State<StandardizedAdmissionScannerScreen> createState() =>
      _StandardizedAdmissionScannerScreenState();
}

class _StandardizedAdmissionScannerScreenState
    extends State<StandardizedAdmissionScannerScreen> {
  CameraDevice _preferredCameraDevice = CameraDevice.rear;

  bool _loadingExams = true;
  bool _loadingSchedules = false;
  bool _loadingContext = false;
  bool _scanning = false;
  int _selectionVersion = 0;

  List<dynamic> _exams = [];
  List<dynamic> _schedules = [];

  int? _selectedExamId;
  int? _selectedScheduleId;
  int? _selectedApplicantId;
  int _selectedPage = 1;

  Map<String, dynamic>? _scannerContext;
  final Map<int, Map<String, dynamic>> _scannedPages = {};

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
    if (_scanning) return;
    final version = ++_selectionVersion;
    setState(() {
      _selectedExamId = examId;
      _selectedScheduleId = null;
      _selectedApplicantId = null;
      _selectedPage = 1;
      _loadingSchedules = false;
      _loadingContext = false;
      _schedules = [];
      _scannerContext = null;
      _scannedPages.clear();
    });

    if (examId == null) return;

    setState(() => _loadingSchedules = true);

    try {
      final schedules = await AuthService.getExamSchedules(
        widget.token,
        examId,
      );

      if (!mounted || version != _selectionVersion) return;
      setState(() {
        _schedules = schedules;
        _loadingSchedules = false;
      });
    } catch (e) {
      if (!mounted || version != _selectionVersion) return;
      setState(() => _loadingSchedules = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _selectSchedule(int? scheduleId) async {
    if (_scanning) return;
    final version = ++_selectionVersion;
    setState(() {
      _selectedScheduleId = scheduleId;
      _selectedApplicantId = null;
      _selectedPage = 1;
      _loadingSchedules = false;
      _loadingContext = false;
      _scannerContext = null;
      _scannedPages.clear();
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

      if (!mounted || version != _selectionVersion) return;
      setState(() {
        _scannerContext = context;
        _loadingContext = false;
      });
    } catch (e) {
      if (!mounted || version != _selectionVersion) return;
      setState(() => _loadingContext = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  String get _templateCode {
    final templates = (_scannerContext?['standardized_templates'] as List?) ??
        const [];

    if (templates.isNotEmpty && templates.first is Map) {
      final value = (templates.first as Map)['code']?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }

    return 'DAT_L2_FORM_C';
  }

  String get _templateName {
    final templates = (_scannerContext?['standardized_templates'] as List?) ??
        const [];

    if (templates.isNotEmpty && templates.first is Map) {
      final value = (templates.first as Map)['name']?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }

    return 'DAT Level 2 - Form C';
  }

  int get _expectedPages {
    final templates = (_scannerContext?['standardized_templates'] as List?) ??
        const [];

    if (templates.isNotEmpty && templates.first is Map) {
      return _toInt((templates.first as Map)['page_count']) ?? 2;
    }

    return 2;
  }

  List<dynamic> get _applicants =>
      (_scannerContext?['applicants'] as List?) ?? const [];

  Map<String, dynamic>? get _selectedApplicant {
    final selectedId = _selectedApplicantId;
    if (selectedId == null) return null;

    for (final raw in _applicants) {
      if (raw is! Map) continue;
      final applicant = Map<String, dynamic>.from(raw);
      if (_toInt(applicant['id']) == selectedId) return applicant;
    }

    return null;
  }

  Map<String, dynamic>? get _selectedProgram {
    final raw = _selectedApplicant?['program'];
    if (raw is! Map) return null;
    return Map<String, dynamic>.from(raw);
  }

  List<String> get _selectedRequiredSections {
    final raw = (_selectedProgram?['required_sections'] as List?) ?? const [];
    return raw
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  bool get _selectedProgramHasSections =>
      _selectedProgram != null && _selectedRequiredSections.isNotEmpty;

  List<int> get _requiredPages =>
      standardizedRequiredPages(_selectedRequiredSections, _expectedPages);

  bool get _allPagesScanned {
    final requiredPages = _requiredPages;
    if (requiredPages.isEmpty) return false;
    return requiredPages.every(_scannedPages.containsKey);
  }

  Future<void> _scanSelectedPage() async {
    final examId = _selectedExamId;
    final scheduleId = _selectedScheduleId;
    final applicantId = _selectedApplicantId;
    final pageToScan = _selectedPage;

    if (examId == null || scheduleId == null) {
      _showMessage(
        'Select an admission exam and schedule first.',
        isError: true,
      );
      return;
    }

    if (applicantId == null) {
      _showMessage(
        'Select the applicant before scanning the standardized sheet.',
        isError: true,
      );
      return;
    }

    if (!_selectedProgramHasSections) {
      _showMessage(
        'This applicant program has no required standardized sections configured yet. Ask the Department Head to configure the program first.',
        isError: true,
      );
      return;
    }

    if (!_requiredPages.contains(pageToScan)) {
      _showMessage(
        'Page $pageToScan is not required for this applicant program.',
        isError: true,
      );
      return;
    }

    if (_scanning) return;
    setState(() => _scanning = true);
    try {
      final bytes = await captureGuidedPaper(context, token: widget.token,
        mode: 'standardized', pageNumber: pageToScan, templateCode: _templateCode,
        front: _preferredCameraDevice == CameraDevice.front);
      if (bytes == null || !mounted) {
        if (mounted) setState(() => _scanning = false);
        return;
      }
      final response = await AuthService.scanAdmissionStandardizedOmrPage(
        widget.token,
        examId: examId,
        scheduleId: scheduleId,
        applicantId: applicantId,
        pageNumber: pageToScan,
        imageBytes: bytes,
        filename: 'standardized_page_$pageToScan.jpg',
        templateCode: _templateCode,
      );

      if (!mounted) return;
      if (_selectedExamId != examId || _selectedScheduleId != scheduleId ||
          _selectedApplicantId != applicantId ||
          !standardizedScanMatches(response, examId: examId,
            scheduleId: scheduleId, applicantId: applicantId, pageNumber: pageToScan)) {
        throw StateError('The selection changed or the scan belongs to another applicant. Please rescan.');
      }

      setState(() {
        _scannedPages[pageToScan] = response;
        _scanning = false;

        final remaining = _requiredPages
            .where((page) => !_scannedPages.containsKey(page))
            .toList();
        if (remaining.isNotEmpty) {
          _selectedPage = remaining.first;
        }
      });

      final issues = (response['issues'] as List?) ?? const [];
      final match = _toDouble(response['template_match']);
      final quality = response['scan_quality'] is Map
          ? Map<String, dynamic>.from(response['scan_quality'] as Map)
          : <String, dynamic>{};
      final qualityStatus = quality['status']?.toString() ?? 'GOOD';

      if (issues.isEmpty) {
        _showMessage(
          'Page $pageToScan scanned successfully'
          '${match == null ? '.' : ' • template ${(match * 100).toStringAsFixed(0)}%'}'
          ' • $qualityStatus.',
        );
      } else {
        _showMessage(
          'Page $pageToScan scanned with ${issues.length} item(s) to review.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _scanning = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _openScoreReview() async {
    if (_scanning) return;
    final examId = _selectedExamId;
    final scheduleId = _selectedScheduleId;
    final applicantId = _selectedApplicantId;

    if (examId == null || scheduleId == null || applicantId == null) {
      _showMessage(
        'Select the exam, schedule, and applicant first.',
        isError: true,
      );
      return;
    }

    if (!_allPagesScanned) {
      _showMessage(
        'Scan all pages required by this applicant program first.',
        isError: true,
      );
      return;
    }

    final pages = <Map<String, dynamic>>[];
    for (final page in _requiredPages) {
      final data = _scannedPages[page];
      if (data != null) {
        pages.add(Map<String, dynamic>.from(data));
      }
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StandardizedScoreReviewScreen(
          token: widget.token,
          examId: examId,
          scheduleId: scheduleId,
          applicantId: applicantId,
          pages: pages,
        ),
      ),
    );
  }

  Future<void> _reviewScannedPage(int pageNumber) async {
    final scan = _scannedPages[pageNumber];
    if (scan == null) return;

    final sections = (scan['sections'] as List?) ?? const [];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return SafeArea(
          child: FractionallySizedBox(
            heightFactor: 0.92,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Review Page $pageNumber',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _templateName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textGray,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Builder(
                              builder: (_) {
                                final quality = scan['scan_quality'] is Map
                                    ? Map<String, dynamic>.from(
                                        scan['scan_quality'] as Map,
                                      )
                                    : <String, dynamic>{};
                                final status =
                                    quality['status']?.toString() ?? '—';
                                final focus =
                                    _toDouble(quality['focus_score']);

                                return Text(
                                  'Scan quality: $status'
                                  '${focus == null ? '' : ' • Focus ${focus.toStringAsFixed(0)}'}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: status == 'GOOD'
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFFB45309),
                                  ),
                                );
                              },
                            ),
                          ],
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
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: sections.length,
                    itemBuilder: (context, sectionIndex) {
                      final section = Map<String, dynamic>.from(
                        sections[sectionIndex] as Map,
                      );
                      final answers = (section['answers'] as List?) ?? const [];

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFC5C1CD),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        section['section']?.toString() ??
                                            'Section',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${section['marked_count'] ?? 0}/${section['item_count'] ?? answers.length} marked',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textGray,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              ...answers.map((raw) {
                                final answer = Map<String, dynamic>.from(
                                  raw as Map,
                                );
                                final status =
                                    answer['status']?.toString() ?? 'BLANK';
                                final selected =
                                    answer['selected_answer']?.toString();
                                final needsReview = status == 'UNCLEAR' ||
                                    status == 'MULTIPLE';
                                final confidence =
                                    _toDouble(answer['confidence']);

                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 9,
                                  ),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Color(0xFFF0F2F5),
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 58,
                                        child: Text(
                                          '#${answer['item'] ?? ''}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          needsReview
                                              ? status == 'MULTIPLE'
                                                  ? 'Multiple marks detected'
                                                  : 'Mark is unclear — retake if needed'
                                              : status == 'BLANK'
                                                  ? 'Blank'
                                                  : 'Detected normally'
                                                      '${confidence == null ? '' : ' • ${(confidence * 100).toStringAsFixed(0)}% confidence'}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: needsReview
                                                ? const Color(0xFFB45309)
                                                : AppColors.textGray,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        constraints: const BoxConstraints(
                                          minWidth: 42,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected == null
                                              ? const Color(0xFFF1F3F6)
                                              : AppColors.adminPrimary
                                                  .withValues(alpha: 0.10),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          selected ?? '—',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: selected == null
                                                ? AppColors.textGray
                                                : AppColors.adminPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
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
            'Standardized OMR Scanner',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Scan the institution-approved standardized answer document without modifying the paper.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 20),
          _buildSelectionCard(isMobile),
          if (_loadingContext) ...[
            const SizedBox(height: 18),
            const LinearProgressIndicator(),
          ],
          if (_scannerContext != null && !_loadingContext) ...[
            const SizedBox(height: 18),
            _buildTemplateInfo(),
            const SizedBox(height: 18),
            _buildApplicantAndPageCard(isMobile),
            if (_selectedApplicantId != null) ...[
              const SizedBox(height: 14),
              _buildApplicantProgramCard(),
            ],
            const SizedBox(height: 18),
            _buildCaptureCard(),
            if (_scannedPages.isNotEmpty) ...[
              const SizedBox(height: 18),
              _buildScannedPagesCard(),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildSelectionCard(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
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
    if (_loadingExams) return const LinearProgressIndicator();

    return DropdownButtonFormField<int>(
      value: _selectedExamId,
      isExpanded: true,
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
              child: Text(
                exam['title']?.toString() ?? 'Admission Exam',
                overflow: TextOverflow.ellipsis,
              ),
            );
          })
          .whereType<DropdownMenuItem<int>>()
          .toList(),
      onChanged: _scanning ? null : _selectExam,
    );
  }

  Widget _buildScheduleDropdown() {
    return DropdownButtonFormField<int>(
      value: _selectedScheduleId,
      isExpanded: true,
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
              child: Text(
                '$date  $start',
                overflow: TextOverflow.ellipsis,
              ),
            );
          })
          .whereType<DropdownMenuItem<int>>()
          .toList(),
      onChanged: _scanning || _loadingSchedules || _selectedExamId == null
          ? null
          : _selectSchedule,
    );
  }

  Widget _buildTemplateInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.adminPrimary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.adminPrimary.withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.adminPrimary.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.fact_check_outlined,
              color: AppColors.adminPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _templateName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_expectedPages pages • No QR • No barcode • No added alignment boxes',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicantAndPageCard(bool isMobile) {
    final applicantField = DropdownButtonFormField<int>(
      value: _selectedApplicantId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Applicant',
        border: OutlineInputBorder(),
      ),
      items: _applicants
          .map<DropdownMenuItem<int>?>((raw) {
            final applicant = Map<String, dynamic>.from(raw as Map);
            final id = _toInt(applicant['id']);
            if (id == null) return null;

            final first = applicant['first_name']?.toString().trim() ?? '';
            final last = applicant['last_name']?.toString().trim() ?? '';
            final username = applicant['username']?.toString().trim() ?? '';
            final name = '$first $last'.trim();

            return DropdownMenuItem<int>(
              value: id,
              child: Text(
                name.isNotEmpty ? name : username,
                overflow: TextOverflow.ellipsis,
              ),
            );
          })
          .whereType<DropdownMenuItem<int>>()
          .toList(),
      onChanged: _scanning || _loadingContext ? null : (value) {
        setState(() {
          _selectedApplicantId = value;
          _scannedPages.clear();
          final pages = _requiredPages;
          _selectedPage = pages.isNotEmpty ? pages.first : 1;
        });
      },
    );

    final requiredPages = _requiredPages;
    final selectedPageValue = requiredPages.contains(_selectedPage)
        ? _selectedPage
        : requiredPages.isNotEmpty
            ? requiredPages.first
            : null;

    final pageField = DropdownButtonFormField<int>(
      value: selectedPageValue,
      decoration: const InputDecoration(
        labelText: 'Page to Scan',
        border: OutlineInputBorder(),
      ),
      items: requiredPages
          .map(
            (page) => DropdownMenuItem<int>(
              value: page,
              child: Text('Page $page'),
            ),
          )
          .toList(),
      onChanged: _scanning || requiredPages.isEmpty
          ? null
          : (value) {
              if (value == null) return;
              setState(() => _selectedPage = value);
            },
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            applicantField,
            const SizedBox(height: 12),
            pageField,
          ] else
            Row(
              children: [
                Expanded(flex: 2, child: applicantField),
                const SizedBox(width: 14),
                Expanded(child: pageField),
              ],
            ),
          if (_selectedApplicantId != null && _selectedProgramHasSections) ...[
            const SizedBox(height: 10),
            Text(
              'Only ${requiredPages.length == 1 ? 'Page ${requiredPages.first}' : requiredPages.map((page) => 'Page $page').join(' and ')} is required for this applicant program.',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textGray,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildApplicantProgramCard() {
    final program = _selectedProgram;
    final sections = _selectedRequiredSections;

    if (program == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFDBA74)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFF9A3412)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'The selected applicant has no admission program linked to this exam intake. Scanning is disabled until a program is selected.',
                style: TextStyle(fontSize: 12, color: Color(0xFF9A3412)),
              ),
            ),
          ],
        ),
      );
    }

    final code = program['code']?.toString() ?? '';
    final name = program['name']?.toString() ?? 'Admission Program';
    final requiredStanine = program['required_stanine'];
    final configured = sections.isNotEmpty;
    final requiredPages = _requiredPages;
    final requiredPageLabel = requiredPages.isEmpty
        ? 'Not available'
        : requiredPages.map((page) => 'Page $page').join(', ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: configured ? const Color(0xFFF8FAFC) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: configured ? const Color(0xFFDCE3EC) : const Color(0xFFFDBA74),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                configured ? Icons.school_outlined : Icons.warning_amber_rounded,
                color: configured ? AppColors.adminPrimary : const Color(0xFF9A3412),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  code.isEmpty ? name : '$code - $name',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.adminPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  requiredStanine == null
                      ? 'Required Stanine: Not set'
                      : 'Required Stanine: $requiredStanine',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.adminPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Required standardized sections',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 8),
          if (sections.isEmpty)
            const Text(
              'No sections configured. Ask the Department Head to configure this program before scanning.',
              style: TextStyle(fontSize: 12, color: Color(0xFF9A3412)),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: sections
                  .map(
                    (section) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.adminPrimary.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.adminPrimary.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            size: 15,
                            color: AppColors.adminPrimary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            section,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          if (sections.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.menu_book_outlined,
                  size: 16,
                  color: AppColors.textGray,
                ),
                const SizedBox(width: 6),
                Text(
                  'Required scan pages: $requiredPageLabel',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
          ],
          if (requiredStanine == null && sections.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Sections are configured, but the Department Head has not set the required overall stanine yet. Scanning can continue, but qualification will remain pending until it is set.',
              style: TextStyle(fontSize: 11, color: Color(0xFF92400E)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCaptureCard() {
    final ready = _selectedApplicantId != null && _selectedProgramHasSections;
    final alreadyScanned = _scannedPages.containsKey(_selectedPage);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.document_scanner_outlined,
                color: AppColors.adminPrimary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Scan Page $_selectedPage',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              if (alreadyScanned)
                const Chip(
                  avatar: Icon(
                    Icons.check_circle,
                    size: 16,
                    color: Colors.green,
                  ),
                  label: Text('Scanned'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'For accurate OMR: keep all four paper corners visible, hold the phone parallel to the page, use the rear camera, avoid glare/shadows, and make sure answers are properly shaded instead of checked or crossed.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<CameraDevice>(
            value: _preferredCameraDevice,
            decoration: InputDecoration(
              labelText: 'Camera Option',
              prefixIcon: const Icon(Icons.cameraswitch_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: CameraDevice.rear,
                child: Text('Rear Camera (Recommended)'),
              ),
              DropdownMenuItem(
                value: CameraDevice.front,
                child: Text('Front Camera'),
              ),
            ],
            onChanged: _scanning
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() => _preferredCameraDevice = value);
                  },
          ),
          const SizedBox(height: 8),
          const Text(
            'Use the rear camera when possible for clearer OMR captures.',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: !ready || _scanning ? null : _scanSelectedPage,
              icon: _scanning
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.camera_alt_outlined),
              label: Text(
                _scanning
                    ? 'Processing Page $_selectedPage...'
                    : alreadyScanned
                        ? 'Retake Page $_selectedPage'
                        : 'Capture Page $_selectedPage',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannedPagesCard() {
    final requiredPages = _requiredPages;
    final scannedRequiredCount = requiredPages
        .where(_scannedPages.containsKey)
        .length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Required Scanned Pages',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                '$scannedRequiredCount/${requiredPages.length}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _allPagesScanned
                      ? Colors.green
                      : AppColors.adminPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Non-required sections and pages are skipped for this applicant program.',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 12),
          ...requiredPages.map((page) {
            final scan = _scannedPages[page];
            final scanned = scan != null;
            final issues = scanned
                ? ((scan['issues'] as List?) ?? const []).length
                : 0;
            final match = scanned ? _toDouble(scan['template_match']) : null;
            final quality = scanned && scan['scan_quality'] is Map
                ? Map<String, dynamic>.from(scan['scan_quality'] as Map)
                : <String, dynamic>{};
            final qualityStatus =
                quality['status']?.toString() ?? (scanned ? '—' : '');

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFC5C1CD),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      scanned
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked,
                      color: scanned ? Colors.green : AppColors.textGray,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Page $page',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          if (scanned)
                            Text(
                              'Quality $qualityStatus • Template ${match == null ? '—' : '${(match * 100).toStringAsFixed(0)}%'} • $issues review item(s)',
                              style: TextStyle(
                                fontSize: 11,
                                color: issues > 0
                                    ? const Color(0xFFB45309)
                                    : AppColors.textGray,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (scanned)
                      TextButton(
                        onPressed: () => _reviewScannedPage(page),
                        child: const Text('Review'),
                      ),
                  ],
                ),
              ),
            );
          }),
          if (_allPagesScanned) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF3),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFB7E4C7)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: Color(0xFF15803D),
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'All pages required by this applicant program are captured. Continue to raw scoring and official percentile/stanine entry.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF166534),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _scanning ? null : _openScoreReview,
                icon: const Icon(Icons.analytics_outlined),
                label: const Text('Calculate Score & Finalize Result'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFC5C1CD)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? const Color(0xFFB42318) : const Color(0xFF166534),
        ),
      );
  }

  String _cleanError(Object error) {
    final value = error.toString();
    if (value.startsWith('Exception: ')) {
      return value.substring('Exception: '.length);
    }
    return value;
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  double? _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}
