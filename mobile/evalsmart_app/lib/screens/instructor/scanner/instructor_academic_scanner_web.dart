// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:evalsmart_app/screens/scanner/guided_capture.dart';

import 'package:evalsmart_app/services/instructor_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';
import 'package:evalsmart_app/theme/portal_header.dart';
import '../results/academic_answer_review.dart';

class InstructorAcademicScannerScreen extends StatefulWidget {
  final String token;

  const InstructorAcademicScannerScreen({super.key, required this.token});

  @override
  State<InstructorAcademicScannerScreen> createState() =>
      _InstructorAcademicScannerScreenState();
}

class _InstructorAcademicScannerScreenState
    extends State<InstructorAcademicScannerScreen> {
  bool _scanning = false;
  bool _saving = false;

  String? _activePaperToken;
  int _expectedPages = 0;
  final Map<int, Map<String, dynamic>> _scannedPages = {};
  final List<Map<String, dynamic>> _recentScans = [];
  Map<String, dynamic>? _lastScan;

  Future<void> _captureAndScan() async {
    if (_scanning || _saving) return;

    setState(() => _scanning = true);

    try {
      final bytes = await captureGuidedPaper(
        context,
        token: widget.token,
        mode: 'academic',
      );
      if (bytes == null || !mounted) {
        if (mounted) setState(() => _scanning = false);
        return;
      }
      final scan = await InstructorService.scanAcademicOmr(
        token: widget.token,
        imageBytes: bytes,
      );

      if (!mounted) return;

      final token = scan['paper_token']?.toString();
      final pageNumber = _toInt(scan['page_number']);
      final totalPages = _toInt(scan['total_pages']);

      if (token == null ||
          token.isEmpty ||
          pageNumber == null ||
          totalPages == null) {
        throw StateError('The scanner returned incomplete paper information.');
      }

      if (_activePaperToken != null &&
          _activePaperToken != token &&
          _scannedPages.isNotEmpty) {
        setState(() => _scanning = false);
        _showMessage(
          'A different student paper was detected. Save or reset the current scan session first.',
          isError: true,
        );
        return;
      }

      setState(() {
        _activePaperToken = token;
        _expectedPages = totalPages;
        _scannedPages[pageNumber] = Map<String, dynamic>.from(scan);
        _lastScan = Map<String, dynamic>.from(scan);
        _scanning = false;
      });

      final issues = (scan['issues'] as List?) ?? const [];
      if (issues.isEmpty && _allPagesScanned) {
        _recordRecentScan(scan);
      }
      if (issues.isEmpty) {
        _showMessage('Page $pageNumber scanned successfully.');
      } else {
        _showMessage(
          'Page $pageNumber scanned. ${issues.length} item(s) need review.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _scanning = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  bool get _allPagesScanned {
    if (_activePaperToken == null || _expectedPages <= 0) return false;
    for (var page = 1; page <= _expectedPages; page++) {
      if (!_scannedPages.containsKey(page)) return false;
    }
    return true;
  }

  Future<void> _saveResult({bool replaceExisting = false}) async {
    final token = _activePaperToken;
    if (token == null || !_allPagesScanned || _saving) return;

    setState(() => _saving = true);

    try {
      final pages = <Map<String, dynamic>>[];
      for (var page = 1; page <= _expectedPages; page++) {
        final scan = _scannedPages[page];
        if (scan == null) continue;
        pages.add({
          'page_number': page,
          'answers': List<dynamic>.from((scan['answers'] as List?) ?? const []),
        });
      }

      final response = await InstructorService.saveAcademicOmrResult(
        token: widget.token,
        paperToken: token,
        pages: pages,
        replaceExisting: replaceExisting,
      );

      if (!mounted) return;

      if (response['_conflict'] == true) {
        setState(() => _saving = false);
        await _confirmReplaceExisting(response);
        return;
      }

      final result = response['result'] is Map
          ? Map<String, dynamic>.from(response['result'] as Map)
          : <String, dynamic>{};

      final score = result['score']?.toString() ?? '-';
      final total = result['total_items']?.toString() ?? '-';

      setState(() => _saving = false);
      _showMessage('Result saved: $score / $total');

      await _showSavedDialog(result);
      if (!mounted) return;
      _resetSession();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Future<void> _confirmReplaceExisting(Map<String, dynamic> conflict) async {
    final existingRaw = conflict['existing_result'];
    final existing = existingRaw is Map
        ? Map<String, dynamic>.from(existingRaw)
        : <String, dynamic>{};

    final replace = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Existing Result Found',
            style: TextStyle(
              color: AppColors.adminText,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'A score of ${existing['score'] ?? '-'} / ${existing['total_items'] ?? '-'} is already recorded. '
            'The new scan is ${conflict['scanned_score'] ?? '-'} / ${conflict['scanned_total_items'] ?? '-'}. '
            'Replace the existing result?',
            style: const TextStyle(
              color: AppColors.adminTextMuted,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Replace Result'),
            ),
          ],
        );
      },
    );

    if (replace == true) {
      await _saveResult(replaceExisting: true);
    }
  }

  Future<void> _showSavedDialog(Map<String, dynamic> result) async {
    final scan = _lastScan ?? const <String, dynamic>{};
    final student = scan['student'] is Map
        ? Map<String, dynamic>.from(scan['student'] as Map)
        : <String, dynamic>{};
    final test = scan['test'] is Map
        ? Map<String, dynamic>.from(scan['test'] as Map)
        : <String, dynamic>{};

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: AppColors.adminSuccess),
              SizedBox(width: 10),
              Text(
                'Result Recorded',
                style: TextStyle(
                  color: AppColors.adminText,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student['name']?.toString() ?? 'Student',
                  style: const TextStyle(
                    color: AppColors.adminText,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  test['title']?.toString() ?? 'Academic Exam',
                  style: const TextStyle(color: AppColors.adminTextMuted),
                ),
                const SizedBox(height: 16),
                Text(
                  '${result['score'] ?? '-'} / ${result['total_items'] ?? '-'}',
                  style: const TextStyle(
                    color: AppColors.adminPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'The same Academic Result record is now available in the Instructor records and the student Results page.',
                  style: TextStyle(
                    color: AppColors.adminTextMuted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                AcademicAnswerReviewSummary(result: result),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Scan Next Student'),
            ),
          ],
        );
      },
    );
  }

  void _resetSession() {
    setState(() {
      _activePaperToken = null;
      _expectedPages = 0;
      _scannedPages.clear();
      _lastScan = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1100;

    return Container(
      color: AppColors.adminBackground,
      child: SingleChildScrollView(
        padding: PortalHeader.pagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 18),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: _buildCameraCard()),
                  const SizedBox(width: 18),
                  SizedBox(width: 365, child: _buildSessionCard()),
                ],
              )
            else ...[
              _buildCameraCard(),
              const SizedBox(height: 18),
              _buildSessionCard(),
            ],
            const SizedBox(height: 18),
            _buildRecentScansCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return PortalHeader(
      portalLabel: 'INSTRUCTOR PORTAL',
      title: 'Academic OMR Scanner',
      subtitle:
          'Direct camera scan • QR identifies the student and exam automatically',
      trailing: _statusPill(),
    );
  }

  Widget _statusPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.adminPrimary,
            size: 16,
          ),
          SizedBox(width: 7),
          Text(
            'Auto-capture',
            style: TextStyle(
              color: AppColors.adminPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(
              Icons.document_scanner_outlined,
              color: AppColors.adminPrimary,
              size: 20,
            ),
            SizedBox(width: 9),
            Text(
              'Portrait Auto-Capture',
              style: TextStyle(
                color: AppColors.adminText,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Open the live camera, fit the complete paper in view, and hold steady. '
          'Capture starts automatically after stable paper checks. No grade is saved here.',
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _scanning || _saving ? null : _captureAndScan,
          icon: const Icon(Icons.document_scanner_outlined),
          label: Text(
            _scanning ? 'Capturing / processing...' : 'Open Auto-Capture',
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.adminPrimary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.adminPrimary.withValues(
              alpha: 0.45,
            ),
            disabledForegroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildSessionCard() {
    final scan = _lastScan;
    final student = scan?['student'] is Map
        ? Map<String, dynamic>.from(scan!['student'] as Map)
        : <String, dynamic>{};
    final test = scan?['test'] is Map
        ? Map<String, dynamic>.from(scan!['test'] as Map)
        : <String, dynamic>{};
    final subject = scan?['subject'] is Map
        ? Map<String, dynamic>.from(scan!['subject'] as Map)
        : <String, dynamic>{};

    final sectionRows = (test['sections'] as List?) ?? const [];
    final sectionNames = sectionRows
        .whereType<Map>()
        .map((row) => row['title']?.toString().trim() ?? '')
        .where((title) => title.isNotEmpty)
        .toList();

    final totalPageScore = _scannedPages.values.fold<int>(
      0,
      (sum, page) => sum + (_toInt(page['page_score']) ?? 0),
    );
    final totalPageItems = _scannedPages.values.fold<int>(
      0,
      (sum, page) => sum + (_toInt(page['page_question_count']) ?? 0),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Scan Session',
                  style: TextStyle(
                    color: AppColors.adminText,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_scannedPages.isNotEmpty)
                TextButton.icon(
                  onPressed: (_scanning || _saving) ? null : _resetSession,
                  icon: const Icon(Icons.restart_alt_rounded, size: 17),
                  label: const Text('Reset'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'QR automatically identifies the personalized student paper.',
            style: TextStyle(color: AppColors.adminTextMuted, fontSize: 11),
          ),
          const SizedBox(height: 16),
          if (scan == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
              decoration: BoxDecoration(
                color: AppColors.adminPrimarySoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF0D7DE)),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.qr_code_scanner_rounded,
                    color: AppColors.adminTextMuted,
                    size: 34,
                  ),
                  SizedBox(height: 9),
                  Text(
                    'No paper scanned yet',
                    style: TextStyle(
                      color: AppColors.adminText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Capture the paper. No exam or student selection is needed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.adminTextMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            _infoRow('Student', student['name']?.toString() ?? '-'),
            _infoRow(
              'Student No.',
              student['student_number']?.toString() ??
                  student['username']?.toString() ??
                  '-',
            ),
            _infoRow(
              'Subject',
              '${subject['code'] ?? ''} ${subject['name'] ?? ''}'.trim(),
            ),
            _infoRow('Exam', test['title']?.toString() ?? '-'),
            if (sectionNames.isNotEmpty)
              _infoRow('Sections', sectionNames.join(' • ')),
            _infoRow(
              'Mode',
              test['exam_mode_display']?.toString() ??
                  test['exam_mode']?.toString() ??
                  '-',
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _miniStat(
                    'Pages',
                    '${_scannedPages.length}/${_expectedPages <= 0 ? '-' : _expectedPages}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _miniStat(
                    'Detected Score',
                    '$totalPageScore/$totalPageItems',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AcademicAnswerReviewSummary(
              result: {
                'student_name': student['name'],
                'score': totalPageScore,
                'total_items': totalPageItems,
                'answers': [
                  for (final page in _scannedPages.values)
                    ...((page['answers'] as List?) ?? const []),
                ],
              },
              saved: false,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: List.generate(_expectedPages, (index) {
                final page = index + 1;
                final done = _scannedPages.containsKey(page);
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: done
                        ? AppColors.adminSuccessSoft
                        : AppColors.adminSurfaceMuted,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: done
                          ? const Color(0xFFBBE2C8)
                          : AppColors.adminBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        done
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        size: 14,
                        color: done
                            ? AppColors.adminSuccess
                            : AppColors.adminTextMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Page $page',
                        style: TextStyle(
                          color: done
                              ? AppColors.adminSuccess
                              : AppColors.adminTextMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            if (scan['existing_result'] != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.adminWarningSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'A result already exists for this student. Saving will ask before replacing it.',
                  style: TextStyle(
                    color: AppColors.adminWarning,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_allPagesScanned && !_saving && !_scanning)
                    ? () => _saveResult()
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded, size: 18),
                label: Text(
                  _saving
                      ? 'Saving...'
                      : (_allPagesScanned
                            ? 'Confirm & Save Result'
                            : 'Scan All Pages First'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecentScansCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Scans',
            style: TextStyle(
              color: AppColors.adminText,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Latest papers processed in this session',
            style: TextStyle(
              color: AppColors.adminTextMuted,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 14),
          if (_recentScans.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22),
              decoration: BoxDecoration(
                color: AppColors.adminPrimarySoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF0D7DE)),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.description_outlined,
                    color: AppColors.adminTextMuted,
                    size: 28,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'No completed scans yet',
                    style: TextStyle(
                      color: AppColors.adminText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Completed student papers will appear here.',
                    style: TextStyle(
                      color: AppColors.adminTextMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            )
          else
            ...List.generate(_recentScans.length, (index) {
              final scan = _recentScans[index];
              return _recentScanRow(
                scan,
                showDivider: index < _recentScans.length - 1,
              );
            }),
        ],
      ),
    );
  }

  Widget _recentScanRow(
    Map<String, dynamic> scan, {
    required bool showDivider,
  }) {
    final scannedAt = scan['scanned_at'];
    final timeLabel = scannedAt is DateTime
        ? _recentTimeLabel(scannedAt)
        : 'Recently';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(
                bottom: BorderSide(color: AppColors.adminBorder),
              )
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.adminSuccessSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.description_rounded,
              color: AppColors.adminSuccess,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scan['student_name']?.toString() ?? 'Student',
                  style: const TextStyle(
                    color: AppColors.adminText,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  scan['exam_title']?.toString() ?? 'Academic Exam',
                  style: const TextStyle(
                    color: AppColors.adminTextMuted,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.adminSuccessSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.adminSuccess,
                  size: 15,
                ),
                SizedBox(width: 5),
                Text(
                  'Scan complete',
                  style: TextStyle(
                    color: AppColors.adminSuccess,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 68,
            child: Text(
              timeLabel,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.adminTextMuted,
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.adminTextMuted,
            size: 21,
          ),
        ],
      ),
    );
  }

  void _recordRecentScan(Map<String, dynamic> scan) {
    final student = scan['student'] is Map
        ? Map<String, dynamic>.from(scan['student'] as Map)
        : <String, dynamic>{};
    final test = scan['test'] is Map
        ? Map<String, dynamic>.from(scan['test'] as Map)
        : <String, dynamic>{};
    final paperToken = scan['paper_token']?.toString();
    if (paperToken == null || paperToken.isEmpty) return;

    setState(() {
      _recentScans.removeWhere(
        (item) => item['paper_token']?.toString() == paperToken,
      );
      _recentScans.insert(0, {
        'paper_token': paperToken,
        'student_name': student['name']?.toString() ?? 'Student',
        'exam_title': test['title']?.toString() ?? 'Academic Exam',
        'scanned_at': DateTime.now(),
      });
      if (_recentScans.length > 5) {
        _recentScans.removeLast();
      }
    });
  }

  String _recentTimeLabel(DateTime scannedAt) {
    final elapsed = DateTime.now().difference(scannedAt);
    if (elapsed.inMinutes < 1) return 'Just now';
    if (elapsed.inMinutes < 60) return '${elapsed.inMinutes} min ago';
    if (elapsed.inHours < 24) return '${elapsed.inHours} hr ago';
    return '${elapsed.inDays} day ago';
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.adminTextMuted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
              color: AppColors.adminText,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.adminPrimarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.adminPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.adminTextMuted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  String _cleanError(Object error) {
    var value = error.toString();
    if (value.startsWith('Exception: ')) {
      value = value.substring('Exception: '.length);
    }
    if (value.startsWith('Bad state: ')) {
      value = value.substring('Bad state: '.length);
    }
    return value;
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? AppColors.adminDanger
            : AppColors.adminSuccess,
      ),
    );
  }
}
