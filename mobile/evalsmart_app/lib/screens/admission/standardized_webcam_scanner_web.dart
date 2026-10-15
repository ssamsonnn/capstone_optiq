// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'standardized_scan_helpers.dart';
import 'package:evalsmart_app/screens/scanner/guided_capture.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/screens/admission/standardized_score_review.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class StandardizedWebcamScannerScreen extends StatefulWidget {
  final String token;

  const StandardizedWebcamScannerScreen({
    super.key,
    required this.token,
  });

  @override
  State<StandardizedWebcamScannerScreen> createState() =>
      _StandardizedWebcamScannerScreenState();
}

class _StandardizedWebcamScannerScreenState
    extends State<StandardizedWebcamScannerScreen> {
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
      final scannerContext = await AuthService.getAdmissionScannerContext(
        widget.token,
        examId: examId,
        scheduleId: scheduleId,
      );

      if (!mounted || version != _selectionVersion) return;
      setState(() {
        _scannerContext = scannerContext;
        _loadingContext = false;
      });
    } catch (e) {
      if (!mounted || version != _selectionVersion) return;
      setState(() => _loadingContext = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  String get _templateCode {
    final templates =
        (_scannerContext?['standardized_templates'] as List?) ?? const [];

    if (templates.isNotEmpty && templates.first is Map) {
      final value = (templates.first as Map)['code']?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }

    return 'DAT_L2_FORM_C';
  }

  String get _templateName {
    final templates =
        (_scannerContext?['standardized_templates'] as List?) ?? const [];

    if (templates.isNotEmpty && templates.first is Map) {
      final value = (templates.first as Map)['name']?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }

    return 'DAT Level 2 - Form C';
  }

  int get _expectedPages {
    final templates =
        (_scannerContext?['standardized_templates'] as List?) ?? const [];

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

  bool get _allPagesScanned => _requiredPages.isNotEmpty &&
      _requiredPages.every(_scannedPages.containsKey);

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
      _showMessage('Capture all pages required by this program first.', isError: true);
      return;
    }

    final pages = <Map<String, dynamic>>[];
    for (final page in _requiredPages) {
      final data = _scannedPages[page];
      if (data != null) pages.add(Map<String, dynamic>.from(data));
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


  Future<void> _scanSelectedPage() async {
    if (_scanning) return;
    final examId = _selectedExamId;
    final scheduleId = _selectedScheduleId;
    final applicantId = _selectedApplicantId;
    final pageNumber = _selectedPage;
    final templateCode = _templateCode;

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

    if (!_requiredPages.contains(pageNumber)) {
      _showMessage('Select a page required by this applicant program.', isError: true);
      return;
    }
    setState(() => _scanning = true);

    try {
      final bytes = await captureGuidedPaper(context, token: widget.token,
        mode: 'standardized', pageNumber: pageNumber, templateCode: templateCode);
      if (bytes == null || !mounted) {
        if (mounted) setState(() => _scanning = false);
        return;
      }

      final response = await AuthService.scanAdmissionStandardizedOmrPage(
        widget.token,
        examId: examId,
        scheduleId: scheduleId,
        applicantId: applicantId,
        pageNumber: pageNumber,
        imageBytes: bytes,
        filename: 'standardized_page_$pageNumber.jpg',
        templateCode: templateCode,
      );

      if (!mounted) return;
      if (_selectedExamId != examId || _selectedScheduleId != scheduleId ||
          _selectedApplicantId != applicantId ||
          !standardizedScanMatches(response, examId: examId,
            scheduleId: scheduleId, applicantId: applicantId, pageNumber: pageNumber)) {
        throw StateError('The selection changed or the scan belongs to another applicant. Please rescan.');
      }

      setState(() {
        _scannedPages[pageNumber] = response;
        _scanning = false;
        final remaining = _requiredPages.where((page) => !_scannedPages.containsKey(page));
        if (remaining.isNotEmpty) _selectedPage = remaining.first;
      });

      final issues = (response['issues'] as List?) ?? const [];
      final match = _toDouble(response['template_match']);

      if (issues.isEmpty) {
        _showMessage(
          'Page $pageNumber scanned successfully'
          '${match == null ? '.' : ' (template match ${(match * 100).toStringAsFixed(0)}%).'}',
        );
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


  Future<void> _reviewScannedPage(int pageNumber) async {
    final scan = _scannedPages[pageNumber];
    if (scan == null) return;

    final sections = (scan['sections'] as List?) ?? const [];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 880,
              maxHeight: 720,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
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
                                color: AppColors.adminText,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _templateName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.adminTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(18),
                    itemCount: sections.length,
                    itemBuilder: (context, sectionIndex) {
                      final rawSection = sections[sectionIndex];
                      if (rawSection is! Map) return const SizedBox.shrink();

                      final section = Map<String, dynamic>.from(rawSection);
                      final answers =
                          (section['answers'] as List?) ?? const [];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFC5C1CD),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              section['name']?.toString() ??
                                  section['section']?.toString() ??
                                  'Section',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.adminText,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: answers.map<Widget>((rawAnswer) {
                                if (rawAnswer is! Map) {
                                  return const SizedBox.shrink();
                                }

                                final answer =
                                    Map<String, dynamic>.from(rawAnswer);
                                final label = standardizedAnswerLabel(answer);
                                final status = (answer['status']?.toString() ?? 'BLANK').toUpperCase();
                                final issue = status != 'OK';

                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: issue
                                        ? const Color(0xFFFFF4E5)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: issue
                                          ? const Color(0xFFF4C26B)
                                          : const Color(0xFFDDE2E8),
                                    ),
                                  ),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: issue
                                          ? const Color(0xFF8A5700)
                                          : AppColors.adminText,
                                    ),
                                  ),
                                );
                              }).toList(),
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
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.adminBackground,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
              decoration: BoxDecoration(
                color: AppColors.adminPrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.document_scanner_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'OMR Scanner',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Scan the official standardized admission answer sheet using your selected camera.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 900;

                final camera = _buildCameraCard();
                final controls = _buildControlCard();

                if (stacked) {
                  return Column(
                    children: [
                      camera,
                      const SizedBox(height: 12),
                      controls,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: camera),
                    const SizedBox(width: 12),
                    Expanded(flex: 5, child: controls),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            _buildScannedPagesCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraCard() => Container(
    width: double.infinity, padding: const EdgeInsets.all(18),
    decoration: _cardDecoration(),
    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Portrait Auto-Capture', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      SizedBox(height: 8),
      Text('Select the applicant and page below, then open the live camera. '
        'Keep all paper edges visible and hold steady. The camera checks the '
        'standardized template before capture. Review is still required before saving.'),
    ]),
  );

  Widget _cameraStatusChip() => const Chip(label: Text('Auto-capture'));

  Widget _buildControlCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Scan Setup',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            value: _selectedExamId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Admission Exam',
              border: OutlineInputBorder(),
            ),
            items: _exams.map<DropdownMenuItem<int>>((exam) {
              final id = _toInt(exam['id']);
              return DropdownMenuItem<int>(
                value: id,
                child: Text(
                  exam['title']?.toString() ?? 'Admission Exam',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).where((item) => item.value != null).toList(),
            onChanged: _scanning || _loadingExams ? null : _selectExam,
          ),
          const SizedBox(height: 13),
          DropdownButtonFormField<int>(
            value: _selectedScheduleId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _loadingSchedules ? 'Loading schedules...' : 'Schedule / Batch',
              border: const OutlineInputBorder(),
            ),
            items: _schedules.map<DropdownMenuItem<int>>((schedule) {
              final id = _toInt(schedule['id']);
              final date = schedule['schedule_date']?.toString() ?? 'Schedule';
              final start = schedule['start_time']?.toString() ?? '';
              return DropdownMenuItem<int>(
                value: id,
                child: Text(
                  start.isEmpty ? date : '$date • $start',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).where((item) => item.value != null).toList(),
            onChanged: _scanning || _loadingSchedules ? null : _selectSchedule,
          ),
          const SizedBox(height: 13),
          DropdownButtonFormField<int>(
            value: _selectedApplicantId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _loadingContext ? 'Loading applicants...' : 'Applicant',
              border: const OutlineInputBorder(),
            ),
            items: _applicants.map<DropdownMenuItem<int>>((applicant) {
              final id = _toInt(applicant['id']);
              final name = _applicantName(applicant);
              return DropdownMenuItem<int>(
                value: id,
                child: Text(name, overflow: TextOverflow.ellipsis),
              );
            }).where((item) => item.value != null).toList(),
            onChanged: _scanning || _loadingContext
                ? null
                : (value) {
                    setState(() {
                      _selectedApplicantId = value;
                      _scannedPages.clear();
                      _selectedPage = _requiredPages.isEmpty ? 1 : _requiredPages.first;
                    });
                  },
          ),
          if (_selectedApplicantId != null) ...[
            const SizedBox(height: 14),
            _buildApplicantProgramSummary(),
          ],
          const SizedBox(height: 16),
          Text(
            'Answer Sheet Page',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.adminText.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _requiredPages.map((page) {
              final selected = _selectedPage == page;
              final completed = _scannedPages.containsKey(page);

              return ChoiceChip(
                label: Text(
                  completed ? 'Page $page ✓' : 'Page $page',
                ),
                selected: selected,
                onSelected: _scanning ? null : (_) => setState(() => _selectedPage = page),
                selectedColor: AppColors.adminPrimary.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  color: selected
                      ? AppColors.adminPrimary
                      : AppColors.adminTextMuted,
                  fontWeight: FontWeight.w700,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F4F5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.adminPrimary.withValues(alpha: 0.12),
              ),
            ),
            child: Text(
              'Template: $_templateName\nPlace the answer sheet in portrait orientation. Keep all four corners inside the guide before capturing.',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.adminTextMuted,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _scanning || !_selectedProgramHasSections
                  ? null
                  : _scanSelectedPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _scanning
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.document_scanner_outlined),
              label: Text(
                _scanning ? 'Processing...' : 'Capture & Process Page $_selectedPage',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicantProgramSummary() {
    final program = _selectedProgram;
    final sections = _selectedRequiredSections;

    if (program == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFDBA74)),
        ),
        child: const Text(
          'No admission program is linked to this applicant for the selected exam intake. Scanning is disabled.',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF9A3412)),
        ),
      );
    }

    final code = program['code']?.toString() ?? '';
    final name = program['name']?.toString() ?? 'Admission Program';
    final requiredStanine = program['required_stanine'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: sections.isEmpty
            ? const Color(0xFFFFF7ED)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: sections.isEmpty
              ? const Color(0xFFFDBA74)
              : const Color(0xFFDCE3EC),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            code.isEmpty ? name : '$code - $name',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            requiredStanine == null
                ? 'Required overall stanine: Not set'
                : 'Required overall stanine: $requiredStanine',
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.adminTextMuted,
            ),
          ),
          const SizedBox(height: 9),
          if (sections.isEmpty)
            const Text(
              'No required standardized sections configured. Ask the Department Head to configure this program first.',
              style: TextStyle(fontSize: 11, color: Color(0xFF9A3412)),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: sections
                  .map(
                    (section) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.adminPrimary.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '✓ $section',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.adminText,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          if (requiredStanine == null && sections.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Scanning is allowed, but final qualification remains pending until the required stanine is set.',
              style: TextStyle(fontSize: 10.5, color: Color(0xFF92400E)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScannedPagesCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Scanned Pages',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          const SizedBox(height: 12),
          if (_scannedPages.isEmpty)
            const Text(
              'No page has been processed yet.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.adminTextMuted,
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _scannedPages.entries.map((entry) {
                final issues =
                    (entry.value['issues'] as List?)?.length ?? 0;

                return OutlinedButton.icon(
                  onPressed: () => _reviewScannedPage(entry.key),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.adminPrimary,
                    side: const BorderSide(color: AppColors.adminPrimary),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: Icon(
                    issues == 0
                        ? Icons.check_circle_outline
                        : Icons.warning_amber_rounded,
                    size: 18,
                  ),
                  label: Text(
                    issues == 0
                        ? 'Page ${entry.key} • Review'
                        : 'Page ${entry.key} • $issues issue(s)',
                  ),
                );
              }).toList(),
            ),
          if (_allPagesScanned) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFB7E4C7)),
              ),
              child: const Text(
                'All required pages are ready. Continue to automatic raw scoring, percentile/stanine entry, and final qualification.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF166534),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _scanning ? null : _openScoreReview,
                icon: const Icon(Icons.analytics_outlined),
                label: const Text('Calculate Score & Finalize Result'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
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
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE6E9EF)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.035),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  String _applicantName(dynamic applicant) {
    final first = applicant['first_name']?.toString().trim() ?? '';
    final last = applicant['last_name']?.toString().trim() ?? '';
    final full = '$first $last'.trim();

    if (full.isNotEmpty) return full;

    final username = applicant['username']?.toString().trim() ?? '';
    if (username.isNotEmpty) return username;

    return applicant['email']?.toString() ?? 'Applicant';
  }


  String _cleanError(Object error) {
    return error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '')
        .replaceFirst('StateError: ', '');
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

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? const Color(0xFFB42318)
            : const Color(0xFF15803D),
      ),
    );
  }
}


